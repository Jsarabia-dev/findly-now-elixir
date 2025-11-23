# Findly Now

A Phoenix/Elixir application for reuniting lost items with their owners through smart matching and geolocation.

## Quick Start

### Prerequisites

- Elixir 1.16+ / Erlang 26+
- Node.js 20+ (for asset compilation)
- PostgreSQL 15+ (or use Supabase connection)
- Supabase account (free tier works)

### Local Development Setup

1. **Clone the repository:**
   ```bash
   git clone https://github.com/yourusername/findly-now-elixir.git
   cd findly-now-elixir
   ```

2. **Copy environment variables:**
   ```bash
   cp .env.example .env
   # Edit .env with your configuration (see below)
   ```

3. **Start the application:**
   ```bash
   # Install dependencies
   mix deps.get
   cd assets && npm install && cd ..

   # Setup database
   mix ecto.setup

   # Start Phoenix server
   mix phx.server
   ```

### Required Environment Variables

Create a `.env` file with the following:

```bash
# Supabase Configuration (required)
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your-anon-key
SUPABASE_SERVICE_KEY=your-service-key

# Email Service (optional for local dev)
SMTP_HOST=smtp.sendgrid.net
SMTP_PORT=587
SMTP_USERNAME=apikey
SMTP_PASSWORD=SG.your-api-key
SMTP_FROM_EMAIL=noreply@findlynow.com
```

For local development, SMTP configuration is optional. Emails will be logged to the Phoenix mailbox at http://localhost:4000/dev/mailbox.

### Supabase Setup

1. Create a project at [supabase.com](https://supabase.com)
2. Run the setup script in Supabase SQL Editor:
   ```sql
   -- Copy contents of priv/repo/supabase_setup.sql
   ```
3. Create storage bucket named `findly-media` (set to Public)
4. Configure Auth to use magic links (see `/docs/DEPLOY.md` for details)

### Running Tests

```bash
# Run all tests
mix test

# Run with coverage
mix test --cover

# Run specific test file
mix test test/findly_now_web/controllers/post_controller_test.exs
```

### Code Quality

```bash
# Format code
mix format

# Run linter
mix credo --strict

# Run both
mix format && mix credo --strict
```

## Project Structure

```
findly-now-elixir/
├── assets/           # Frontend assets (CSS, JS, images)
├── config/           # Application configuration
├── docs/             # Documentation
│   ├── ARCHITECTURE.md    # System design and DDD contexts
│   ├── CONTRACTS.md       # API specifications
│   ├── DEPLOY.md          # Deployment guide
│   └── LIMITS.md          # Rate limits and constraints
├── lib/
│   ├── findly_now/        # Business logic (contexts)
│   │   ├── accounts/      # User authentication
│   │   ├── organizations/ # B2B venue management
│   │   ├── posts/         # LOST/FOUND posts
│   │   ├── media/         # Media processing
│   │   ├── matching/      # AI matching logic
│   │   └── mailers/       # Email notifications
│   └── findly_now_web/    # Web layer (controllers, views, LiveView)
├── priv/
│   ├── repo/          # Database migrations and seeds
│   └── static/        # Compiled static assets
└── test/              # Test files
```

## Key Features

- **Photo-first posting**: Upload up to 10 media files (7 photos, 3 videos)
- **Geolocation search**: Find items within a radius
- **Smart matching**: AI suggests potential matches between LOST and FOUND
- **Privacy-first**: EXIF stripping, email-only communication
- **Real-time updates**: Phoenix LiveView for instant UI updates

## Documentation

- **[Architecture Guide](/docs/ARCHITECTURE.md)**: System design, DDD contexts, tech stack
- **[API Contracts](/docs/CONTRACTS.md)**: Complete API specifications
- **[Deployment Guide](/docs/DEPLOY.md)**: Production deployment on Gigalixir
- **[Limits & Constraints](/docs/LIMITS.md)**: Rate limits, media constraints, performance targets
- **[Agent Roles](/docs/AGENTS.md)**: Development team organization

## Deployment

For production deployment on Gigalixir:

```bash
# Install Gigalixir CLI
pip install gigalixir

# Login and create app
gigalixir login
gigalixir create -n findly-now-prod

# Deploy
git push gigalixir main
```

See [/docs/DEPLOY.md](/docs/DEPLOY.md) for complete deployment instructions.

## Development Workflow

1. **Check documentation first**: All features are documented before implementation
2. **Follow DDD boundaries**: Contexts have strict boundaries (see /docs/ARCHITECTURE.md)
3. **Test thoroughly**: Unit tests for business logic, integration tests for flows
4. **Maintain quality**: Format code, run Credo, ensure accessibility

## Contributing

1. Read the documentation in `/docs` directory
2. Follow the DDD architecture patterns
3. Write tests for new features
4. Update documentation if making architectural changes
5. Run quality checks before submitting PR

## License

Copyright (c) 2025 Findly Now

## Support

For issues and questions:
- Check `/docs` directory for detailed documentation
- Review existing issues on GitHub
- Contact the development team

---

Built with Phoenix, Elixir, and Supabase. Deployed on Gigalixir.