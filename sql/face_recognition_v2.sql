-- ============================================================
-- FACE RECOGNITION SETUP - Simple Version
-- ============================================================

-- 1. TAMBAHKAN KOLOM FACE_TEMPLATE DI USER_PROFILES
-- ============================================================
ALTER TABLE user_profiles 
ADD COLUMN IF NOT EXISTS face_template_url TEXT,
ADD COLUMN IF NOT EXISTS face_features TEXT;

-- Comment untuk dokumentasi
COMMENT ON COLUMN user_profiles.face_template_url IS 'URL foto wajah';
COMMENT ON COLUMN user_profiles.face_features IS 'Fitur wajah';

-- 2. BUAT BUCKET DI SUPABASE DASHBOARD
-- ============================================================
-- Buka Supabase Dashboard -> Storage -> New bucket
-- Name: face_templates
-- Public: Checked
-- File size limit: 5MB
-- Allowed types: image/jpeg, image/png

-- 3. FUNGSI CEK FACE TEMPLATE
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

-- 4. INDEX
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_user_profiles_face_template 
ON user_profiles(id) 
WHERE face_template_url IS NOT NULL;
