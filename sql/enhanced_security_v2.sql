-- ============================================================
-- ENHANCED SECURITY & PERFORMANCE SQL v2.0 (FIXED)
-- Smart Attendance System
-- ============================================================

-- ============================================================
-- 1. ENHANCED AUDIT LOGGING TABLE
-- ============================================================

-- Create audit_logs table if not exists
CREATE TABLE IF NOT EXISTS audit_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID,
    action VARCHAR(100) NOT NULL,
    table_name VARCHAR(100),
    record_id VARCHAR(100),
    previous_data JSONB,
    new_data JSONB,
    ip_address VARCHAR(50),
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

-- Indexes for audit logs (only if not exists)
CREATE INDEX IF NOT EXISTS idx_audit_logs_user_id ON audit_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_audit_logs_action ON audit_logs(action);
CREATE INDEX IF NOT EXISTS idx_audit_logs_created_at ON audit_logs(created_at DESC);

-- ============================================================
-- 2. SECURE TOKEN STORAGE
-- ============================================================

CREATE TABLE IF NOT EXISTS secure_tokens (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL,
    token_type VARCHAR(50) NOT NULL,
    token_hash VARCHAR(255) NOT NULL,
    expires_at TIMESTAMPTZ NOT NULL,
    is_revoked BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    last_used_at TIMESTAMPTZ,
    device_info JSONB,
    ip_address VARCHAR(50)
);

CREATE INDEX IF NOT EXISTS idx_secure_tokens_user ON secure_tokens(user_id);
CREATE INDEX IF NOT EXISTS idx_secure_tokens_expires ON secure_tokens(expires_at);

-- ============================================================
-- 3. SESSION MANAGEMENT
-- ============================================================

CREATE TABLE IF NOT EXISTS user_sessions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL,
    session_token VARCHAR(255) NOT NULL,
    device_info JSONB,
    ip_address VARCHAR(50),
    location JSONB,
    is_active BOOLEAN DEFAULT TRUE,
    last_activity_at TIMESTAMPTZ DEFAULT NOW(),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    expires_at TIMESTAMPTZ NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_sessions_user ON user_sessions(user_id);
CREATE INDEX IF NOT EXISTS idx_sessions_token ON user_sessions(session_token);

-- ============================================================
-- 4. ENHANCED ATTENDANCE COLUMNS
-- ============================================================

-- Add security columns to attendance (only if not exists)
DO $$ 
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'attendance' AND column_name = 'device_id') THEN
        ALTER TABLE attendance ADD COLUMN device_id VARCHAR(100);
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'attendance' AND column_name = 'device_info') THEN
        ALTER TABLE attendance ADD COLUMN device_info JSONB;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'attendance' AND column_name = 'is_mocked_location') THEN
        ALTER TABLE attendance ADD COLUMN is_mocked_location BOOLEAN DEFAULT FALSE;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'attendance' AND column_name = 'location_accuracy') THEN
        ALTER TABLE attendance ADD COLUMN location_accuracy DECIMAL(8, 2);
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'attendance' AND column_name = 'verified_with_biometric') THEN
        ALTER TABLE attendance ADD COLUMN verified_with_biometric BOOLEAN DEFAULT FALSE;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'attendance' AND column_name = 'verification_method') THEN
        ALTER TABLE attendance ADD COLUMN verification_method VARCHAR(50);
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'attendance' AND column_name = 'offline_synced') THEN
        ALTER TABLE attendance ADD COLUMN offline_synced BOOLEAN DEFAULT FALSE;
    END IF;
END $$;

-- Indexes for attendance security
CREATE INDEX IF NOT EXISTS idx_attendance_device ON attendance(device_id);
CREATE INDEX IF NOT EXISTS idx_attendance_mocked ON attendance(is_mocked_location);
CREATE INDEX IF NOT EXISTS idx_attendance_verified ON attendance(verified_with_biometric);
CREATE INDEX IF NOT EXISTS idx_attendance_offline ON attendance(offline_synced);

-- ============================================================
-- 5. FACE RECOGNITION TABLES
-- ============================================================

CREATE TABLE IF NOT EXISTS face_templates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL,
    template_data TEXT NOT NULL,
    encryption_key_id VARCHAR(100),
    quality_score DECIMAL(5, 2),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    is_active BOOLEAN DEFAULT TRUE,
    last_verified_at TIMESTAMPTZ,
    verification_count INTEGER DEFAULT 0,
    failed_attempts INTEGER DEFAULT 0
);

CREATE INDEX IF NOT EXISTS idx_face_templates_user ON face_templates(user_id);

-- Face verification log
CREATE TABLE IF NOT EXISTS face_verification_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID,
    template_id UUID,
    verification_result VARCHAR(20) NOT NULL,
    confidence_score DECIMAL(5, 2),
    liveness_score DECIMAL(5, 2),
    attempt_method VARCHAR(50),
    device_info JSONB,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_face_logs_user ON face_verification_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_face_logs_created ON face_verification_logs(created_at DESC);

-- ============================================================
-- 6. PERFORMANCE INDEXES
-- ============================================================

-- Composite indexes for common queries (avoid DATE() function for compatibility)
CREATE INDEX IF NOT EXISTS idx_attendance_user ON attendance(user_id);
CREATE INDEX IF NOT EXISTS idx_attendance_checkin ON attendance(check_in_time);
CREATE INDEX IF NOT EXISTS idx_attendance_activity ON attendance(activity_id);
CREATE INDEX IF NOT EXISTS idx_attendance_status ON attendance(status);
CREATE INDEX IF NOT EXISTS idx_user_profiles_role ON user_profiles(role);
CREATE INDEX IF NOT EXISTS idx_user_profiles_group ON user_profiles(group_id);
CREATE INDEX IF NOT EXISTS idx_activities_start ON activities(start_time);

-- ============================================================
-- 7. HELPER FUNCTIONS
-- ============================================================

-- Calculate distance between two points (Haversine formula)
CREATE OR REPLACE FUNCTION calculate_distance(
    lat1 DECIMAL, lon1 DECIMAL,
    lat2 DECIMAL, lon2 DECIMAL
)
RETURNS DECIMAL AS $$
DECLARE
    earth_radius DECIMAL := 6371000;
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

-- ============================================================
-- 8. VIEWS FOR REPORTS
-- ============================================================

-- Attendance summary by group
CREATE OR REPLACE VIEW v_attendance_summary AS
SELECT 
    up.group_id,
    g.group_name,
    COUNT(DISTINCT up.id) as total_members,
    COUNT(a.id) as total_attendances,
    COUNT(a.id) FILTER (WHERE a.status = 'present') as present_count,
    COUNT(a.id) FILTER (WHERE a.status = 'late') as late_count,
    COUNT(a.id) FILTER (WHERE a.check_in_time >= CURRENT_DATE) as today_count
FROM user_profiles up
LEFT JOIN groups g ON up.group_id = g.id
LEFT JOIN attendance a ON up.id = a.user_id
WHERE up.role = 'employee'
GROUP BY up.group_id, g.group_name;

-- ============================================================
-- 9. MAINTENANCE FUNCTIONS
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

-- ============================================================
-- END OF ENHANCED SECURITY SQL v2.0
-- ============================================================
