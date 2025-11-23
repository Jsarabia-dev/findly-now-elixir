# Check database schema
{:ok, _} = Application.ensure_all_started(:findly_now)

result = FindlyNow.Repo.query!("SELECT column_name FROM information_schema.columns WHERE table_name = 'posts' ORDER BY ordinal_position")

IO.puts("Posts table columns:")
Enum.each(result.rows, fn [col] -> IO.puts("  - #{col}") end)

result2 = FindlyNow.Repo.query!("SELECT column_name FROM information_schema.columns WHERE table_name = 'organizations' ORDER BY ordinal_position")

IO.puts("\nOrganizations table columns:")
Enum.each(result2.rows, fn [col] -> IO.puts("  - #{col}") end)

result3 = FindlyNow.Repo.query!("SELECT version FROM schema_migrations ORDER BY version")

IO.puts("\nMigrations run:")
Enum.each(result3.rows, fn [version] -> IO.puts("  - #{version}") end)
