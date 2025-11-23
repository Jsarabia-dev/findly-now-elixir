defmodule FindlyNow.Application.Accounts.Commands.VerifyMagicLink do
  @moduledoc """
  Application command: Verifies magic link token and returns JWT.
  Uses SupabaseAuthClient and Guardian (Infrastructure).

  DDD Compliance:
  - Lives in Application layer of Accounts context
  - Uses Infrastructure adapters (SupabaseAuthClient, Guardian)
  - Uses Accounts context public API
  """

  alias FindlyNow.Infrastructure.Auth.{SupabaseAuthClient, Guardian}
  alias FindlyNow.Accounts
  alias FindlyNow.Domain.Accounts.User
  require Logger

  @spec execute(String.t()) :: {:ok, User.t(), String.t()} | {:error, atom()}
  def execute(token) when is_binary(token) do
    case SupabaseAuthClient.verify_token(token) do
      {:ok, %{user_id: _supabase_id, email: email}} ->
        # Get or create user in our system
        user =
          case Accounts.get_user_by_email(email) do
            nil ->
              {:ok, user} = Accounts.create_user(%{email: email})
              user

            user ->
              user
          end

        # Generate Guardian JWT (Infrastructure)
        case Guardian.encode_and_sign(user) do
          {:ok, jwt, _claims} ->
            Logger.info("[VerifyMagicLink] User #{user.id} authenticated")
            {:ok, user, jwt}

          {:error, reason} ->
            Logger.error("[VerifyMagicLink] JWT generation failed: #{inspect(reason)}")
            {:error, :jwt_generation_failed}
        end

      {:error, :invalid_token} ->
        {:error, :invalid_token}

      {:error, reason} ->
        Logger.error("[VerifyMagicLink] Token verification failed: #{inspect(reason)}")
        {:error, :token_verification_failed}
    end
  end
end
