defmodule FindlyNow.Application.Organizations.Commands.UpdateOrg do
  @moduledoc """
  Command: Update organization.
  """

  alias FindlyNow.Domain.Organizations.Organization
  alias FindlyNow.Infrastructure.Persistence.Repos.OrganizationsRepo

  @spec execute(Organization.t(), map()) ::
          {:ok, Organization.t()} | {:error, Ecto.Changeset.t()}
  def execute(%Organization{} = org, attrs) do
    org
    |> Organization.changeset(attrs)
    |> OrganizationsRepo.update_org()
  end
end
