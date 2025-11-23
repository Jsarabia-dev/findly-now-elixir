defmodule FindlyNowWeb.HealthController do
  @moduledoc """
  Health check endpoint for container orchestration and monitoring.

  ## Endpoints

  - `GET /health` - Basic health check (returns 200 OK if app is running)
  - `GET /health/ready` - Readiness probe (checks DB connectivity)
  - `GET /health/live` - Liveness probe (basic app responsiveness)
  """

  use FindlyNowWeb, :controller

  @doc """
  Basic health check - app is running.
  Used by Docker HEALTHCHECK and load balancers.
  """
  def index(conn, _params) do
    json(conn, %{
      status: "healthy",
      timestamp: DateTime.utc_now(),
      version: Application.spec(:findly_now, :vsn) |> to_string()
    })
  end

  @doc """
  Readiness probe - checks if app is ready to serve traffic.
  Verifies database connectivity.
  Used by Kubernetes readiness probes.
  """
  def ready(conn, _params) do
    case Ecto.Adapters.SQL.query(FindlyNow.Repo, "SELECT 1", []) do
      {:ok, _} ->
        json(conn, %{
          status: "ready",
          checks: %{
            database: "ok",
            repo: "connected"
          },
          timestamp: DateTime.utc_now()
        })

      {:error, reason} ->
        conn
        |> put_status(:service_unavailable)
        |> json(%{
          status: "not_ready",
          checks: %{
            database: "error",
            error: inspect(reason)
          },
          timestamp: DateTime.utc_now()
        })
    end
  end

  @doc """
  Liveness probe - checks if app is alive and responsive.
  Returns basic VM metrics.
  Used by Kubernetes liveness probes.
  """
  def live(conn, _params) do
    memory = :erlang.memory()
    process_count = :erlang.system_info(:process_count)
    scheduler_count = :erlang.system_info(:schedulers_online)

    json(conn, %{
      status: "alive",
      vm: %{
        memory_mb: div(memory[:total], 1_024 * 1_024),
        process_count: process_count,
        schedulers: scheduler_count
      },
      timestamp: DateTime.utc_now()
    })
  end
end
