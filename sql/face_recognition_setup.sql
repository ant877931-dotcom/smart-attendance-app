-- ============================================================
-- FACE RECOGNITION SETUP - Supabase
-- ============================================================

-- 1. TAMBAHKAN KOLOM FACE_TEMPLATE DI USER_PROFILES
-- ============================================================
ALTER TABLE user_profiles 
ADD COLUMN IF NOT EXISTS face_template_url TEXT,
ADD COLUMN IF NOT EXISTS face_features TEXT;

-- Comment untuk dokumentasi
COMMENT ON COLUMN user_profiles.face_template_url IS 'URL foto wajah yang terdaftar';
COMMENT ON COLUMN user_profiles.face_features IS 'Fitur wajah (embedding) untuk matching';

-- 2. BUAT BUCKET UNTUK FACE TEMPLATES (JALANKAN DI SUPABASE DASHBOARD)
-- ============================================================
-- Buka Supabase Dashboard -> Storage -> New bucket
-- Name: face_templates
-- Public: ✓ (checked)
-- File size limit: 5MB
-- Allowed MIME types: image/jpeg, image/png

-- 3. RLS POLICY UNTUK FACE TEMPLATES (USE OR REPLACE)
-- ============================================================

-- Drop existing policies if any
DROP POLICY IF EXISTS "Users can upload their own face template" ON storage.objects;
DROP POLICY IF EXISTS "Users can view their own face template" ON storage.objects;
DROP POLICY IF EXISTS "Users can update their own face template" ON storage.objects;
DROP POLICY IF EXISTS "Admins can view all face templates" ON storage.objects;

-- Policy: Semua user yang login bisa upload foto wajah sendiri
CREATE POLICY "Users can upload their own face template"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (
  bucket_id = 'face_templates' 
  AND auth.uid()::text = (storage.foldername(name))[1]
);

-- Policy: Semua user bisa lihat foto wajah sendiri
CREATE POLICY "Users can view their own face template"
ON storage.objects
FOR SELECT
TO authenticated
USING (
  bucket_id = 'face_templates' 
  AND auth.uid()::text = (storage.foldername(name))[1]
);

-- Policy: Semua user bisa update foto wajah sendiri
CREATE POLICY "Users can update their own face template"
ON storage.objects
FOR UPDATE
TO authenticated
USING (
  bucket_id = 'face_templates' 
  AND auth.uid()::text = (storage.foldername(name))[1]
);

-- Policy: Admin bisa lihat semua foto wajah
CREATE POLICY "Admins can view all face templates"
ON storage.objects
FOR SELECT
TO authenticated
USING (
  bucket_id = 'face_templates' 
  AND EXISTS (
    SELECT 1 FROM user_profiles 
    WHERE user_profiles.id = auth.uid()::uuid 
    AND user_profiles.role IN ('super_admin', 'group_head')
  )
);

-- 4. FUNGSI UNTUK CEK FACE TEMPLATE (OPTIONAL)
-- ============================================================
CREATE OR REPLACE FUNCTION has_face_template(user_id UUID)
RETURNS BOOLEAN AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1 FROM user_profiles 
    WHERE id = user_id 
    AND face_template_url IS NOT NULL
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 5. INDEX UNTUK OPTIMASI QUERY
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_user_profiles_face_template 
ON user_profiles(id) 
WHERE face_template_url IS NOT NULL;
