defmodule FindlyNow.Application.Media.Queries.GetPostMedia do
  @moduledoc """
  Application query: Get all media assets for a post.
  """
  alias FindlyNow.Infrastructure.Persistence.Repos.MediaRepo
  alias FindlyNow.Domain.Media.MediaAsset

  @spec execute(String.t()) :: [MediaAsset.t()]
  def execute(post_id) do
    MediaRepo.list_by_post(post_id)
  end
end
