-- ============================================================
-- ENHANCED SECURITY & PERFORMANCE SQL
-- Smart Attendance System v2.0
-- ============================================================

-- ============================================================
-- 1. ENHANCED AUDIT LOGGING TABLE
-- ============================================================

-- Drop existing audit_logs if exists and recreate with more fields
DROP TABLE IF EXISTS audit_logs CASCADE;
CREATE TABLE audit_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    action VARCHAR(100) NOT NULL,
    table_name VARCHAR(100),
    record_id VARCHAR(100),
    previous_data JSONB,
    new_data JSONB,
    ip_address INET,
    user_agent TEXT,
    location_lat DECIMAL(10, 8),
    location_long DECIMAL(11, 8),
    device_info JSONB,
    status VARCHAR(20) DEFAULT 'success',
    error_message TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE audit_logs ENABLE ROW LEVEL SECURITY;

-- RLS Policies
CREATE POLICY "Authenticated users can insert audit logs"
ON audit_logs FOR INSERT
TO authenticated
WITH CHECK (auth.role() IN ('authenticated', 'service_role'));

CREATE POLICY "Admins can read audit logs"
ON audit_logs FOR SELECT
TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM user_profiles up
        WHERE up.id = auth.uid()
        AND up.role IN ('super_admin', 'admin')
    )
);

-- Indexes for audit logs
CREATE INDEX idx_audit_logs_user_id ON audit_logs(user_id);
CREATE INDEX idx_audit_logs_action ON audit_logs(action);
CREATE INDEX idx_audit_logs_table ON audit_logs(table_name);
CREATE INDEX idx_audit_logs_created_at ON audit_logs(created_at DESC);
CREATE INDEX idx_audit_logs_status ON audit_logs(status);

-- ============================================================
-- 2. SECURE TOKEN STORAGE
-- ============================================================

CREATE TABLE IF NOT EXISTS secure_tokens (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    token_type VARCHAR(50) NOT NULL, -- 'refresh', 'access', 'magic_link'
    token_hash VARCHAR(255) NOT NULL,
    expires_at TIMESTAMPTZ NOT NULL,
    is_revoked BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    last_used_at TIMESTAMPTZ,
    device_info JSONB,
    ip_address INET
);

CREATE INDEX idx_secure_tokens_user ON secure_tokens(user_id);
CREATE INDEX idx_secure_tokens_hash ON secure_tokens(token_hash);
CREATE INDEX idx_secure_tokens_expires ON secure_tokens(expires_at);

-- ============================================================
-- 3. ENHANCED RATE LIMITING
-- ============================================================

CREATE TABLE IF NOT EXISTS rate_limits (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    identifier VARCHAR(255) NOT NULL, -- user_id or IP
    identifier_type VARCHAR(20) NOT NULL, -- 'user' or 'ip'
    endpoint VARCHAR(100) NOT NULL,
    request_count INTEGER DEFAULT 1,
    window_start TIMESTAMPTZ DEFAULT NOW(),
    window_duration INTEGER DEFAULT 60, -- seconds
    is_blocked BOOLEAN DEFAULT FALSE,
    block_until TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_rate_limits_identifier ON rate_limits(identifier, endpoint);
CREATE INDEX idx_rate_limits_blocked ON rate_limits(is_blocked);

-- ============================================================
-- 4. SESSION MANAGEMENT
-- ============================================================

CREATE TABLE IF NOT EXISTS user_sessions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    session_token VARCHAR(255) NOT NULL,
    device_info JSONB,
    ip_address INET,
    location JSONB,
    is_active BOOLEAN DEFAULT TRUE,
    last_activity_at TIMESTAMPTZ DEFAULT NOW(),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    expires_at TIMESTAMPTZ NOT NULL,
    UNIQUE(user_id, session_token)
);

CREATE INDEX idx_sessions_user ON user_sessions(user_id);
CREATE INDEX idx_sessions_token ON user_sessions(session_token);
CREATE INDEX idx_sessions_active ON user_sessions(is_active);

-- ============================================================
-- 5. ENHANCED ATTENDANCE WITH SECURITY
-- ============================================================

ALTER TABLE attendance ADD COLUMN IF NOT EXISTS device_id VARCHAR(100);
ALTER TABLE attendance ADD COLUMN IF NOT EXISTS device_info JSONB;
ALTER TABLE attendance ADD COLUMN IF NOT EXISTS is_mocked_location BOOLEAN DEFAULT FALSE;
ALTER TABLE attendance ADD COLUMN IF NOT EXISTS location_accuracy DECIMAL(8, 2);
ALTER TABLE attendance ADD COLUMN IF NOT EXISTS qr_scanned_at TIMESTAMPTZ;
ALTER TABLE attendance ADD COLUMN IF NOT EXISTS verified_with_biometric BOOLEAN DEFAULT FALSE;
ALTER TABLE attendance ADD COLUMN IF NOT EXISTS verification_method VARCHAR(50);
ALTER TABLE attendance ADD COLUMN IF NOT EXISTS offline_synced BOOLEAN DEFAULT FALSE;
ALTER TABLE attendance ADD COLUMN IF NOT EXISTS sync_timestamp TIMESTAMPTZ;

-- Indexes for attendance security
CREATE INDEX idx_attendance_device ON attendance(device_id);
CREATE INDEX idx_attendance_mocked ON attendance(is_mocked_location);
CREATE INDEX idx_attendance_verified ON attendance(verified_with_biometric);
CREATE INDEX idx_attendance_offline ON attendance(offline_synced);

-- ============================================================
-- 6. FACE RECOGNITION SECURITY
-- ============================================================

CREATE TABLE IF NOT EXISTS face_templates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    template_data BYTEA NOT NULL, -- Encrypted face template
    encryption_key_id VARCHAR(100),
    quality_score DECIMAL(5, 2),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    is_active BOOLEAN DEFAULT TRUE,
    last_verified_at TIMESTAMPTZ,
    verification_count INTEGER DEFAULT 0,
    failed_attempts INTEGER DEFAULT 0
);

CREATE INDEX idx_face_templates_user ON face_templates(user_id);
CREATE INDEX idx_face_templates_active ON face_templates(is_active);

-- Face verification log
CREATE TABLE IF NOT EXISTS face_verification_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    template_id UUID REFERENCES face_templates(id),
    verification_result VARCHAR(20) NOT NULL, -- 'success', 'failed', 'liveness_failed'
    confidence_score DECIMAL(5, 2),
    liveness_score DECIMAL(5, 2),
    attempt_method VARCHAR(50), -- 'check_in', 'login', 'verification'
    device_info JSONB,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_face_logs_user ON face_verification_logs(user_id);
CREATE INDEX idx_face_logs_result ON face_verification_logs(verification_result);
CREATE INDEX idx_face_logs_created ON face_verification_logs(created_at DESC);

-- ============================================================
-- 7. ENHANCED RLS POLICIES
-- ============================================================

-- Drop existing policies
DROP POLICY IF EXISTS "Users can view own profile" ON user_profiles;
DROP POLICY IF EXISTS "Users can update own profile" ON user_profiles;
DROP POLICY IF EXISTS "Admins can view all profiles" ON user_profiles;

-- Create enhanced policies
CREATE POLICY "Users can read own profile"
ON user_profiles FOR SELECT
TO authenticated
USING (id = auth.uid() OR 
       EXISTS (
           SELECT 1 FROM user_profiles up
           WHERE up.id = auth.uid()
           AND up.role IN ('super_admin', 'admin', 'division_head', 'group_head', 'team_lead', 'sub_team_lead')
       )
);

CREATE POLICY "Users can update own profile"
ON user_profiles FOR UPDATE
TO authenticated
USING (id = auth.uid())
WITH CHECK (
    id = auth.uid() OR 
    EXISTS (
        SELECT 1 FROM user_profiles up
        WHERE up.id = auth.uid()
        AND up.role IN ('super_admin', 'admin')
    )
);

-- Attendance policies
DROP POLICY IF EXISTS "Users can view own attendance" ON attendance;
DROP POLICY IF EXISTS "Admins can view group attendance" ON attendance;

CREATE POLICY "Attendance view policy"
ON attendance FOR SELECT
TO authenticated
USING (
    user_id = auth.uid() OR
    EXISTS (
        SELECT 1 FROM user_profiles up
        WHERE up.id = auth.uid()
        AND up.role IN ('super_admin', 'admin', 'division_head', 'group_head', 'team_lead', 'sub_team_lead')
    )
);

CREATE POLICY "Attendance insert policy"
ON attendance FOR INSERT
TO authenticated
WITH CHECK (
    user_id = auth.uid()
);

-- ============================================================
-- 8. PERFORMANCE OPTIMIZATION
-- ============================================================

-- Composite indexes for common queries
CREATE INDEX IF NOT EXISTS idx_attendance_user_date ON attendance(user_id, DATE(check_in_time));
CREATE INDEX IF NOT EXISTS idx_attendance_activity_status ON attendance(activity_id, status);
CREATE INDEX IF NOT EXISTS idx_user_profiles_role_group ON user_profiles(role, group_id);
CREATE INDEX IF NOT EXISTS idx_activities_date ON activities(DATE(start_time));

-- Partial indexes for active data
CREATE INDEX IF NOT EXISTS idx_attendance_today ON attendance(DATE(check_in_time)) 
WHERE DATE(check_in_time) >= CURRENT_DATE - INTERVAL '30 days';

CREATE INDEX IF NOT EXISTS idx_notifications_unread ON notifications(user_id, is_read) 
WHERE is_read = FALSE;

-- ============================================================
-- 9. TRIGGER FUNCTION FOR AUDIT LOGGING
-- ============================================================

CREATE OR REPLACE FUNCTION audit_trigger_func()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO audit_logs (
        user_id,
        action,
        table_name,
        record_id,
        previous_data,
        new_data,
        created_at
    ) VALUES (
        auth.uid(),
        TG_OP,
        TG_TABLE_NAME,
        COALESCE(NEW.id::text, OLD.id::text),
        CASE WHEN TG_OP = 'UPDATE' THEN to_jsonb(OLD) ELSE NULL END,
        CASE WHEN TG_OP IN ('INSERT', 'UPDATE') THEN to_jsonb(NEW) ELSE NULL END,
        NOW()
    );
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Apply audit trigger to sensitive tables
CREATE TRIGGER audit_user_profiles
AFTER INSERT OR UPDATE OR DELETE ON user_profiles
FOR EACH ROW EXECUTE FUNCTION audit_trigger_func();

CREATE TRIGGER audit_attendance
AFTER INSERT OR UPDATE OR DELETE ON attendance
FOR EACH ROW EXECUTE FUNCTION audit_trigger_func();

-- ============================================================
-- 10. HELPER FUNCTIONS
-- ============================================================

-- Get user's role-based data scope
CREATE OR REPLACE FUNCTION get_user_data_scope(target_user_id UUID)
RETURNS TABLE(
    role TEXT,
    group_id UUID,
    team_id UUID,
    sub_team_id UUID,
    can_view_all BOOLEAN
) LANGUAGE plpgsql AS $$
BEGIN
    RETURN QUERY
    SELECT 
        up.role::TEXT,
        up.group_id,
        up.team_id,
        up.sub_team_id,
        (up.role IN ('super_admin', 'admin'))::BOOLEAN
    FROM user_profiles up
    WHERE up.id = target_user_id;
END;
$$;

-- Calculate distance between two points
CREATE OR REPLACE FUNCTION calculate_distance(
    lat1 DECIMAL, lon1 DECIMAL,
    lat2 DECIMAL, lon2 DECIMAL
)
RETURNS DECIMAL AS $$
DECLARE
    earth_radius DECIMAL := 6371000; -- meters
    d_lat DECIMAL;
    d_lon DECIMAL;
    a DECIMAL;
    c DECIMAL;
BEGIN
    d_lat := RADIANS(lat2 - lat1);
    d_lon := RADIANS(lon2 - lon1);
    
    a := SIN(d_lat/2) * SIN(d_lat/2) +
         COS(RADIANS(lat1)) * COS(RADIANS(lat2)) *
         SIN(d_lon/2) * SIN(d_lon/2);
    
    c := 2 * ATAN2(SQRT(a), SQRT(1-a));
    
    RETURN earth_radius * c;
END;
$$ LANGUAGE plpgsql;

-- ============================================================
-- 11. SECURITY CHECKS
-- ============================================================

-- Check if location is within radius
CREATE OR REPLACE FUNCTION is_within_radius(
    user_lat DECIMAL, user_lon DECIMAL,
    target_lat DECIMAL, target_lon DECIMAL,
    radius_meters INTEGER
)
RETURNS BOOLEAN AS $$
DECLARE
    distance DECIMAL;
BEGIN
    distance := calculate_distance(user_lat, user_lon, target_lat, target_lon);
    RETURN distance <= radius_meters;
END;
$$ LANGUAGE plpgsql;

-- Validate attendance data integrity
CREATE OR REPLACE FUNCTION validate_attendance_data(
    p_activity_id INTEGER,
    p_user_id UUID,
    p_location_lat DECIMAL,
    p_location_long DECIMAL
)
RETURNS TABLE(
    is_valid BOOLEAN,
    error_message TEXT
) LANGUAGE plpgsql AS $$
DECLARE
    v_activity RECORD;
    v_distance DECIMAL;
BEGIN
    -- Get activity details
    SELECT * INTO v_activity
    FROM activities
    WHERE id = p_activity_id;
    
    IF v_activity IS NULL THEN
        RETURN QUERY SELECT FALSE, 'Activity not found';
        RETURN;
    END IF;
    
    -- Check if location is within geofence
    v_distance := calculate_distance(
        p_location_lat, p_location_long,
        v_activity.latitude, v_activity.longitude
    );
    
    IF v_distance > v_activity.radius_meters THEN
        RETURN QUERY SELECT FALSE, 
            'Location outside allowed area. Distance: ' || v_distance::TEXT || 'm';
        RETURN;
    END IF;
    
    RETURN QUERY SELECT TRUE, NULL;
END;
$$;

-- ============================================================
-- 12. AGGREGATE VIEWS FOR REPORTS
-- ============================================================

-- Attendance summary by group
CREATE OR REPLACE VIEW v_attendance_summary AS
SELECT 
    up.group_id,
    g.group_name,
    COUNT(DISTINCT up.id) as total_members,
    COUNT(DISTINCT a.id) as total_attendances,
    COUNT(DISTINCT a.id) FILTER (WHERE a.status = 'present') as present_count,
    COUNT(DISTINCT a.id) FILTER (WHERE a.status = 'late') as late_count,
    COUNT(DISTINCT a.id) FILTER (WHERE DATE(a.check_in_time) = CURRENT_DATE) as today_count,
    MAX(a.check_in_time) as last_attendance
FROM user_profiles up
LEFT JOIN groups g ON up.group_id = g.id
LEFT JOIN attendance a ON up.id = a.user_id
WHERE up.role = 'employee'
GROUP BY up.group_id, g.group_name;

-- User activity summary
CREATE OR REPLACE VIEW v_user_activity_summary AS
SELECT 
    up.id as user_id,
    up.full_name,
    up.role,
    g.group_name,
    COUNT(a.id) as total_attendances,
    COUNT(a.id) FILTER (WHERE a.status = 'present') as present_count,
    COUNT(a.id) FILTER (WHERE a.status = 'late') as late_count,
    COUNT(a.id) FILTER (WHERE DATE(a.check_in_time) = CURRENT_DATE) as today_present,
    AVG(CASE WHEN a.status = 'late' 
        THEN EXTRACT(EPOCH FROM (a.check_in_time - v_activity.late_limit)) 
        END) as avg_late_minutes
FROM user_profiles up
LEFT JOIN groups g ON up.group_id = g.id
LEFT JOIN attendance a ON up.id = a.user_id
LEFT JOIN v_activity ON a.activity_id = v_activity.id
GROUP BY up.id, up.full_name, up.role, g.group_name;

-- ============================================================
-- 13. MAINTENANCE FUNCTIONS
-- ============================================================

-- Clean up expired sessions
CREATE OR REPLACE FUNCTION cleanup_expired_sessions()
RETURNS INTEGER AS $$
DECLARE
    deleted_count INTEGER;
BEGIN
    DELETE FROM user_sessions 
    WHERE expires_at < NOW() OR (is_active = FALSE AND last_activity_at < NOW() - INTERVAL '7 days');
    
    GET DIAGNOSTICS deleted_count = ROW_COUNT;
    RETURN deleted_count;
END;
$$ LANGUAGE plpgsql;

-- Clean up old audit logs (keep 90 days)
CREATE OR REPLACE FUNCTION cleanup_old_audit_logs()
RETURNS INTEGER AS $$
DECLARE
    deleted_count INTEGER;
BEGIN
    DELETE FROM audit_logs 
    WHERE created_at < NOW() - INTERVAL '90 days';
    
    GET DIAGNOSTICS deleted_count = ROW_COUNT;
    RETURN deleted_count;
END;
$$ LANGUAGE plpgsql;

-- Run maintenance weekly (this would be called by cron)
-- SELECT cleanup_expired_sessions();
-- SELECT cleanup_old_audit_logs();

-- ============================================================
-- END OF ENHANCED SECURITY SQL
-- ============================================================
