defmodule FindlyNow.Domain.Mailers.OutboundEmail do
  @moduledoc """
  OutboundEmail entity - Domain layer.

  Represents an outbound email sent by the system for tracking and auditing.
  """
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "outbound_emails" do
    field :to, :string
    field :reply_to, :string
    field :template, :string
    field :status, :string, default: "queued"
    field :sent_at, :utc_datetime
    field :metadata, :map, default: %{}

    timestamps()
  end

  @doc false
  def changeset(outbound_email, attrs) do
    outbound_email
    |> cast(attrs, [:to, :reply_to, :template, :status, :sent_at, :metadata])
    |> validate_required([:to, :template, :status])
    |> validate_format(:to, ~r/^[^\s]+@[^\s]+$/, message: "must be a valid email")
    |> validate_inclusion(:status, ["queued", "sent", "failed"])
    |> validate_inclusion(:template, [
      "match_confirmed",
      "contact_owner",
      "org_invite",
      "magic_link"
    ])
  end
end
