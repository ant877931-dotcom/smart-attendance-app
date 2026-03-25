-- ============================================================
-- DATABASE IMPROVEMENTS FOR SMART ATTENDANCE
-- Run these scripts in your Supabase SQL Editor
-- ============================================================

-- ============================================================
-- 1. AUDIT LOGS TABLE (Security Enhancement)
-- ============================================================
CREATE TABLE IF NOT EXISTS audit_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    action VARCHAR(50) NOT NULL,
    table_name VARCHAR(100),
    record_id VARCHAR(100),
    previous_data TEXT,
    new_data TEXT,
    ip_address VARCHAR(50),
    user_agent TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE audit_logs ENABLE ROW LEVEL SECURITY;

-- Policy: Everyone can read, only service_role can insert
CREATE POLICY "Service role can insert audit_logs" 
ON audit_logs FOR INSERT 
TO authenticated 
WITH CHECK (auth.role() = 'service_role');

CREATE POLICY "Service role can select audit_logs" 
ON audit_logs FOR SELECT 
TO authenticated 
USING (auth.role() = 'service_role');

-- Index for faster queries
CREATE INDEX IF NOT EXISTS idx_audit_logs_user_id ON audit_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_audit_logs_action ON audit_logs(action);
CREATE INDEX IF NOT EXISTS idx_audit_logs_created_at ON audit_logs(created_at DESC);


-- ============================================================
-- 2. DATABASE INDEXES (Performance Enhancement)
-- ============================================================

-- User Profiles indexes
CREATE INDEX IF NOT EXISTS idx_user_profiles_role ON user_profiles(role);
CREATE INDEX IF NOT EXISTS idx_user_profiles_group_id ON user_profiles(group_id);
CREATE INDEX IF NOT EXISTS idx_user_profiles_team_id ON user_profiles(team_id);
CREATE INDEX IF NOT EXISTS idx_user_profiles_sub_team_id ON user_profiles(sub_team_id);

-- Attendance indexes
CREATE INDEX IF NOT EXISTS idx_attendance_user_id ON attendance(user_id);
CREATE INDEX IF NOT EXISTS idx_attendance_activity_id ON attendance(activity_id);
CREATE INDEX IF NOT EXISTS idx_attendance_check_in_time ON attendance(check_in_time DESC);
CREATE INDEX IF NOT EXISTS idx_attendance_status ON attendance(status);

-- Activities indexes
CREATE INDEX IF NOT EXISTS idx_activities_group_id ON activities(group_id);
CREATE INDEX IF NOT EXISTS idx_activities_team_id ON activities(team_id);
CREATE INDEX IF NOT EXISTS idx_activities_sub_team_id ON activities(sub_team_id);
CREATE INDEX IF NOT EXISTS idx_activities_created_at ON activities(created_at DESC);

-- Leave requests indexes
CREATE INDEX IF NOT EXISTS idx_leave_requests_user_id ON leave_requests(user_id);
CREATE INDEX IF NOT EXISTS idx_leave_requests_status ON leave_requests(status);
CREATE INDEX IF NOT EXISTS idx_leave_requests_activity_id ON leave_requests(activity_id);

-- Notifications indexes
CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_is_read ON notifications(is_read);
CREATE INDEX IF NOT EXISTS idx_notifications_created_at ON notifications(created_at DESC);


-- ============================================================
-- 3. ROW LEVEL SECURITY POLICIES (Security Enhancement)
-- ============================================================

-- Enable RLS on all tables
ALTER TABLE user_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE attendance ENABLE ROW LEVEL SECURITY;
ALTER TABLE activities ENABLE ROW LEVEL SECURITY;
ALTER TABLE leave_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE groups ENABLE ROW LEVEL SECURITY;

-- User Profiles Policies
CREATE POLICY "Users can view own profile" ON user_profiles
FOR SELECT TO authenticated
USING (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON user_profiles
FOR UPDATE TO authenticated
USING (auth.uid() = id);

CREATE POLICY "Admins can view all profiles" ON user_profiles
FOR SELECT TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM user_profiles up
        WHERE up.id = auth.uid()
        AND up.role IN ('super_admin', 'group_admin', 'division_head', 'team_lead', 'sub_team_lead')
    )
);

-- Attendance Policies
CREATE POLICY "Users can view own attendance" ON attendance
FOR SELECT TO authenticated
USING (user_id = auth.uid());

CREATE POLICY "Admins can view group attendance" ON attendance
FOR SELECT TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM user_profiles up
        WHERE up.id = auth.uid()
        AND up.role IN ('super_admin', 'group_admin', 'division_head', 'team_lead', 'sub_team_lead')
    )
);


-- ============================================================
-- 4. BETTER OFFLINE SYNC STRUCTURE
-- ============================================================

CREATE TABLE IF NOT EXISTS pending_sync (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    table_name VARCHAR(50) NOT NULL,
    action VARCHAR(20) NOT NULL, -- 'INSERT', 'UPDATE', 'DELETE'
    record_data JSONB NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    synced_at TIMESTAMPTZ,
    sync_status VARCHAR(20) DEFAULT 'pending' -- 'pending', 'synced', 'failed'
);

CREATE INDEX IF NOT EXISTS idx_pending_sync_user_id ON pending_sync(user_id);
CREATE INDEX IF NOT EXISTS idx_pending_sync_status ON pending_sync(sync_status);


-- ============================================================
-- 5. IMPROVED ATTENDANCE SUMMARY VIEW
-- ============================================================

DROP VIEW IF EXISTS attendance_summary_view;

CREATE VIEW attendance_summary_view AS
SELECT 
    a.id as attendance_id,
    a.user_id,
    up.full_name,
    up.group_id,
    g.group_name,
    a.activity_id,
    act.title as activity_name,
    a.check_in_time,
    a.status::TEXT as status,
    a.location_lat,
    a.location_long,
    CASE 
        WHEN a.status::TEXT = 'present' THEN 'Hadir Tepat Waktu'
        WHEN a.status::TEXT = 'late' THEN 'Terlambat'
        ELSE a.status::TEXT
    END as status_display
FROM attendance a
LEFT JOIN user_profiles up ON a.user_id = up.id
LEFT JOIN groups g ON up.group_id = g.id
LEFT JOIN activities act ON a.activity_id = act.id;


-- ============================================================
-- 6. OVERTIME TRACKING TABLE
-- ============================================================

CREATE TABLE IF NOT EXISTS overtime_records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    activity_id INTEGER REFERENCES activities(id) ON DELETE SET NULL,
    date DATE NOT NULL,
    start_time TIMESTAMPTZ NOT NULL,
    end_time TIMESTAMPTZ NOT NULL,
    duration_minutes INTEGER NOT NULL,
    reason TEXT,
    status VARCHAR(20) DEFAULT 'pending', -- 'pending', 'approved', 'rejected'
    approved_by UUID REFERENCES auth.users(id),
    approved_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_overtime_user_id ON overtime_records(user_id);
CREATE INDEX IF NOT EXISTS idx_overtime_date ON overtime_records(date);
CREATE INDEX IF NOT EXISTS idx_overtime_status ON overtime_records(status);


-- ============================================================
-- 7. BREAK TIME TRACKING TABLE
-- ============================================================

CREATE TABLE IF NOT EXISTS break_records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    attendance_id UUID REFERENCES attendance(id) ON DELETE CASCADE NOT NULL,
    break_start TIMESTAMPTZ NOT NULL,
    break_end TIMESTAMPTZ,
    duration_minutes INTEGER,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_break_attendance_id ON break_records(attendance_id);
CREATE INDEX IF NOT EXISTS idx_break_user_id ON break_records(user_id);


-- ============================================================
-- 8. RATE LIMITING TRACKING
-- ============================================================

CREATE TABLE IF NOT EXISTS rate_limits (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    ip_address VARCHAR(50) NOT NULL,
    endpoint VARCHAR(100) NOT NULL,
    attempt_count INTEGER DEFAULT 1,
    first_attempt TIMESTAMPTZ DEFAULT NOW(),
    last_attempt TIMESTAMPTZ DEFAULT NOW(),
    is_blocked BOOLEAN DEFAULT FALSE,
    blocked_until TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_rate_limits_ip_endpoint ON rate_limits(ip_address, endpoint);
CREATE INDEX IF NOT EXISTS idx_rate_limits_user_id ON rate_limits(user_id);


-- ============================================================
-- 9. IMPROVED NOTIFICATIONS TABLE
-- ============================================================

ALTER TABLE notifications 
ADD COLUMN IF NOT EXISTS type VARCHAR(50) DEFAULT 'general',
ADD COLUMN IF NOT EXISTS priority VARCHAR(20) DEFAULT 'normal',
ADD COLUMN IF NOT EXISTS action_url VARCHAR(255),
ADD COLUMN IF NOT EXISTS image_url VARCHAR(255);

CREATE INDEX IF NOT EXISTS idx_notifications_type ON notifications(type);
CREATE INDEX IF NOT EXISTS idx_notifications_priority ON notifications(priority);


-- ============================================================
-- 10. FUNCTION: Get User's Direct Subordinates
-- ============================================================

CREATE OR REPLACE FUNCTION get_user_subordinates(target_user_id UUID)
RETURNS TABLE(id UUID, full_name TEXT, role TEXT, group_id UUID) 
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    RETURN QUERY
    SELECT 
        up.id,
        up.full_name::TEXT,
        up.role::TEXT,
        up.group_id
    FROM user_profiles up
    WHERE up.parent_id = target_user_id;
END;
$$;


-- ============================================================
-- 11. FUNCTION: Get Group Statistics
-- ============================================================

CREATE OR REPLACE FUNCTION get_group_statistics(target_group_id UUID)
RETURNS TABLE(
    total_members INTEGER,
    present_today INTEGER,
    late_today INTEGER,
    absent_today INTEGER,
    on_leave_today INTEGER
) 
LANGUAGE plpgsql
AS $$
DECLARE
    today_date DATE := CURRENT_DATE;
BEGIN
    RETURN QUERY
    WITH member_count AS (
        SELECT COUNT(*)::INTEGER as cnt 
        FROM user_profiles 
        WHERE group_id = target_group_id 
        AND role = 'employee'
    ),
    attendance_today AS (
        SELECT 
            COUNT(*) FILTER (WHERE status = 'present')::INTEGER as present_cnt,
            COUNT(*) FILTER (WHERE status = 'late')::INTEGER as late_cnt
        FROM attendance a
        JOIN user_profiles up ON a.user_id = up.id
        WHERE up.group_id = target_group_id
        AND DATE(a.check_in_time AT TIME ZONE 'Asia/Jakarta') = today_date
    ),
    leave_today AS (
        SELECT COUNT(*)::INTEGER as cnt
        FROM leave_requests lr
        JOIN user_profiles up ON lr.user_id = up.id
        WHERE up.group_id = target_group_id
        AND lr.status = 'approved'
        AND lr.created_at::DATE = today_date
    )
    SELECT 
        COALESCE(mc.cnt, 0),
        COALESCE(at.present_cnt, 0),
        COALESCE(at.late_cnt, 0),
        COALESCE(mc.cnt, 0) - COALESCE(at.present_cnt, 0) - COALESCE(at.late_cnt, 0),
        COALESCE(lt.cnt, 0)
    FROM member_count mc, attendance_today at, leave_today lt;
END;
$$;
