-- ============================================================
-- BACKEND VALIDATION - Supabase Edge Functions / PostgreSQL
-- ============================================================

-- 1. VALIDATION FUNCTION FOR ATTENDANCE
-- ============================================================

-- Function to validate attendance request
CREATE OR REPLACE FUNCTION validate_attendance_request(
    p_user_id UUID,
    p_organization_id UUID,
    p_latitude DOUBLE PRECISION,
    p_longitude DOUBLE PRECISION,
    p_timestamp TIMESTAMPTZ
)
RETURNS JSONB AS $$
DECLARE
    v_result JSONB;
    v_org_location JSONB;
    v_radius_meters DOUBLE PRECISION;
    v_distance_meters DOUBLE PRECISION;
    v_is_within_geofence BOOLEAN;
    v_min_check_in_time TIME;
    v_max_check_in_time TIME;
BEGIN
    -- Default response
    v_result := jsonb_build_object(
        'valid', false,
        'message', 'Validasi gagal'
    );

    -- Get organization location and settings
    SELECT 
        COALESCE(office_location, jsonb_build_object('lat', 0, 'lng', 0)),
        COALESCE(geofence_radius, 100)
    INTO v_org_location, v_radius_meters
    FROM organizations
    WHERE id = p_organization_id;

    -- Calculate distance
    v_distance_meters := (
        SELECT floor(
            (6371000 * acos(
                cos(radians(p_latitude)) * cos(radians((v_org_location->>'lat')::double precision)) *
                cos(radians((v_org_location->>'lng')::double precision) - radians(p_longitude)) +
                sin(radians(p_latitude)) * sin(radians((v_org_location->>'lat')::double precision))
            ))
        )
    );

    -- Check if within geofence
    v_is_within_geofence := v_distance_meters <= v_radius_meters;

    IF NOT v_is_within_geofence THEN
        v_result := jsonb_build_object(
            'valid', false,
            'message', 'Anda berada di luar area kantor',
            'distance', v_distance_meters,
            'allowed_radius', v_radius_meters
        );
        RETURN v_result;
    END IF;

    -- Get check-in time settings
    SELECT 
        COALESCE(check_in_start_time::time, '08:00'::time),
        COALESCE(check_in_end_time::time, '10:00'::time)
    INTO v_min_check_in_time, v_max_check_in_time
    FROM organizations
    WHERE id = p_organization_id;

    -- Check if within check-in hours
    IF p_timestamp::time < v_min_check_in_time OR p_timestamp::time > v_max_check_in_time THEN
        v_result := jsonb_build_object(
            'valid', false,
            'message', 'Diluar jam check-in yang diizinkan',
            'allowed_time', jsonb_build_object(
                'start', v_min_check_in_time,
                'end', v_max_check_in_time
            )
        );
        RETURN v_result;
    END IF;

    -- Check if already checked in today
    IF EXISTS (
        SELECT 1 FROM attendance 
        WHERE user_id = p_user_id 
        AND DATE(timestamp) = DATE(p_timestamp)
        AND check_type = 'check_in'
    ) THEN
        v_result := jsonb_build_object(
            'valid', false,
            'message', 'Anda sudah check-in hari ini'
        );
        RETURN v_result;
    END IF;

    -- All checks passed
    v_result := jsonb_build_object(
        'valid', true,
        'message', 'Validasi berhasil',
        'distance', v_distance_meters
    );

    RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 2. VALIDATION FUNCTION FOR USER INPUT
-- ============================================================

-- Function to sanitize and validate user input
CREATE OR REPLACE FUNCTION validate_user_input(
    p_input TEXT,
    p_input_type TEXT
)
RETURNS JSONB AS $$
DECLARE
    v_result JSONB;
    v_sanitized TEXT;
BEGIN
    v_result := jsonb_build_object(
        'valid', true,
        'sanitized', p_input
    );

    -- Check for SQL injection patterns
    IF p_input ~* '(select|insert|update|delete|drop|union|alter|create|truncate)' THEN
        v_result := jsonb_build_object(
            'valid', false,
            'message', 'Input mengandung karakter tidak diizinkan'
        );
        RETURN v_result;
    END IF;

    -- Check for XSS patterns
    IF p_input ~* '<[^>]*>' OR p_input ~* 'javascript:' OR p_input ~* 'onerror=' THEN
        v_result := jsonb_build_object(
            'valid', false,
            'message', 'Input mengandung karakter berbahaya'
        );
        RETURN v_result;
    END IF;

    -- Type-specific validation
    CASE p_input_type
        WHEN 'email' THEN
            IF p_input !~ '^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$' THEN
                v_result := jsonb_build_object(
                    'valid', false,
                    'message', 'Format email tidak valid'
                );
            END IF;
        WHEN 'phone' THEN
            IF p_input !~ '^(\+62|62|0)[0-9]{9,12}$' THEN
                v_result := jsonb_build_object(
                    'valid', false,
                    'message', 'Format nomor HP tidak valid'
                );
            END IF;
        WHEN 'name' THEN
            IF length(p_input) < 2 THEN
                v_result := jsonb_build_object(
                    'valid', false,
                    'message', 'Nama minimal 2 karakter'
                );
            END IF;
        ELSE
            NULL;
    END CASE;

    RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 3. RATE LIMITING FUNCTION
-- ============================================================

-- Function to check rate limiting
CREATE OR REPLACE FUNCTION check_rate_limit(
    p_user_id UUID,
    p_action TEXT,
    p_limit INTEGER DEFAULT 10,
    p_window_seconds INTEGER DEFAULT 60
)
RETURNS JSONB AS $$
DECLARE
    v_count INTEGER;
    v_result JSONB;
    v_window_start TIMESTAMPTZ;
BEGIN
    v_window_start := NOW() - (p_window_seconds || ' seconds')::INTERVAL;

    -- Count recent actions
    SELECT COUNT(*) INTO v_count
    FROM audit_logs
    WHERE user_id = p_user_id
    AND action = p_action
    AND created_at > v_window_start;

    IF v_count >= p_limit THEN
        v_result := jsonb_build_object(
            'allowed', false,
            'message', 'Terlalu banyak permintaan. Coba lagi nanti.',
            'retry_after', p_window_seconds
        );
    ELSE
        v_result := jsonb_build_object(
            'allowed', true,
            'remaining', p_limit - v_count - 1
        );
    END IF;

    RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 4. PASSWORD STRENGTH VALIDATION
-- ============================================================

-- Function to validate password strength
CREATE OR REPLACE FUNCTION validate_password_strength(
    p_password TEXT
)
RETURNS JSONB AS $$
DECLARE
    v_score INTEGER := 0;
    v_feedback TEXT := '';
BEGIN
    -- Check length
    IF length(p_password) >= 8 THEN
        v_score := v_score + 1;
    ELSE
        v_feedback := v_feedback || 'Password minimal 8 karakter. ';
    END IF;

    -- Check uppercase
    IF p_password ~ '[A-Z]' THEN
        v_score := v_score + 1;
    ELSE
        v_feedback := v_feedback || 'Password harus ada huruf besar. ';
    END IF;

    -- Check lowercase
    IF p_password ~ '[a-z]' THEN
        v_score := v_score + 1;
    ELSE
        v_feedback := v_feedback || 'Password harus ada huruf kecil. ';
    END IF;

    -- Check digit
    IF p_password ~ '[0-9]' THEN
        v_score := v_score + 1;
    ELSE
        v_feedback := v_feedback || 'Password harus ada angka. ';
    END IF;

    -- Check special character
    IF p_password ~ '[!@#$%^&*(),.?":{}|<>]' THEN
        v_score := v_score + 1;
    ELSE
        v_feedback := v_feedback || 'Password harus ada karakter khusus. ';
    END IF;

    RETURN jsonb_build_object(
        'valid', v_score >= 4,
        'score', v_score,
        'max_score', 5,
        'feedback', COALESCE(v_feedback, 'Password kuat!')
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 5. QR CODE VALIDATION
-- ============================================================

-- Function to validate QR code format
CREATE OR REPLACE FUNCTION validate_qr_code(
    p_qr_code TEXT
)
RETURNS JSONB AS $$
DECLARE
    v_result JSONB;
BEGIN
    -- Check if empty
    IF p_qr_code IS NULL OR length(trim(p_qr_code)) = 0 THEN
        v_result := jsonb_build_object(
            'valid', false,
            'message', 'QR Code tidak boleh kosong'
        );
        RETURN v_result;
    END IF;

    -- Check length
    IF length(p_qr_code) < 5 OR length(p_qr_code) > 100 THEN
        v_result := jsonb_build_object(
            'valid', false,
            'message', 'QR Code tidak valid'
        );
        RETURN v_result;
    END IF;

    -- Check format (alphanumeric and common symbols like . : / @ - _)
    -- Diperbarui agar menerima URL atau format kompleks lainnya
    IF p_qr_code !~ '^[a-zA-Z0-9\-_.:/@ ]+$' THEN
        v_result := jsonb_build_object(
            'valid', false,
            'message', 'Format QR Code tidak valid (mengandung karakter terlarang)'
        );
        RETURN v_result;
    END IF;

    v_result := jsonb_build_object(
        'valid', true,
        'message', 'QR Code valid'
    );

    RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
