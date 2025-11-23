defmodule FindlyNow.Application.Posts.Commands.MarkResolved do
  @moduledoc "Application command: Mark a post as resolved"

  alias FindlyNow.Application.Posts.Queries
  alias FindlyNow.Application.Posts.Commands

  @spec execute(String.t()) :: {:ok, map()} | {:error, :post_not_found | Ecto.Changeset.t()}
  def execute(id) do
    case Queries.GetPost.execute(id) do
      nil -> {:error, :post_not_found}
      post -> Commands.UpdatePost.execute(post, %{status: "resolved"})
    end
  end
end
