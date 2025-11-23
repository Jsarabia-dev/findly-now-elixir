defmodule FindlyNow.Infrastructure.Auth.Guardian do
  @moduledoc """
  Guardian JWT token generation and verification.
  Infrastructure layer - handles JWT tokens.

  DDD Compliance:
  - Lives in Infrastructure layer
  - Used by Application layer commands for token generation
  - Interacts with Accounts context via public API
  """
  use Guardian, otp_app: :findly_now

  alias FindlyNow.Accounts

  @doc """
  Encodes the user into the JWT token subject.
  """
  @spec subject_for_token(map(), map()) :: {:ok, String.t()} | {:error, atom()}
  # GUARDIAN JWT PATTERN: subject_for_token/2 callback
  # - Called when generating a JWT token via Guardian.encode_and_sign/2
  # - First param: resource (typically a User struct)
  # - Second param: claims map (additional JWT claims like exp, iat, aud)
  # - Must return {:ok, subject_string} where subject becomes the "sub" claim in JWT
  # - The "sub" (subject) claim uniquely identifies the user
  def subject_for_token(%{id: id}, _claims) do
    {:ok, to_string(id)}
  end

  # Fallback clause for invalid resources (missing :id field)
  def subject_for_token(_, _) do
    {:error, :invalid_subject}
  end

  @doc """
  Retrieves the user from the JWT token subject.
  Uses Accounts context public API (DDD-compliant).
  """
  @spec resource_from_claims(map()) :: {:ok, map()} | {:error, atom()}
  # GUARDIAN JWT PATTERN: resource_from_claims/1 callback
  # - Called when verifying a JWT token via Guardian.decode_and_verify/1
  # - Receives decoded JWT claims map (includes "sub", "exp", "iat", etc.)
  # - Must return {:ok, resource} to load the user from the "sub" claim
  # - This allows Guardian to validate the token AND load associated user in one step
  def resource_from_claims(%{"sub" => id}) do
    case Accounts.get_user(id) do
      nil -> {:error, :user_not_found}
      user -> {:ok, user}
    end
  end

  # Fallback clause for malformed claims (missing "sub")
  def resource_from_claims(_), do: {:error, :invalid_claims}
end
