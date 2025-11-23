defmodule FindlyNow.Application.Accounts.Commands.CreateMagicLink do
  @moduledoc """
  Application command: Creates a magic link for user authentication.
  Uses SupabaseAuthClient (Infrastructure) to send email.

  DDD Compliance:
  - Lives in Application layer of Accounts context
  - Uses Infrastructure adapters (SupabaseAuthClient)
  - Uses Accounts context public API for user operations
  """

  alias FindlyNow.Infrastructure.Auth.SupabaseAuthClient
  alias FindlyNow.Accounts
  require Logger

  @spec execute(String.t()) :: {:ok, map()} | {:error, atom()}
  def execute(email) when is_binary(email) do
    # Ensure user exists or create
    _user =
      case Accounts.get_user_by_email(email) do
        nil ->
          {:ok, user} = Accounts.create_user(%{email: email})
          user

        user ->
          user
      end

    # Send magic link via Supabase (Infrastructure adapter)
    case SupabaseAuthClient.send_magic_link(email) do
      {:ok, result} ->
        Logger.info("[CreateMagicLink] Magic link sent to #{email}")
        {:ok, result}

      {:error, reason} ->
        Logger.error("[CreateMagicLink] Failed to send magic link: #{inspect(reason)}")
        {:error, reason}
    end
  end
end
