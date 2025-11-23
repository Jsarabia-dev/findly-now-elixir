defmodule FindlyNow.Application.Media.Queries.GetMediaForPosts do
  @moduledoc """
  Query to fetch media assets for multiple posts in a single database query.

  This is optimized to avoid N+1 queries when loading media for multiple posts,
  such as in search results or list views.

  ## Returns
  Map where keys are post_ids and values are lists of MediaAsset structs.

  ## Example

      GetMediaForPosts.execute([post_id1, post_id2])
      # => %{
      #   post_id1 => [%MediaAsset{}, ...],
      #   post_id2 => [%MediaAsset{}, ...]
      # }
  """

  alias FindlyNow.Infrastructure.Persistence.Repos.MediaRepo
  alias FindlyNow.Domain.Media.MediaAsset

  @spec execute([String.t()]) :: %{String.t() => [MediaAsset.t()]}
  def execute(post_ids) when is_list(post_ids) do
    MediaRepo.get_for_posts(post_ids)
  end

  @spec execute(any()) :: %{}
  def execute(_), do: %{}
end
