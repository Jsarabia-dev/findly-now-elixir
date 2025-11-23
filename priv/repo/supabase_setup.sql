-- =============================================================================
-- Supabase Setup Script for Findly Now
-- =============================================================================
-- This script configures Supabase services for the Findly Now application.
-- Run this script in the Supabase SQL Editor after creating a new project.
--
-- Prerequisites:
-- 1. Create a Supabase project at https://supabase.com
-- 2. Wait for project provisioning to complete
-- 3. Run this script in SQL Editor (Settings > SQL Editor)
-- =============================================================================

-- =============================================================================
-- 1. Enable Required Extensions
-- =============================================================================

-- Enable PostGIS for geospatial queries (location-based search)
CREATE EXTENSION IF NOT EXISTS postgis;

-- Enable UUID generation for primary keys
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Enable pgcrypto for additional cryptographic functions
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- =============================================================================
-- 2. Create Storage Bucket for Media Assets
-- =============================================================================

-- Note: Storage buckets must be created via Supabase Dashboard UI
-- Navigate to Storage > New Bucket and create:
-- - Name: findly-media
-- - Public: Yes (we use presigned URLs for uploads, public for reads)
-- - File size limit: 100MB
-- - Allowed MIME types: image/*, video/mp4, video/quicktime, application/pdf

-- =============================================================================
-- 3. Storage Policies (RLS) for Media Bucket
-- =============================================================================

-- Allow authenticated users to upload to their own user-prefixed paths
CREATE POLICY "Authenticated users can upload to their folder"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (
    bucket_id = 'findly-media'
    AND (storage.foldername(name))[1] = auth.uid()::text
);

-- Allow public read access to all media (simplified for MVP)
CREATE POLICY "Public read access to all media"
ON storage.objects
FOR SELECT
TO public
USING (bucket_id = 'findly-media');

-- Allow authenticated users to update their own uploads
CREATE POLICY "Users can update their own uploads"
ON storage.objects
FOR UPDATE
TO authenticated
USING (
    bucket_id = 'findly-media'
    AND (storage.foldername(name))[1] = auth.uid()::text
)
WITH CHECK (
    bucket_id = 'findly-media'
    AND (storage.foldername(name))[1] = auth.uid()::text
);

-- Allow authenticated users to delete their own uploads
CREATE POLICY "Users can delete their own uploads"
ON storage.objects
FOR DELETE
TO authenticated
USING (
    bucket_id = 'findly-media'
    AND (storage.foldername(name))[1] = auth.uid()::text
);

-- =============================================================================
-- 4. Create Helper Functions
-- =============================================================================

-- Function to generate presigned upload URL (called from backend)
CREATE OR REPLACE FUNCTION generate_presigned_upload_url(
    file_path text,
    expires_in integer DEFAULT 3600
)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    signed_url text;
BEGIN
    -- Ensure user is authenticated
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Not authenticated';
    END IF;

    -- Generate presigned URL for upload
    -- Note: Actual implementation depends on Supabase Storage API
    -- This is a placeholder - use Supabase client library in application
    signed_url := 'https://your-project.supabase.co/storage/v1/upload/signed/' || file_path;

    RETURN signed_url;
END;
$$;

-- =============================================================================
-- 5. Create Indexes for Performance
-- =============================================================================

-- Note: These indexes should be created on your application tables
-- Example indexes for posts table (create after running Phoenix migrations):

-- Spatial index for location-based queries (after posts table exists)
-- CREATE INDEX posts_location_idx ON posts USING GIST (location);

-- Index for searching by organization
-- CREATE INDEX posts_org_id_idx ON posts (org_id) WHERE org_id IS NOT NULL;

-- Index for searching by type and status
-- CREATE INDEX posts_type_status_idx ON posts (type, status);

-- Index for chronological ordering
-- CREATE INDEX posts_inserted_at_idx ON posts (inserted_at DESC);

-- =============================================================================
-- 6. Auth Configuration Notes
-- =============================================================================

/*
Configure in Supabase Dashboard > Authentication:

1. Providers:
   - Enable Email provider
   - Disable "Confirm email" (we use magic links which verify implicitly)
   - Set "Minimum password length" to 8

2. Email Templates:
   - Customize Magic Link template:
     Subject: "Sign in to Findly Now"
     Body: See DEPLOY.md for template HTML

3. URL Configuration:
   - Site URL: https://your-app.gigalixirapp.com (production)
   - Redirect URLs:
     - http://localhost:4000/* (development)
     - https://your-app.gigalixirapp.com/* (production)

4. JWT Settings:
   - JWT expiry: 3600 seconds (1 hour)
   - Refresh token: Enable auto-refresh

5. Rate Limits:
   - Email rate limit: 5 per hour
   - Signup rate limit: 20 per hour
*/

-- =============================================================================
-- 7. Row Level Security (RLS) Configuration
-- =============================================================================

-- Enable RLS on all tables (do this after Phoenix migrations create tables)
-- Example for posts table:

/*
ALTER TABLE posts ENABLE ROW LEVEL SECURITY;

-- Users can read all active posts
CREATE POLICY "Public read active posts"
ON posts
FOR SELECT
TO public
USING (status = 'active');

-- Users can only update their own posts
CREATE POLICY "Users update own posts"
ON posts
FOR UPDATE
TO authenticated
USING (user_id = auth.uid())
WITH CHECK (user_id = auth.uid());

-- Users can only delete their own posts
CREATE POLICY "Users delete own posts"
ON posts
FOR DELETE
TO authenticated
USING (user_id = auth.uid());
*/

-- =============================================================================
-- 8. Monitoring and Maintenance
-- =============================================================================

-- Query to monitor storage usage
CREATE OR REPLACE VIEW storage_usage AS
SELECT
    bucket_id,
    COUNT(*) as file_count,
    SUM(metadata->>'size')::bigint as total_bytes,
    ROUND(SUM(metadata->>'size')::numeric / (1024*1024*1024), 2) as total_gb
FROM storage.objects
GROUP BY bucket_id;

-- Query to find large files
CREATE OR REPLACE VIEW large_files AS
SELECT
    name,
    bucket_id,
    (metadata->>'size')::bigint as size_bytes,
    ROUND((metadata->>'size')::numeric / (1024*1024), 2) as size_mb,
    created_at,
    updated_at
FROM storage.objects
WHERE (metadata->>'size')::bigint > 10485760  -- Files larger than 10MB
ORDER BY (metadata->>'size')::bigint DESC;

-- =============================================================================
-- 9. Test Queries
-- =============================================================================

-- Test PostGIS is working
SELECT PostGIS_Version();

-- Test UUID generation
SELECT uuid_generate_v4();

-- Test storage bucket exists (run in Dashboard SQL Editor)
SELECT * FROM storage.buckets WHERE id = 'findly-media';

-- =============================================================================
-- End of Setup Script
-- =============================================================================

-- Next Steps:
-- 1. Create storage bucket "findly-media" in Dashboard if not exists
-- 2. Configure Auth settings as described above
-- 3. Run Phoenix migrations to create application tables
-- 4. Create RLS policies for application tables
-- 5. Test presigned upload URLs from application