
-- ============================================================================
-- 04_sosync_storage.sql
-- Supabase Storage Bucket & Policies for SOSync Hospital Illustrative Images
-- Run FOURTH, after 03_sosync_seed_data.sql.
-- ============================================================================

-- 1. Create hospital-images bucket
-- Public bucket because hospital illustrations are public-facing images.
-- Maximum file size: 5 MB. Allowed formats: PNG, JPEG, WebP.

INSERT INTO storage.buckets (
    id,
    name,
    public,
    file_size_limit,
    allowed_mime_types
)
VALUES (
    'hospital-images',
    'hospital-images',
    TRUE,
    5242880,
    ARRAY['image/png', 'image/jpeg', 'image/webp']
)
ON CONFLICT (id) DO UPDATE
SET
    public = EXCLUDED.public,
    file_size_limit = EXCLUDED.file_size_limit,
    allowed_mime_types = EXCLUDED.allowed_mime_types;


-- 2. Storage policies

DROP POLICY IF EXISTS "hospital_images_public_read" ON storage.objects;
DROP POLICY IF EXISTS "hospital_images_authenticated_read" ON storage.objects;

-- Authenticated users can list hospital image objects.
-- Public URLs can also retrieve images because the bucket is public.
CREATE POLICY "hospital_images_authenticated_read"
ON storage.objects
FOR SELECT
TO authenticated
USING (
    bucket_id = 'hospital-images'
);


-- Only SOSync admins can upload images.
DROP POLICY IF EXISTS "hospital_images_admin_or_hospital_insert" ON storage.objects;
DROP POLICY IF EXISTS "hospital_images_admin_insert" ON storage.objects;

CREATE POLICY "hospital_images_admin_insert"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (
    bucket_id = 'hospital-images'
    AND public.is_sosync_admin()
);


-- Only SOSync admins can update images.
DROP POLICY IF EXISTS "hospital_images_admin_or_hospital_update" ON storage.objects;
DROP POLICY IF EXISTS "hospital_images_admin_update" ON storage.objects;

CREATE POLICY "hospital_images_admin_update"
ON storage.objects
FOR UPDATE
TO authenticated
USING (
    bucket_id = 'hospital-images'
    AND public.is_sosync_admin()
)
WITH CHECK (
    bucket_id = 'hospital-images'
    AND public.is_sosync_admin()
);


-- Only SOSync admins can delete images.
DROP POLICY IF EXISTS "hospital_images_admin_delete" ON storage.objects;

CREATE POLICY "hospital_images_admin_delete"
ON storage.objects
FOR DELETE
TO authenticated
USING (
    bucket_id = 'hospital-images'
    AND public.is_sosync_admin()
);


-- ============================================================================
-- 3. Update hospital image URLs AFTER uploading the four PNG files.
--
-- Upload these files into the ROOT of the hospital-images bucket:
--
-- pgimer-illustration.png
-- gmch-illustration.png
-- fortis-illustration.png
-- max-illustration.png
--
-- Replace <YOUR_PROJECT_REF> with your actual Supabase project reference.
-- Then uncomment and execute the UPDATE statements.
-- ============================================================================

/*

UPDATE public.medical_facilities
SET image_url =
'https://<YOUR_PROJECT_REF>.supabase.co/storage/v1/object/public/hospital-images/pgimer-illustration.png'
WHERE code = 'HOSP-01';


UPDATE public.medical_facilities
SET image_url =
'https://<YOUR_PROJECT_REF>.supabase.co/storage/v1/object/public/hospital-images/gmch-illustration.png'
WHERE code = 'HOSP-02';


UPDATE public.medical_facilities
SET image_url =
'https://<YOUR_PROJECT_REF>.supabase.co/storage/v1/object/public/hospital-images/fortis-illustration.png'
WHERE code = 'HOSP-03';


UPDATE public.medical_facilities
SET image_url =
'https://<YOUR_PROJECT_REF>.supabase.co/storage/v1/object/public/hospital-images/max-illustration.png'
WHERE code = 'HOSP-04';

*/
