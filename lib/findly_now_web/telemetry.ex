defmodule FindlyNowWeb.Telemetry do
  @moduledoc """
  Telemetry supervisor for monitoring application metrics.

  Collects and exposes metrics for:
  - Phoenix endpoint (HTTP requests, response times)
  - Ecto repository (database queries, connection pool)
  - Oban (background jobs, queue depth)
  - BEAM VM (memory, processes, schedulers)
  """

  use Supervisor
  import Telemetry.Metrics

  def start_link(arg) do
    Supervisor.start_link(__MODULE__, arg, name: __MODULE__)
  end

  @impl true
  def init(_arg) do
    children = [
      # Telemetry poller will execute the given period measurements
      # every 10_000ms (10 seconds). Learn more at:
      # https://hexdocs.pm/telemetry_metrics
      {:telemetry_poller, measurements: periodic_measurements(), period: 10_000}
      # Add reporters (e.g., TelemetryMetricsPrometheus) here
    ]

    Supervisor.init(children, strategy: :one_for_one)
  end

  @doc """
  Returns a list of metrics to track.
  These can be consumed by telemetry reporters (console, Prometheus, StatsD, etc.)
  """
  def metrics do
    [
      # =======================================================================
      # Phoenix Metrics
      # =======================================================================

      # Phoenix Endpoint - Request duration
      summary("phoenix.endpoint.stop.duration",
        unit: {:native, :millisecond},
        tags: [:route],
        tag_values: &get_route_tag/1,
        description: "HTTP request duration in milliseconds"
      ),

      # Phoenix Endpoint - Request count by status
      counter("phoenix.endpoint.stop.count",
        tags: [:status, :route],
        tag_values: &get_status_and_route_tags/1,
        description: "Total number of HTTP requests"
      ),

      # Phoenix Router - Route dispatch duration
      summary("phoenix.router_dispatch.stop.duration",
        unit: {:native, :millisecond},
        tags: [:route],
        description: "Router dispatch duration in milliseconds"
      ),

      # =======================================================================
      # Ecto Metrics
      # =======================================================================

      # Database query duration
      summary("findly_now.repo.query.total_time",
        unit: {:native, :millisecond},
        tags: [:source],
        description: "Total time spent executing database queries"
      ),

      # Database query count
      counter("findly_now.repo.query.count",
        tags: [:source],
        description: "Total number of database queries executed"
      ),

      # Database connection queue time
      summary("findly_now.repo.query.queue_time",
        unit: {:native, :millisecond},
        description: "Time spent waiting for a database connection"
      ),

      # Database connection idle time
      summary("findly_now.repo.query.idle_time",
        unit: {:native, :millisecond},
        description: "Time the connection was idle before being checked out for the query"
      ),

      # =======================================================================
      # Oban Metrics
      # =======================================================================

      # Oban job execution duration
      summary("oban.job.stop.duration",
        unit: {:native, :millisecond},
        tags: [:worker, :queue],
        tag_values: &get_oban_job_tags/1,
        description: "Oban job execution duration in milliseconds"
      ),

      # Oban job count by status
      counter("oban.job.stop.count",
        tags: [:worker, :queue, :state],
        tag_values: &get_oban_job_status_tags/1,
        description: "Total number of Oban jobs processed"
      ),

      # Oban job exception count
      counter("oban.job.exception.count",
        tags: [:worker, :queue],
        tag_values: &get_oban_job_tags/1,
        description: "Total number of Oban job exceptions"
      ),

      # Oban queue depth (via periodic measurement)
      last_value("oban.queue.depth",
        tags: [:queue],
        description: "Number of jobs in queue (pending)"
      ),

      # =======================================================================
      # BEAM VM Metrics
      # =======================================================================

      # VM Memory
      last_value("vm.memory.total",
        unit: {:byte, :megabyte},
        description: "Total memory used by the VM"
      ),
      last_value("vm.memory.processes",
        unit: {:byte, :megabyte},
        description: "Memory used by processes"
      ),
      last_value("vm.memory.system",
        unit: {:byte, :megabyte},
        description: "Memory used by ETS and other system"
      ),
      last_value("vm.memory.binary",
        unit: {:byte, :megabyte},
        description: "Memory used by binaries"
      ),
      last_value("vm.memory.ets",
        unit: {:byte, :megabyte},
        description: "Memory used by ETS tables"
      ),

      # VM Run Queue Lengths (scheduler load)
      last_value("vm.total_run_queue_lengths.total",
        description: "Total run queue length (all schedulers)"
      ),
      last_value("vm.total_run_queue_lengths.cpu",
        description: "CPU run queue length"
      ),
      last_value("vm.total_run_queue_lengths.io",
        description: "IO run queue length"
      ),

      # VM Process Count
      last_value("vm.process_count",
        description: "Number of processes in the VM"
      ),

      # VM System Counts
      last_value("vm.system_counts.process_count", description: "Total number of processes"),
      last_value("vm.system_counts.atom_count", description: "Total number of atoms"),
      last_value("vm.system_counts.port_count", description: "Total number of ports"),

      # =======================================================================
      # Custom Application Metrics
      # =======================================================================

      # Rate limiter hits
      counter("findly_now.rate_limiter.check",
        tags: [:action, :result],
        description: "Rate limiter check results (allowed or blocked)"
      ),

      # Supabase Storage operations
      counter("findly_now.storage.operation",
        tags: [:operation, :result],
        description: "Storage operations (upload, download, delete)"
      ),

      # OpenAI API calls
      counter("findly_now.openai.request",
        tags: [:endpoint, :result],
        description: "OpenAI API requests"
      ),
      summary("findly_now.openai.duration",
        unit: {:native, :millisecond},
        tags: [:endpoint],
        description: "OpenAI API request duration"
      )
    ]
  end

  # ===========================================================================
  # Periodic Measurements
  # ===========================================================================

  defp periodic_measurements do
    [
      # A module, function and arguments to be invoked periodically
      # {FindlyNowWeb.Telemetry, :measure_oban_queue_depth, []},
      # {FindlyNowWeb.Telemetry, :measure_repo_pool_size, []}
    ]
  end

  # ===========================================================================
  # Tag Extraction Functions
  # ===========================================================================

  # Extract route from Phoenix metadata
  defp get_route_tag(%{conn: %{request_path: path, method: method}}) do
    %{route: "#{method} #{path}"}
  end

  defp get_route_tag(_), do: %{route: "unknown"}

  # Extract status and route from Phoenix metadata
  defp get_status_and_route_tags(metadata) do
    status =
      case metadata do
        %{conn: %{status: status}} -> div(status, 100) * 100
        _ -> 0
      end

    route =
      case metadata do
        %{conn: %{request_path: path, method: method}} -> "#{method} #{path}"
        _ -> "unknown"
      end

    %{status: status, route: route}
  end

  # Extract worker and queue from Oban job metadata
  defp get_oban_job_tags(%{job: %{worker: worker, queue: queue}}) do
    %{
      worker: worker |> to_string() |> String.split(".") |> List.last(),
      queue: queue
    }
  end

  defp get_oban_job_tags(_), do: %{worker: "unknown", queue: "unknown"}

  # Extract worker, queue, and state from Oban job metadata
  defp get_oban_job_status_tags(%{job: %{worker: worker, queue: queue, state: state}}) do
    %{
      worker: worker |> to_string() |> String.split(".") |> List.last(),
      queue: queue,
      state: state
    }
  end

  defp get_oban_job_status_tags(_), do: %{worker: "unknown", queue: "unknown", state: "unknown"}

  # ===========================================================================
  # Measurement Functions (for periodic polling)
  # ===========================================================================

  @doc """
  Measures Oban queue depth for each configured queue.
  Called periodically by telemetry_poller.
  """
  def measure_oban_queue_depth do
    queues = Application.get_env(:findly_now, Oban)[:queues] || []

    Enum.each(queues, fn {queue_name, _concurrency} ->
      # Query Oban for queue depth
      depth =
        Oban.check_queue(queue: queue_name)
        |> Map.get(:available, 0)

      :telemetry.execute(
        [:oban, :queue, :depth],
        %{depth: depth},
        %{queue: queue_name}
      )
    end)
  end

  @doc """
  Measures Ecto repository connection pool size.
  Called periodically by telemetry_poller.
  """
  def measure_repo_pool_size do
    pool_size = Application.get_env(:findly_now, FindlyNow.Repo)[:pool_size] || 10

    # Get actual pool metrics from DBConnection
    # This is a placeholder - actual implementation would query DBConnection.ConnectionPool

    :telemetry.execute(
      [:findly_now, :repo, :pool],
      %{size: pool_size},
      %{}
    )
  end
end
