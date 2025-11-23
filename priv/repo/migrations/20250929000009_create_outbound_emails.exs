defmodule FindlyNow.Repo.Migrations.CreateOutboundEmails do
  use Ecto.Migration

  def change do
    create table(:outbound_emails, primary_key: false) do
      add :id, :uuid, primary_key: true, default: fragment("gen_random_uuid()")
      add :to, :string, null: false
      add :reply_to, :string
      add :template, :string, null: false
      add :status, :string, null: false, default: "queued"
      add :sent_at, :utc_datetime
      add :metadata, :map, default: %{}

      timestamps()
    end

    create index(:outbound_emails, [:to])
    create index(:outbound_emails, [:status])
    create index(:outbound_emails, [:template])
    create index(:outbound_emails, [:inserted_at])
  end
end
