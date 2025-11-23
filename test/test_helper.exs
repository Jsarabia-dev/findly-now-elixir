ExUnit.start()
Ecto.Adapters.SQL.Sandbox.mode(FindlyNow.Repo, :manual)

# Load support files
Code.require_file("support/data_case.ex", __DIR__)
Code.require_file("support/conn_case.ex", __DIR__)
Code.require_file("support/factory.ex", __DIR__)
