-- ============================================================
-- FIX RLS POLICIES V2 (SECURED)
-- Drop existing policies first, then create new ones
-- ============================================================

-- Drop all existing policies on user_profiles
DROP POLICY IF EXISTS "users_can_view_own_profile" ON user_profiles;
DROP POLICY IF EXISTS "users_can_read_own_profile" ON user_profiles;
DROP POLICY IF EXISTS "users_can_update_own_profile" ON user_profiles;
DROP POLICY IF EXISTS "admins_can_read_all_profiles" ON user_profiles;

-- Create fresh policies
CREATE POLICY "users_can_read_own_profile_v2" ON user_profiles
FOR SELECT TO authenticated
USING (auth.uid() = id);

CREATE POLICY "users_can_update_own_profile_v2" ON user_profiles
FOR UPDATE TO authenticated
USING (auth.uid() = id);

CREATE POLICY "admins_can_read_all_profiles_v2" ON user_profiles
FOR SELECT TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM user_profiles up
        WHERE up.id = auth.uid()
        AND up.role IN ('super_admin', 'group_admin', 'division_head', 'team_lead', 'sub_team_lead')
    )
);

-- Drop existing policies on attendance
DROP POLICY IF EXISTS "users_can_view_own_attendance" ON attendance;
DROP POLICY IF EXISTS "users_can_read_own_attendance" ON attendance;
DROP POLICY IF EXISTS "users_can_insert_own_attendance" ON attendance;
DROP POLICY IF EXISTS "admins_can_read_all_attendance" ON attendance;

-- Create fresh attendance policies
CREATE POLICY "users_can_read_own_attendance_v2" ON attendance
FOR SELECT TO authenticated
USING (user_id = auth.uid());

CREATE POLICY "users_can_insert_own_attendance_v2" ON attendance
FOR INSERT TO authenticated
WITH CHECK (user_id = auth.uid());

-- NOTE: This is a broad-access policy. Admins can read ALL attendance records.
CREATE POLICY "admins_can_read_all_attendance_v2" ON attendance
FOR SELECT TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM user_profiles up
        WHERE up.id = auth.uid()
        AND up.role IN ('super_admin', 'group_admin', 'division_head', 'team_lead', 'sub_team_lead')
    )
);

-- Drop existing policies on activities
DROP POLICY IF EXISTS "everyone_can_read_activities" ON activities;
DROP POLICY IF EXISTS "everyone_can_read_activities_v2" ON activities;

-- Create fresh activities policies (SECURED)
CREATE POLICY "users_can_read_own_activities_v2" ON activities
FOR SELECT TO authenticated
USING (user_id = auth.uid());

-- Drop existing policies on leave_requests
DROP POLICY IF EXISTS "users_can_read_own_leave" ON leave_requests;
DROP POLICY IF EXISTS "users_can_insert_own_leave" ON leave_requests;

-- Create fresh leave_requests policies
CREATE POLICY "users_can_read_own_leave_v2" ON leave_requests
FOR SELECT TO authenticated
USING (user_id = auth.uid());

CREATE POLICY "users_can_insert_own_leave_v2" ON leave_requests
FOR INSERT TO authenticated
WITH CHECK (user_id = auth.uid());

-- Drop existing policies on notifications
DROP POLICY IF EXISTS "users_can_read_own_notifications" ON notifications;
DROP POLICY IF EXISTS "users_can_insert_own_notifications" ON notifications;
DROP POLICY IF EXISTS "users_can_insert_own_notifications_v2" ON notifications;

-- Create fresh notifications policies (SECURED)
CREATE POLICY "users_can_read_own_notifications_v2" ON notifications
FOR SELECT TO authenticated
USING (user_id = auth.uid());

CREATE POLICY "users_can_insert_own_notifications_v2" ON notifications
FOR INSERT TO authenticated
WITH CHECK (user_id = auth.uid());

-- Grant permissions
GRANT SELECT, UPDATE ON user_profiles TO authenticated;
GRANT SELECT, INSERT ON attendance TO authenticated;
GRANT SELECT, INSERT ON activities TO authenticated; -- Added INSERT
GRANT SELECT, INSERT ON leave_requests TO authenticated;
GRANT SELECT, INSERT ON notifications TO authenticated;

SELECT 'RLS Policies fixed successfully!' as result;
