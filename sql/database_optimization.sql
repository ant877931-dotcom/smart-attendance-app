-- ============================================================
-- DATABASE OPTIMIZATION SCRIPT
-- Smart Attendance System
-- ============================================================

-- ============================================================================
-- 1. INDEXES FOR ATTENDANCE TABLE
-- ============================================================================

-- Index for user attendance queries (most common query)
CREATE INDEX IF NOT EXISTS idx_attendance_user_id 
ON attendance(user_id);

-- Index for date range queries
CREATE INDEX IF NOT EXISTS idx_attendance_check_in_time 
ON attendance(check_in_time DESC);

-- Index for activity-based attendance
CREATE INDEX IF NOT EXISTS idx_attendance_activity_id 
ON attendance(activity_id);

-- Index for status queries (late, present, etc.)
CREATE INDEX IF NOT EXISTS idx_attendance_status 
ON attendance(status);

-- Composite index for user + date queries (most frequent)
CREATE INDEX IF NOT EXISTS idx_attendance_user_date 
ON attendance(user_id, check_in_time DESC);

-- ============================================================================
-- 2. INDEXES FOR USER_PROFILES TABLE
-- ============================================================================

-- Index for role-based queries
CREATE INDEX IF NOT EXISTS idx_user_profiles_role 
ON user_profiles(role);

-- Index for group-based queries
CREATE INDEX IF NOT EXISTS idx_user_profiles_group_id 
ON user_profiles(group_id);

-- Index for team queries
CREATE INDEX IF NOT EXISTS idx_user_profiles_team_id 
ON user_profiles(team_id);

-- Index for sub-team queries
CREATE INDEX IF NOT EXISTS idx_user_profiles_sub_team_id 
ON user_profiles(sub_team_id);

-- Index for parent/child relationship
CREATE INDEX IF NOT EXISTS idx_user_profiles_parent_id 
ON user_profiles(parent_id);

-- Composite index for group + role
CREATE INDEX IF NOT EXISTS idx_user_profiles_group_role 
ON user_profiles(group_id, role);

-- ============================================================================
-- 3. INDEXES FOR ACTIVITIES TABLE
-- ============================================================================

-- Index for group activities
CREATE INDEX IF NOT EXISTS idx_activities_group_id 
ON activities(group_id);

-- Index for date-based activity queries
CREATE INDEX IF NOT EXISTS idx_activities_created_at 
ON activities(created_at DESC);

-- Index for active activities (by time)
CREATE INDEX IF NOT EXISTS idx_activities_start_time 
ON activities(start_time, end_time);

-- Index for QR code lookups
CREATE INDEX IF NOT EXISTS idx_activities_qr_image_url 
ON activities(qr_image_url);

-- ============================================================================
-- 4. INDEXES FOR LEAVE_REQUESTS TABLE
-- ============================================================================

-- Index for user leave requests
CREATE INDEX IF NOT EXISTS idx_leave_requests_user_id 
ON leave_requests(user_id);

-- Index for status queries
CREATE INDEX IF NOT EXISTS idx_leave_requests_status 
ON leave_requests(status);

-- Index for group-based leave requests
CREATE INDEX IF NOT EXISTS idx_leave_requests_group_id 
ON leave_requests(group_id);

-- ============================================================================
-- 5. INDEXES FOR GROUPS TABLE
-- ============================================================================

-- Index for organization queries
CREATE INDEX IF NOT EXISTS idx_groups_organization_id 
ON groups(organization_id);

-- Index for group name searches
CREATE INDEX IF NOT EXISTS idx_groups_group_name 
ON groups(group_name);

-- ============================================================================
-- 6. VIEWS FOR COMMON QUERIES
-- ============================================================================

-- Attendance recap view (already exists, but let's optimize)
CREATE OR REPLACE VIEW attendance_recap_view AS
SELECT 
    a.id,
    a.user_id,
    a.activity_id,
    a.check_in_time,
    a.status,
    a.location_lat,
    a.location_long,
    up.full_name,
    up.group_id,
    up.team_id,
    up.sub_team_id,
    act.title as activity_name,
    act.start_time,
    g.group_name
FROM attendance a
LEFT JOIN user_profiles up ON a.user_id = up.id
LEFT JOIN activities act ON a.activity_id = act.id
LEFT JOIN groups g ON up.group_id = g.id;

-- View for employee daily status
CREATE OR REPLACE VIEW daily_attendance_view AS
SELECT 
    DATE(a.check_in_time) as attendance_date,
    up.id as user_id,
    up.full_name,
    up.group_id,
    g.group_name,
    COUNT(*) as total_checkins,
    SUM(CASE WHEN a.status = 'present' THEN 1 ELSE 0 END) as present_count,
    SUM(CASE WHEN a.status = 'late' THEN 1 ELSE 0 END) as late_count
FROM attendance a
JOIN user_profiles up ON a.user_id = up.id
LEFT JOIN groups g ON up.group_id = g.id
GROUP BY DATE(a.check_in_time), up.id, up.full_name, up.group_id, g.group_name;

-- ============================================================================
-- 7. FUNCTIONS FOR PERFORMANCE
-- ============================================================================

-- Function to get attendance summary by group
CREATE OR REPLACE FUNCTION get_group_attendance_summary(target_group_id UUID)
RETURNS TABLE(status TEXT, count BIGINT) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        a.status::TEXT,
        COUNT(*)::BIGINT
    FROM attendance a
    JOIN user_profiles up ON a.user_id = up.id
    WHERE up.group_id = target_group_id
    GROUP BY a.status;
END;
$$ LANGUAGE plpgsql;

-- Function to get weekly trend
CREATE OR REPLACE FUNCTION get_group_weekly_trend(target_group_id UUID)
RETURNS TABLE(attendance_date DATE, total_count BIGINT) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        DATE(a.check_in_time) as attendance_date,
        COUNT(*)::BIGINT as total_count
    FROM attendance a
    JOIN user_profiles up ON a.user_id = up.id
    WHERE up.group_id = target_group_id
      AND a.check_in_time >= CURRENT_DATE - INTERVAL '7 days'
    GROUP BY DATE(a.check_in_time)
    ORDER BY attendance_date;
END;
$$ LANGUAGE plpgsql;

-- ============================================================================
-- 8. RLS POLICIES (Optimized)
-- ============================================================================

-- Enable RLS on all tables
ALTER TABLE attendance ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE activities ENABLE ROW LEVEL SECURITY;
ALTER TABLE groups ENABLE ROW LEVEL SECURITY;
ALTER TABLE leave_requests ENABLE ROW LEVEL SECURITY;

-- Optimized RLS policies
CREATE POLICY "attendance_select_policy" ON attendance
FOR SELECT USING (
    auth.uid() IN (
        SELECT id FROM user_profiles 
        WHERE role = 'super_admin'
        OR group_id = (SELECT group_id FROM user_profiles WHERE id = auth.uid())
    )
);

-- ============================================================================
-- 9. MAINTENANCE FUNCTIONS
-- ============================================================================

-- Function to vacuum analyze tables (run weekly)
CREATE OR REPLACE FUNCTION maintenance_vacuum()
RETURNS VOID AS $$
BEGIN
    VACUUM ANALYZE attendance;
    VACUUM ANALYZE user_profiles;
    VACUUM ANALYZE activities;
    VACUUM ANALYZE leave_requests;
    VACUUM ANALYZE groups;
END;
$$ LANGUAGE plpgsql;

-- ============================================================================
-- 10. CLEANUP OLD DATA (Optional)
-- ============================================================================

-- Archive old attendance records (older than 2 years)
-- CREATE OR REPLACE FUNCTION archive_old_attendance()
-- RETURNS VOID AS $$
-- BEGIN
--     INSERT INTO attendance_archive
--     SELECT * FROM attendance 
--     WHERE check_in_time < NOW() - INTERVAL '2 years';
--     
--     DELETE FROM attendance 
--     WHERE check_in_time < NOW() - INTERVAL '2 years';
-- END;
-- $$ LANGUAGE plpgsql;

-- ============================================================================
-- ANALYZE TABLES
-- ============================================================================

ANALYZE attendance;
ANALYZE user_profiles;
ANALYZE activities;
ANALYZE leave_requests;
ANALYZE groups;
ANALYZE teams;
ANALYZE sub_teams;

-- ============================================================================
-- END OF OPTIMIZATION SCRIPT
-- ============================================================================
