defmodule FindlyNow.MixProject do
  use Mix.Project

  def project do
    [
      app: :findly_now,
      version: "0.9.0",
      elixir: "~> 1.16",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      aliases: aliases(),
      deps: deps()
    ]
  end

  def application do
    [
      mod: {FindlyNow.Application, []},
      extra_applications: [:logger, :runtime_tools]
    ]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  defp deps do
    [
      {:phoenix, "~> 1.7.0"},
      {:phoenix_ecto, "~> 4.4"},
      {:phoenix_html, "~> 4.0"},
      {:phoenix_live_reload, "~> 1.2", only: :dev},
      {:phoenix_live_view, "~> 0.20.0"},
      {:phoenix_live_dashboard, "~> 0.8.0"},
      {:ecto_sql, "~> 3.11"},
      {:postgrex, ">= 0.0.0"},
      {:geo_postgis, "~> 3.6"},
      {:oban, "~> 2.17"},
      {:swoosh, "~> 1.14"},
      {:finch, "~> 0.16"},
      {:req, "~> 0.4"},
      {:jason, "~> 1.4"},
      {:gettext, "~> 0.20"},
      {:esbuild, "~> 0.8", runtime: Mix.env() == :dev},
      {:tailwind, "~> 0.2", runtime: Mix.env() == :dev},
      {:ex_machina, "~> 2.7", only: :test},
      {:floki, ">= 0.30.0", only: :test},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:telemetry_metrics, "~> 0.6"},
      {:telemetry_poller, "~> 1.0"},
      {:guardian, "~> 2.3"},
      {:plug_cowboy, "~> 2.5"},
      # Environment variable loading for development
      {:dotenvy, "~> 1.1"},
      # QR code generation for posters
      {:eqrcode, "~> 0.1.10"}
    ]
  end

  defp aliases do
    [
      setup: ["deps.get", "ecto.setup", "assets.setup", "assets.build"],
      "ecto.setup": ["ecto.create", "ecto.migrate", "run priv/repo/seeds.exs"],
      "ecto.reset": ["ecto.drop", "ecto.setup"],
      test: ["ecto.create --quiet", "ecto.migrate --quiet", "test"],
      "assets.setup": ["tailwind.install --if-missing", "esbuild.install --if-missing"],
      "assets.build": ["tailwind findly_now", "esbuild findly_now"],
      "assets.deploy": [
        "tailwind findly_now --minify",
        "esbuild findly_now --minify",
        "phx.digest"
      ]
    ]
  end
end
