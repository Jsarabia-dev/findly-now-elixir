defmodule FindlyNow.Application.Mailers.Commands.TrackEmail do
  @moduledoc """
  Command: Track outbound email.
  """

  alias FindlyNow.Domain.Mailers.OutboundEmail
  alias FindlyNow.Infrastructure.Persistence.Repos.MailersRepo

  @spec execute(map()) :: {:ok, map()} | {:error, Ecto.Changeset.t()}
  def execute(attrs) do
    %OutboundEmail{}
    |> OutboundEmail.changeset(attrs)
    |> MailersRepo.insert()
  end
end
