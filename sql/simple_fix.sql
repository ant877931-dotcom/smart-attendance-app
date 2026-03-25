-- ============================================================
-- SIMPLE FIX: Disable RLS for now
-- Run this to fix login issues immediately
-- ============================================================

-- Disable RLS on critical tables
ALTER TABLE user_profiles DISABLE ROW LEVEL SECURITY;
ALTER TABLE attendance DISABLE ROW LEVEL SECURITY;
ALTER TABLE activities DISABLE ROW LEVEL SECURITY;
ALTER TABLE leave_requests DISABLE ROW LEVEL SECURITY;
ALTER TABLE notifications DISABLE ROW LEVEL SECURITY;

SELECT 'RLS Disabled! Login should work now.' as result;
