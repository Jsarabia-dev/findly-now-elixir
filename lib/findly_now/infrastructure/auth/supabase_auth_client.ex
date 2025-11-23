defmodule FindlyNow.Infrastructure.Auth.SupabaseAuthClient do
  @moduledoc """
  Supabase Auth API client for magic link authentication.
  Infrastructure layer - handles external Supabase API calls.

  DDD Compliance:
  - Lives in Infrastructure layer
  - Used by Application layer commands
  - Never imported by Domain layer
  """

  require Logger

  @doc """
  Sends a magic link email via Supabase Auth.
  Returns {:ok, %{}} on success or {:error, reason} on failure.
  """
  @spec send_magic_link(String.t()) :: {:ok, map()} | {:error, term()}
  def send_magic_link(email) when is_binary(email) do
    base_url = get_supabase_url()
    anon_key = get_anon_key()

    case Req.post(
           "#{base_url}/auth/v1/magiclink",
           json: %{email: email},
           headers: [
             {"apikey", anon_key},
             {"Content-Type", "application/json"}
           ],
           retry: :transient,
           max_retries: 2
         ) do
      {:ok, %{status: 200}} ->
        Logger.info("[SupabaseAuthClient] Magic link sent to #{email}")
        {:ok, %{email: email, expires_in: 900}}

      {:ok, %{status: status, body: body}} ->
        Logger.error("[SupabaseAuthClient] Magic link failed: #{status} - #{inspect(body)}")
        {:error, {:http_error, status, body}}

      {:error, reason} ->
        Logger.error("[SupabaseAuthClient] Request failed: #{inspect(reason)}")
        {:error, reason}
    end
  end

  @doc """
  Verifies a magic link token with Supabase Auth.
  Returns {:ok, %{user_id: id, email: email}} or {:error, reason}.
  """
  @spec verify_token(String.t()) :: {:ok, map()} | {:error, term()}
  def verify_token(token) when is_binary(token) do
    base_url = get_supabase_url()
    anon_key = get_anon_key()

    case Req.get(
           "#{base_url}/auth/v1/user",
           headers: [
             {"apikey", anon_key},
             {"Authorization", "Bearer #{token}"}
           ]
         ) do
      {:ok, %{status: 200, body: %{"id" => id, "email" => email}}} ->
        Logger.info("[SupabaseAuthClient] Token verified for #{email}")
        {:ok, %{user_id: id, email: email}}

      {:ok, %{status: 401}} ->
        {:error, :invalid_token}

      {:ok, %{status: status, body: body}} ->
        Logger.error("[SupabaseAuthClient] Token verification failed: #{status}")
        {:error, {:http_error, status, body}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  # Private helpers

  defp get_supabase_url do
    System.get_env("SUPABASE_URL") ||
      Application.get_env(:findly_now, :supabase_url) ||
      raise "SUPABASE_URL environment variable not set"
  end

  defp get_anon_key do
    System.get_env("SUPABASE_ANON_KEY") ||
      Application.get_env(:findly_now, :supabase_anon_key) ||
      raise "SUPABASE_ANON_KEY environment variable not set"
  end
end
