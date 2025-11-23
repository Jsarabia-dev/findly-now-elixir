defmodule FindlyNow.RateLimiter do
  @moduledoc """
  Simple ETS-based rate limiting for MVP.

  Tracks rate limits in memory using ETS. In production, consider Redis or database-backed
  rate limiting for distributed systems.

  Rate limits are defined per LIMITS.md:
  - Magic link requests: 5 per email per hour, 20 per IP per hour
  - Post creation: 10 per day per user, 100 per day per org
  - Contact owner: 3 per day per recipient+sender, 10 per day per sender
  - Search: 60 per minute per user
  - API: 1000 per hour per user
  """

  use GenServer
  require Logger

  @table_name :rate_limiter
  @cleanup_interval :timer.minutes(5)

  # Client API

  @doc """
  Starts the RateLimiter GenServer.
  """
  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @doc """
  Checks if a rate limit has been exceeded.

  Returns `:ok` if under limit, or `{:error, :rate_limit_exceeded, retry_after_seconds}` if exceeded.

  ## Examples

      iex> RateLimiter.check_rate_limit("magic_link:user@example.com", 5, 3600)
      :ok

      iex> RateLimiter.check_rate_limit("magic_link:user@example.com", 5, 3600)
      {:error, :rate_limit_exceeded, 3540}

  """
  @spec check_rate_limit(String.t(), pos_integer(), pos_integer()) ::
          :ok | {:error, :rate_limit_exceeded, pos_integer()}
  def check_rate_limit(key, limit, window_seconds) do
    GenServer.call(__MODULE__, {:check_rate_limit, key, limit, window_seconds})
  end

  @doc """
  Increments the counter for a rate limit key.

  Creates a new entry if the key doesn't exist or has expired.

  ## Examples

      iex> RateLimiter.increment("post_create:user:123", 86400)
      {:ok, 1}

  """
  @spec increment(String.t(), pos_integer()) :: {:ok, pos_integer()}
  def increment(key, window_seconds) do
    GenServer.call(__MODULE__, {:increment, key, window_seconds})
  end

  @doc """
  Resets the counter for a rate limit key.

  Useful for testing or manual override.

  ## Examples

      iex> RateLimiter.reset("magic_link:user@example.com")
      :ok

  """
  @spec reset(String.t()) :: :ok
  def reset(key) do
    GenServer.call(__MODULE__, {:reset, key})
  end

  @doc """
  Gets the current count and reset time for a key.

  Returns `nil` if key doesn't exist or has expired.

  ## Examples

      iex> RateLimiter.get_status("search:user:123")
      {count: 5, resets_at: ~U[2025-09-29 23:00:00Z]}

  """
  @spec get_status(String.t()) :: {pos_integer(), DateTime.t()} | nil
  def get_status(key) do
    case :ets.lookup(@table_name, key) do
      [{^key, count, reset_at}] ->
        if DateTime.compare(DateTime.utc_now(), reset_at) == :lt do
          {count, reset_at}
        else
          nil
        end

      [] ->
        nil
    end
  end

  # Server Callbacks

  @impl true
  def init(_opts) do
    :ets.new(@table_name, [:named_table, :public, read_concurrency: true])
    schedule_cleanup()
    {:ok, %{}}
  end

  @impl true
  def handle_call({:check_rate_limit, key, limit, window_seconds}, _from, state) do
    now = DateTime.utc_now()

    case :ets.lookup(@table_name, key) do
      [{^key, count, reset_at}] ->
        if DateTime.compare(now, reset_at) == :lt do
          # Within window
          if count >= limit do
            retry_after = DateTime.diff(reset_at, now)
            {:reply, {:error, :rate_limit_exceeded, retry_after}, state}
          else
            {:reply, :ok, state}
          end
        else
          # Window expired, allow
          {:reply, :ok, state}
        end

      [] ->
        # No entry, allow
        {:reply, :ok, state}
    end
  end

  @impl true
  def handle_call({:increment, key, window_seconds}, _from, state) do
    now = DateTime.utc_now()
    reset_at = DateTime.add(now, window_seconds, :second)

    result =
      case :ets.lookup(@table_name, key) do
        [{^key, count, old_reset_at}] ->
          if DateTime.compare(now, old_reset_at) == :lt do
            # Within window, increment
            new_count = count + 1
            :ets.insert(@table_name, {key, new_count, old_reset_at})
            {:ok, new_count}
          else
            # Window expired, reset
            :ets.insert(@table_name, {key, 1, reset_at})
            {:ok, 1}
          end

        [] ->
          # New entry
          :ets.insert(@table_name, {key, 1, reset_at})
          {:ok, 1}
      end

    {:reply, result, state}
  end

  @impl true
  def handle_call({:reset, key}, _from, state) do
    :ets.delete(@table_name, key)
    {:reply, :ok, state}
  end

  @impl true
  def handle_call({:check_and_increment, key, limit, window_seconds}, _from, state) do
    # ATOMIC: Check and increment in a single GenServer call to avoid race conditions
    # This prevents the scenario where multiple processes check (pass) then all increment
    now = DateTime.utc_now()
    reset_at = DateTime.add(now, window_seconds, :second)

    result =
      case :ets.lookup(@table_name, key) do
        [{^key, count, old_reset_at}] ->
          # Entry exists - check if window expired first
          if DateTime.compare(now, old_reset_at) == :lt do
            # Within window - check limit before incrementing
            if count >= limit do
              # Limit exceeded - do NOT increment
              retry_after = DateTime.diff(old_reset_at, now)
              {:error, :rate_limit_exceeded, retry_after}
            else
              # Under limit - increment atomically
              new_count = count + 1
              :ets.insert(@table_name, {key, new_count, old_reset_at})
              :ok
            end
          else
            # Window expired - reset counter to 1
            :ets.insert(@table_name, {key, 1, reset_at})
            :ok
          end

        [] ->
          # No entry exists - create with count = 1
          :ets.insert(@table_name, {key, 1, reset_at})
          :ok
      end

    {:reply, result, state}
  end

  @impl true
  def handle_info(:cleanup_expired, state) do
    cleanup_expired_entries()
    schedule_cleanup()
    {:noreply, state}
  end

  # Private Functions

  defp schedule_cleanup do
    Process.send_after(self(), :cleanup_expired, @cleanup_interval)
  end

  defp cleanup_expired_entries do
    now = DateTime.utc_now()

    # Get all entries and filter expired ones
    expired_keys =
      :ets.tab2list(@table_name)
      |> Enum.filter(fn {_key, _count, reset_at} ->
        DateTime.compare(reset_at, now) == :lt
      end)
      |> Enum.map(fn {key, _count, _reset_at} -> key end)

    # Delete expired entries
    Enum.each(expired_keys, fn key -> :ets.delete(@table_name, key) end)

    Logger.debug("[RateLimiter] Cleaned up #{length(expired_keys)} expired entries")
  end

  # Helper Functions

  @doc """
  Atomically checks rate limit and increments counter if under limit.

  This is the PREFERRED function for rate limiting as it prevents race conditions.
  The check and increment happen in a single GenServer call, ensuring atomicity.

  Returns `:ok` if under limit (and increments), or error tuple if exceeded.

  ## Examples

      iex> RateLimiter.check_and_increment("api:user:123", 1000, 3600)
      :ok

      iex> RateLimiter.check_and_increment("api:user:123", 1000, 3600)
      {:error, :rate_limit_exceeded, 3590}

  """
  @spec check_and_increment(String.t(), pos_integer(), pos_integer()) ::
          :ok | {:error, :rate_limit_exceeded, pos_integer()}
  def check_and_increment(key, limit, window_seconds) do
    # Use atomic GenServer handler instead of separate check + increment calls
    # This prevents race conditions where multiple processes could exceed the limit
    GenServer.call(__MODULE__, {:check_and_increment, key, limit, window_seconds})
  end
end
