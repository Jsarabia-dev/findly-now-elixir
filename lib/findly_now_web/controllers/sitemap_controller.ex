defmodule FindlyNowWeb.SitemapController do
  use FindlyNowWeb, :controller

  alias FindlyNow.Posts

  @doc """
  Generates sitemap.xml dynamically with all public pages
  """
  def index(conn, _params) do
    # Get all active posts for sitemap
    posts = Posts.search_posts(%{"status" => "active", "limit" => 1000})

    # Build sitemap XML
    sitemap = build_sitemap(posts)

    conn
    |> put_resp_content_type("application/xml")
    |> send_resp(200, sitemap)
  end

  defp build_sitemap(posts) do
    base_url = "https://findly-now.com"

    static_urls = [
      {"/", "daily", "1.0"},
      {"/posts", "daily", "0.9"},
      {"/auth", "monthly", "0.5"},
      {"/signup", "monthly", "0.5"}
    ]

    post_urls =
      Enum.map(posts, fn post ->
        {"/posts/#{post.id}", "weekly", "0.8", post.updated_at}
      end)

    all_urls = static_urls ++ post_urls

    """
    <?xml version="1.0" encoding="UTF-8"?>
    <urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
    #{Enum.map_join(all_urls, "\n", &build_url_entry(&1, base_url))}
    </urlset>
    """
  end

  defp build_url_entry({path, changefreq, priority}, base_url) do
    """
      <url>
        <loc>#{base_url}#{path}</loc>
        <changefreq>#{changefreq}</changefreq>
        <priority>#{priority}</priority>
      </url>
    """
  end

  defp build_url_entry({path, changefreq, priority, last_mod}, base_url) do
    lastmod = DateTime.to_date(last_mod)

    """
      <url>
        <loc>#{base_url}#{path}</loc>
        <lastmod>#{lastmod}</lastmod>
        <changefreq>#{changefreq}</changefreq>
        <priority>#{priority}</priority>
      </url>
    """
  end
end
