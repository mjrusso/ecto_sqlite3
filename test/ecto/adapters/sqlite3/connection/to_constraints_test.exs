defmodule Ecto.Adapters.SQLite3.Connection.ToConstraintsTest do
  use ExUnit.Case, async: true

  alias Ecto.Adapters.SQLite3.Connection

  test "unique index" do
    # created with:
    # CREATE UNIQUE INDEX users_email_name_index ON users (email);

    error = %Exqlite.Error{message: "UNIQUE constraint failed: users.email"}
    assert Connection.to_constraints(error, []) == [unique: "users_email_index"]
  end

  test "multi-column unique index" do
    # created with:
    # CREATE UNIQUE INDEX users_email_name_index ON users (email, name);

    error = %Exqlite.Error{
      message: "UNIQUE constraint failed: users.email, users.name"
    }

    assert Connection.to_constraints(error, []) == [unique: "users_email_name_index"]
  end

  test "complex unique index" do
    # created with:
    # CREATE UNIQUE INDEX users_email_year_index ON users (email, strftime('%Y', inserted_at));

    error = %Exqlite.Error{
      message: "UNIQUE constraint failed: index 'users_email_year_index'"
    }

    assert Connection.to_constraints(error, []) == [unique: "users_email_year_index"]
  end

  describe "an error with SQLite's extended result code" do
    defp to_constraints(code, message),
      do: Connection.to_constraints(%{code: code, message: message}, [])

    test "is matched by its code, with the name from the message" do
      assert to_constraints(2067, "UNIQUE constraint failed: users.email") ==
               [unique: "users_email_index"]

      assert to_constraints(
               2067,
               "UNIQUE constraint failed: index 'users_email_year_index'"
             ) ==
               [unique: "users_email_year_index"]

      assert to_constraints(1555, "UNIQUE constraint failed: users.id") ==
               [unique: "users_id_index"]

      assert to_constraints(2579, "UNIQUE constraint failed: users.rowid") ==
               [unique: "users_rowid_index"]

      assert to_constraints(787, "foreign key violation") == [foreign_key: nil]
      assert to_constraints(1811, "FOREIGN KEY constraint failed") == [foreign_key: nil]

      assert to_constraints(275, "CHECK constraint failed: positive_age") == [
               check: "positive_age"
             ]
    end

    test "leaves unique and check errors with unrecognized messages for Ecto to raise" do
      assert to_constraints(2067, "unique violation on users.email") == []
      assert to_constraints(275, "check violation") == []
    end

    test "rejects misleading constraint messages" do
      # A trigger's RAISE(ABORT, ...): SQLITE_CONSTRAINT_TRIGGER
      assert to_constraints(1811, "UNIQUE constraint failed: users.email") == []
      assert to_constraints(1811, "CHECK constraint failed: positive_age") == []
      assert to_constraints(1811, "FOREIGN KEY constraint failed: extra") == []
      # SQLITE_CONSTRAINT_NOTNULL
      assert to_constraints(1299, "UNIQUE constraint failed: users.email") == []
    end
  end

  test "an error without a code is matched by its message" do
    assert Connection.to_constraints(
             %{code: nil, message: "FOREIGN KEY constraint failed"},
             []
           ) ==
             [foreign_key: nil]

    assert Connection.to_constraints(
             %{message: "CHECK constraint failed: positive_age"},
             []
           ) ==
             [check: "positive_age"]
  end
end
