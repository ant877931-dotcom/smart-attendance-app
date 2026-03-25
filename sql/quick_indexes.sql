-- ============================================================
-- QUICK INDEXES - Only Most Important Ones
-- Smart Attendance System
-- ============================================================

-- ATTENDANCE TABLE (Most Critical)
CREATE INDEX IF NOT EXISTS idx_attendance_user_id ON attendance(user_id);
CREATE INDEX IF NOT EXISTS idx_attendance_check_in_time ON attendance(check_in_time DESC);
CREATE INDEX IF NOT EXISTS idx_attendance_activity_id ON attendance(activity_id);
CREATE INDEX IF NOT EXISTS idx_attendance_status ON attendance(status);

-- USER_PROFILES TABLE
CREATE INDEX IF NOT EXISTS idx_user_profiles_role ON user_profiles(role);
CREATE INDEX IF NOT EXISTS idx_user_profiles_group_id ON user_profiles(group_id);
CREATE INDEX IF NOT EXISTS idx_user_profiles_team_id ON user_profiles(team_id);

-- ACTIVITIES TABLE  
CREATE INDEX IF NOT EXISTS idx_activities_group_id ON activities(group_id);
CREATE INDEX IF NOT EXISTS idx_activities_created_at ON activities(created_at DESC);

-- LEAVE_REQUESTS TABLE
CREATE INDEX IF NOT EXISTS idx_leave_requests_user_id ON leave_requests(user_id);
CREATE INDEX IF NOT EXISTS idx_leave_requests_status ON leave_requests(status);

-- GROUPS TABLE
CREATE INDEX IF NOT EXISTS idx_groups_organization_id ON groups(organization_id);

-- ANALYZE
ANALYZE attendance;
ANALYZE user_profiles;
ANALYZE activities;
ANALYZE leave_requests;
