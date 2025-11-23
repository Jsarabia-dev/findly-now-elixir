defmodule FindlyNowWeb.SEO do
  @moduledoc """
  SEO helper functions for generating meta tags and structured data.
  """

  @doc """
  Generates Organization JSON-LD structured data for schema.org
  """
  def organization_schema do
    Jason.encode!(%{
      "@context" => "https://schema.org",
      "@type" => "Organization",
      "name" => "Findly Now",
      "url" => "https://findly-now.com",
      "logo" => "https://findly-now.com/images/logo.png",
      "description" =>
        "AI-powered lost and found platform helping reunite items with their owners",
      "sameAs" => [
        "https://twitter.com/findlynow",
        "https://facebook.com/findlynow",
        "https://instagram.com/findlynow"
      ],
      "contactPoint" => %{
        "@type" => "ContactPoint",
        "contactType" => "customer support",
        "email" => "support@findly-now.com"
      }
    })
  end

  @doc """
  Generates WebSite JSON-LD structured data with search action
  """
  def website_schema do
    Jason.encode!(%{
      "@context" => "https://schema.org",
      "@type" => "WebSite",
      "name" => "Findly Now",
      "url" => "https://findly-now.com",
      "potentialAction" => %{
        "@type" => "SearchAction",
        "target" => "https://findly-now.com/posts?q={search_term_string}",
        "query-input" => "required name=search_term_string"
      }
    })
  end

  @doc """
  Generates Item (lost/found) JSON-LD structured data
  """
  def item_schema(post) do
    Jason.encode!(%{
      "@context" => "https://schema.org",
      "@type" => "Product",
      "name" => post.caption || "Lost or Found Item",
      "description" => post.caption,
      "image" => post.thumbnail_url,
      "offers" => %{
        "@type" => "Offer",
        "price" => "0",
        "priceCurrency" => "USD",
        "availability" => "https://schema.org/InStock"
      },
      "category" => if(post.type == "LOST", do: "Lost Item", else: "Found Item"),
      "additionalProperty" => [
        %{
          "@type" => "PropertyValue",
          "name" => "Status",
          "value" => post.status
        },
        %{
          "@type" => "PropertyValue",
          "name" => "Type",
          "value" => post.type
        }
      ]
    })
  end

  @doc """
  Generates Breadcrumb JSON-LD structured data
  """
  def breadcrumb_schema(items) do
    list_items =
      items
      |> Enum.with_index(1)
      |> Enum.map(fn {{name, url}, position} ->
        %{
          "@type" => "ListItem",
          "position" => position,
          "name" => name,
          "item" => url
        }
      end)

    Jason.encode!(%{
      "@context" => "https://schema.org",
      "@type" => "BreadcrumbList",
      "itemListElement" => list_items
    })
  end

  @doc """
  Generates meta tags for a given page
  """
  def page_meta(opts \\ %{}) do
    %{
      page_title: opts[:title] || "Find Your Lost Items",
      page_description:
        opts[:description] ||
          "Reunite lost items with their owners using AI-powered matching",
      og_title: opts[:og_title] || opts[:title] || "Findly Now - AI-Powered Lost & Found",
      og_description:
        opts[:og_description] || opts[:description] ||
          "Reunite lost items with their owners",
      og_image: opts[:og_image] || "https://findly-now.com/images/og-image.jpg",
      og_url: opts[:og_url] || "https://findly-now.com",
      og_type: opts[:og_type] || "website",
      twitter_title: opts[:twitter_title] || opts[:title] || "Findly Now",
      twitter_description: opts[:twitter_description] || opts[:description],
      twitter_image: opts[:twitter_image] || opts[:og_image],
      twitter_url: opts[:twitter_url] || opts[:og_url],
      canonical_url: opts[:canonical_url] || opts[:og_url] || "https://findly-now.com",
      robots: opts[:robots],
      json_ld: opts[:json_ld]
    }
  end
end
