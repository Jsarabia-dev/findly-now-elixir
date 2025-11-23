# Script for populating the database. You can run it as:
#
#     mix run priv/repo/seeds.exs
#

alias FindlyNow.Repo
alias FindlyNow.Accounts.User
alias FindlyNow.Organizations.Organization
alias FindlyNow.Posts.Post
alias FindlyNow.Media.MediaAsset

# Create users
{:ok, user1} =
  Repo.insert(%User{
    email: "john@example.com",
    display_name: "John Doe",
    role: "user"
  })

{:ok, user2} =
  Repo.insert(%User{
    email: "jane@example.com",
    display_name: "Jane Smith",
    role: "user"
  })

# Create organization
{:ok, org} =
  Repo.insert(%Organization{
    name: "Central Library",
    slug: "central-library",
    plan: "free"
  })

# Create org admin
{:ok, admin} =
  Repo.insert(%User{
    email: "admin@library.com",
    display_name: "Library Admin",
    role: "org_admin",
    org_id: org.id
  })

# Create sample LOST post
{:ok, lost_post} =
  Repo.insert(%Post{
    type: "LOST",
    status: "active",
    caption: "Black backpack with laptop",
    tags: ["backpack", "black", "laptop", "north-face"],
    location: %Geo.Point{coordinates: {-122.4194, 37.7749}, srid: 4326},
    user_id: user1.id
  })

# Create sample FOUND post
{:ok, found_post} =
  Repo.insert(%Post{
    type: "FOUND",
    status: "active",
    caption: "Blue water bottle found at park",
    tags: ["water-bottle", "blue", "hydroflask"],
    location: %Geo.Point{coordinates: {-122.4200, 37.7750}, srid: 4326},
    user_id: user2.id,
    org_id: org.id
  })

IO.puts("Seeds created successfully!")
IO.puts("- #{Repo.aggregate(User, :count)} users")
IO.puts("- #{Repo.aggregate(Organization, :count)} organizations")
IO.puts("- #{Repo.aggregate(Post, :count)} posts")
