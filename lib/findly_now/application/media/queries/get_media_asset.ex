defmodule FindlyNow.Application.Media.Queries.GetMediaAsset do
  @moduledoc "Application query: Get a media asset by ID"

  alias FindlyNow.Infrastructure.Persistence.Repos.MediaRepo
  alias FindlyNow.Domain.Media.MediaAsset

  @spec execute(String.t()) :: MediaAsset.t() | nil
  def execute(id) do
    MediaRepo.get(id)
  end
end
