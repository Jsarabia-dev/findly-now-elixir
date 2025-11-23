defmodule FindlyNow.Application do
  use Application

  @impl true
  def start(_type, _args) do
    children = [
      FindlyNow.Repo,
      FindlyNow.RateLimiter,
      {Oban, Application.fetch_env!(:findly_now, Oban)},
      {Phoenix.PubSub, name: FindlyNow.PubSub},
      # Start telemetry supervisor for metrics collection
      FindlyNowWeb.Telemetry,
      FindlyNowWeb.Endpoint
    ]

    opts = [strategy: :one_for_one, name: FindlyNow.Supervisor]
    Supervisor.start_link(children, opts)
  end

  @impl true
  def config_change(changed, _new, removed) do
    FindlyNowWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
