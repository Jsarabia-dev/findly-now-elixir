defmodule FindlyNow.Infrastructure.Persistence.Repos.MailersRepo do
  @moduledoc """
  Repository for Mailers bounded context - Infrastructure layer.

  Handles all database operations for OutboundEmail entities.
  """
  import Ecto.Query
  alias FindlyNow.Repo
  alias FindlyNow.Domain.Mailers.OutboundEmail

  @doc "Get outbound email by ID"
  @spec get(binary()) :: OutboundEmail.t() | nil
  def get(id) do
    Repo.get(OutboundEmail, id)
  end

  @doc "Insert new outbound email"
  @spec insert(Ecto.Changeset.t()) :: {:ok, OutboundEmail.t()} | {:error, Ecto.Changeset.t()}
  def insert(changeset) do
    Repo.insert(changeset)
  end

  @doc "Update outbound email"
  @spec update(Ecto.Changeset.t()) :: {:ok, OutboundEmail.t()} | {:error, Ecto.Changeset.t()}
  def update(changeset) do
    Repo.update(changeset)
  end

  @doc "Check if email was already sent for specific template and metadata"
  @spec exists_by_template_and_metadata?(String.t(), String.t(), any()) :: boolean()
  def exists_by_template_and_metadata?(template, metadata_key, metadata_value) do
    OutboundEmail
    |> where([e], e.template == ^template)
    |> where([e], fragment("?->? = ?", e.metadata, ^metadata_key, ^metadata_value))
    |> Repo.exists?()
  end

  @doc "List outbound emails by status"
  @spec list_by_status(String.t()) :: [OutboundEmail.t()]
  def list_by_status(status) do
    OutboundEmail
    |> where([e], e.status == ^status)
    |> order_by([e], desc: e.inserted_at)
    |> Repo.all()
  end

  @doc "List recent outbound emails to recipient"
  @spec list_recent_to_recipient(String.t(), DateTime.t()) :: [OutboundEmail.t()]
  def list_recent_to_recipient(to_email, since_datetime) do
    OutboundEmail
    |> where([e], e.to == ^to_email)
    |> where([e], e.inserted_at > ^since_datetime)
    |> Repo.all()
  end
end
