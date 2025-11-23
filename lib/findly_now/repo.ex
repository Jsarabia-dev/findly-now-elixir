defmodule FindlyNow.Repo do
  use Ecto.Repo,
    otp_app: :findly_now,
    adapter: Ecto.Adapters.Postgres

  # Configure Postgrex to handle PostGIS geometry types
  def init(_type, config) do
    {:ok, Keyword.put(config, :types, FindlyNow.PostgresTypes)}
  end
end

# Define custom Postgrex types module with PostGIS support
Postgrex.Types.define(
  FindlyNow.PostgresTypes,
  [Geo.PostGIS.Extension] ++ Ecto.Adapters.Postgres.extensions(),
  []
)
