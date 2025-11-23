defmodule FindlyNow.Application.Accounts.Commands.UpdateUser do
  @moduledoc "Application command: Update a user"

  alias FindlyNow.Domain.Accounts.User
  alias FindlyNow.Infrastructure.Persistence.Repos.AccountsRepo

  @spec execute(User.t(), map()) :: {:ok, User.t()} | {:error, Ecto.Changeset.t()}
  def execute(%User{} = user, attrs) do
    attrs = normalize_email(attrs)

    user
    |> User.changeset(attrs)
    |> AccountsRepo.update()
  end

  defp normalize_email(attrs) when is_map(attrs) do
    case Map.get(attrs, :email) || Map.get(attrs, "email") do
      nil -> attrs
      email -> Map.put(attrs, :email, String.downcase(email))
    end
  end
end
