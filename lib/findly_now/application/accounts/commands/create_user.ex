defmodule FindlyNow.Application.Accounts.Commands.CreateUser do
  @moduledoc """
  Application command: Create a new user.

  Uses AccountsRepo for persistence.
  """
  alias FindlyNow.Domain.Accounts.User
  alias FindlyNow.Infrastructure.Persistence.Repos.AccountsRepo

  @spec execute(map()) :: {:ok, User.t()} | {:error, Ecto.Changeset.t()}
  def execute(attrs) do
    attrs = normalize_email(attrs)

    %User{}
    |> User.changeset(attrs)
    |> AccountsRepo.insert()
  end

  defp normalize_email(attrs) when is_map(attrs) do
    case Map.get(attrs, :email) || Map.get(attrs, "email") do
      nil -> attrs
      email -> Map.put(attrs, :email, String.downcase(email))
    end
  end
end
