defmodule FindlyNow.MailersTest do
  use FindlyNow.DataCase, async: true

  alias FindlyNow.Mailers
  alias FindlyNow.Domain.Mailers.OutboundEmail

  describe "track_email/1" do
    test "creates an outbound email record with valid attributes" do
      attrs = %{
        to: "recipient@example.com",
        reply_to: "sender@example.com",
        template: "contact_owner",
        status: "sent",
        sent_at: DateTime.utc_now(),
        metadata: %{"post_id" => Ecto.UUID.generate()}
      }

      assert {:ok, %OutboundEmail{} = email} = Mailers.track_email(attrs)
      assert email.to == "recipient@example.com"
      assert email.reply_to == "sender@example.com"
      assert email.template == "contact_owner"
      assert email.status == "sent"
      assert email.sent_at != nil
    end

    test "creates a failed email record" do
      attrs = %{
        to: "recipient@example.com",
        reply_to: "sender@example.com",
        template: "match_confirmed",
        status: "failed",
        sent_at: nil,
        metadata: %{"error" => "SMTP connection failed"}
      }

      assert {:ok, %OutboundEmail{} = email} = Mailers.track_email(attrs)
      assert email.status == "failed"
      assert email.sent_at == nil
      assert email.metadata["error"] == "SMTP connection failed"
    end

    test "creates email with minimal required fields" do
      attrs = %{
        to: "test@example.com",
        template: "test_template",
        status: "sent"
      }

      assert {:ok, %OutboundEmail{} = email} = Mailers.track_email(attrs)
      assert email.to == "test@example.com"
      assert email.template == "test_template"
    end

    test "allows different template types" do
      templates = ["contact_owner", "match_confirmed", "welcome", "invite"]

      for template <- templates do
        attrs = %{
          to: "test@example.com",
          template: template,
          status: "sent"
        }

        assert {:ok, %OutboundEmail{} = email} = Mailers.track_email(attrs)
        assert email.template == template
      end
    end

    test "allows different status values" do
      statuses = ["sent", "failed", "pending"]

      for status <- statuses do
        attrs = %{
          to: "test@example.com",
          template: "test",
          status: status
        }

        assert {:ok, %OutboundEmail{} = email} = Mailers.track_email(attrs)
        assert email.status == status
      end
    end

    test "stores metadata as map" do
      metadata = %{
        "post_id" => Ecto.UUID.generate(),
        "sender_id" => Ecto.UUID.generate(),
        "match_id" => Ecto.UUID.generate(),
        "custom_field" => "custom_value"
      }

      attrs = %{
        to: "test@example.com",
        template: "test",
        status: "sent",
        metadata: metadata
      }

      assert {:ok, %OutboundEmail{} = email} = Mailers.track_email(attrs)
      assert email.metadata == metadata
      assert email.metadata["custom_field"] == "custom_value"
    end
  end

  describe "send_match_confirmed/2" do
    test "enqueues match confirmation email job" do
      match = insert(:match)
      user = insert(:user)

      assert {:ok, %Oban.Job{} = job} = Mailers.send_match_confirmed(match.id, user.id)
      assert job.args["match_id"] == match.id
      assert job.args["confirmer_id"] == user.id
    end

    test "enqueues job to mailers queue" do
      match = insert(:match)
      user = insert(:user)

      assert {:ok, %Oban.Job{} = job} = Mailers.send_match_confirmed(match.id, user.id)
      assert job.queue == :mailers
    end
  end

  describe "send_contact_owner/3" do
    test "enqueues contact owner email job" do
      post = insert(:post)
      sender = insert(:user)
      message = "Hello, I found your item!"

      assert {:ok, %Oban.Job{} = job} =
               Mailers.send_contact_owner(post.id, sender.id, message)

      assert job.args["post_id"] == post.id
      assert job.args["sender_id"] == sender.id
      assert job.args["message"] == message
    end

    test "enqueues job to mailers queue" do
      post = insert(:post)
      sender = insert(:user)

      assert {:ok, %Oban.Job{} = job} =
               Mailers.send_contact_owner(post.id, sender.id, "Test message")

      assert job.queue == :mailers
    end

    test "handles long messages" do
      post = insert(:post)
      sender = insert(:user)
      long_message = String.duplicate("This is a long message. ", 50)

      assert {:ok, %Oban.Job{} = job} =
               Mailers.send_contact_owner(post.id, sender.id, long_message)

      assert job.args["message"] == long_message
    end
  end
end
