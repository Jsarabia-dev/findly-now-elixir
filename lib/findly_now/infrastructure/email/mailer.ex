defmodule FindlyNow.Mailer do
  @moduledoc """
  Swoosh mailer for sending transactional emails.

  Configured via runtime.exs with SMTP adapter in production
  and Local adapter in development.
  """

  use Swoosh.Mailer, otp_app: :findly_now
end
