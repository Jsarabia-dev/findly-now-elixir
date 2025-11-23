defmodule FindlyNow.Application.Matching.Workers.GenerateCandidatesWorker do
  @moduledoc """
  Oban worker for generating match candidates - Application layer.

  Uses AI-powered matching algorithm considering:
  - Text similarity (caption + tags)
  - Geographic proximity
  - Time proximity

  This worker is idempotent - checks if matches were generated recently.

  DDD Compliance:
  - Lives in Matching bounded context (application layer)
  - Uses MatchingRepo for same-context operations
  - Uses Posts context API for cross-context operations
  - Never directly accesses Post schema
  """
  use Oban.Worker, queue: :matching, max_attempts: 3

  alias FindlyNow.Posts
  alias FindlyNow.Domain.Matching.Match
  alias FindlyNow.Infrastructure.Persistence.Repos.MatchingRepo

  require Logger

  @impl Oban.Worker
  @spec perform(Oban.Job.t()) :: :ok | {:error, atom()}
  def perform(%Oban.Job{args: %{"post_id" => post_id}}) do
    # IDEMPOTENCY PATTERN: Check if work was already done before performing it
    # This makes the job safe to retry - running it multiple times has same effect as running once
    # Prevents duplicate match generation if job is retried due to crash or network issue
    # Idempotency check: skip if matches generated recently (within 1 hour)
    one_hour_ago = DateTime.add(DateTime.utc_now(), -3600, :second)

    case MatchingRepo.exists_recent?(post_id, one_hour_ago) do
      true ->
        # Work already done - return :ok without doing anything (idempotent)
        Logger.info(
          "[GenerateCandidatesWorker] Matches recently generated for post #{post_id}, skipping"
        )

        :ok

      false ->
        generate_candidates(post_id)
    end
  end

  defp generate_candidates(post_id) do
    case Posts.get_post(post_id) do
      nil ->
        {:error, :post_not_found}

      source_post ->
        Logger.info("[GenerateCandidatesWorker] Generating match candidates for post #{post_id}")

        # Find opposite type posts (LOST <-> FOUND)
        opposite_type = if source_post.type == "LOST", do: "FOUND", else: "LOST"

        candidate_posts = find_candidate_posts(source_post, opposite_type)

        # Calculate match scores and create Match records
        matches =
          candidate_posts
          |> Enum.map(fn candidate ->
            score = calculate_match_score(source_post, candidate)
            reasons = generate_match_reasons(source_post, candidate, score)

            {candidate, score, reasons}
          end)
          |> Enum.filter(fn {_candidate, score, _reasons} -> score >= 50 end)
          |> Enum.sort_by(fn {_candidate, score, _reasons} -> score end, :desc)
          |> Enum.take(10)

        # Create Match records via repository
        Enum.each(matches, fn {candidate, score, reasons} ->
          %Match{}
          |> Match.changeset(%{
            post_id: source_post.id,
            candidate_post_id: candidate.id,
            score: score,
            reasons: reasons,
            status: "pending"
          })
          |> MatchingRepo.insert()
        end)

        Logger.info(
          "[GenerateCandidatesWorker] Created #{length(matches)} match candidates for post #{post_id}"
        )

        :ok
    end
  end

  defp find_candidate_posts(source_post, opposite_type) do
    thirty_days_ago = DateTime.add(DateTime.utc_now(), -30 * 24 * 3600, :second)

    filters = %{
      "type" => opposite_type,
      "since" => DateTime.to_iso8601(thirty_days_ago),
      "limit" => 50
    }

    # Add location filter if source post has location
    filters =
      if source_post.location do
        %Geo.Point{coordinates: {lng, lat}} = source_post.location

        Map.merge(filters, %{
          "lat" => lat,
          "lng" => lng,
          "radius" => 100
        })
      else
        filters
      end

    Posts.search_posts(filters)
  end

  defp calculate_match_score(source_post, candidate_post) do
    text_score = calculate_text_similarity(source_post, candidate_post)
    geo_score = calculate_geo_proximity(source_post, candidate_post)
    time_score = calculate_time_proximity(source_post, candidate_post)

    # Weighted average: 50% text, 30% geo, 20% time
    round(text_score * 0.5 + geo_score * 0.3 + time_score * 0.2)
  end

  defp calculate_text_similarity(source, candidate) do
    source_text = extract_text(source)
    candidate_text = extract_text(candidate)

    # Simple keyword overlap algorithm
    source_words = source_text |> String.downcase() |> String.split() |> MapSet.new()
    candidate_words = candidate_text |> String.downcase() |> String.split() |> MapSet.new()

    if MapSet.size(source_words) == 0 or MapSet.size(candidate_words) == 0 do
      0
    else
      intersection = MapSet.intersection(source_words, candidate_words)
      union = MapSet.union(source_words, candidate_words)

      round(MapSet.size(intersection) / MapSet.size(union) * 100)
    end
  end

  defp calculate_geo_proximity(source, candidate) do
    case {source.location, candidate.location} do
      {%Geo.Point{coordinates: {lng1, lat1}}, %Geo.Point{coordinates: {lng2, lat2}}} ->
        distance_km = haversine_distance(lat1, lng1, lat2, lng2)

        cond do
          distance_km <= 1 -> 100
          distance_km <= 5 -> 80
          distance_km <= 20 -> 60
          distance_km <= 50 -> 40
          distance_km <= 100 -> 20
          true -> 0
        end

      _ ->
        # No location data
        0
    end
  end

  defp calculate_time_proximity(source, candidate) do
    time_diff_hours =
      DateTime.diff(source.inserted_at, candidate.inserted_at) |> abs() |> div(3600)

    cond do
      time_diff_hours <= 24 -> 100
      time_diff_hours <= 168 -> 80
      time_diff_hours <= 336 -> 60
      time_diff_hours <= 720 -> 40
      true -> 20
    end
  end

  defp generate_match_reasons(source, candidate, score) do
    initial_reasons = []

    # Text similarity
    reasons_with_text =
      if score >= 60 do
        ["High text similarity in description" | initial_reasons]
      else
        initial_reasons
      end

    # Geographic proximity
    reasons_with_location =
      case {source.location, candidate.location} do
        {%Geo.Point{coordinates: {lng1, lat1}}, %Geo.Point{coordinates: {lng2, lat2}}} ->
          distance_km = haversine_distance(lat1, lng1, lat2, lng2)

          if distance_km <= 5 do
            ["Within #{Float.round(distance_km, 1)} km" | reasons_with_text]
          else
            reasons_with_text
          end

        _ ->
          reasons_with_text
      end

    # Time proximity
    time_diff_hours =
      DateTime.diff(source.inserted_at, candidate.inserted_at) |> abs() |> div(3600)

    reasons_with_time =
      if time_diff_hours <= 48 do
        ["Posted within 48 hours" | reasons_with_location]
      else
        reasons_with_location
      end

    # Common tags
    common_tags =
      MapSet.intersection(
        MapSet.new(source.tags || []),
        MapSet.new(candidate.tags || [])
      )
      |> MapSet.to_list()

    if length(common_tags) > 0 do
      ["Common tags: #{Enum.join(common_tags, ", ")}" | reasons_with_time]
    else
      reasons_with_time
    end
  end

  defp extract_text(post) do
    [post.caption || "", Enum.join(post.tags || [], " ")]
    |> Enum.join(" ")
  end

  defp haversine_distance(lat1, lon1, lat2, lon2) do
    # Earth radius in kilometers
    r = 6371.0

    # Convert to radians
    lat1_rad = lat1 * :math.pi() / 180
    lat2_rad = lat2 * :math.pi() / 180
    delta_lat = (lat2 - lat1) * :math.pi() / 180
    delta_lon = (lon2 - lon1) * :math.pi() / 180

    # Haversine formula
    a =
      :math.sin(delta_lat / 2) * :math.sin(delta_lat / 2) +
        :math.cos(lat1_rad) * :math.cos(lat2_rad) *
          :math.sin(delta_lon / 2) * :math.sin(delta_lon / 2)

    c = 2 * :math.atan2(:math.sqrt(a), :math.sqrt(1 - a))

    r * c
  end
end
