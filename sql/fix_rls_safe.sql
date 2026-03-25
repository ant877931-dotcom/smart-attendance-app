-- ============================================================
-- SAFE RLS POLICIES FOR SMART ATTENDANCE
-- Jalankan ini untuk perbaikan RLS yang aman
-- ============================================================

-- 1. DROP existing restrictive policies
DROP POLICY IF EXISTS "Service role can insert audit_logs" ON audit_logs;
DROP POLICY IF EXISTS "Service role can select audit_logs" ON audit_logs;

-- 2. User Profiles - Allow authenticated users to read their own profile
CREATE POLICY "users_can_read_own_profile" ON user_profiles
FOR SELECT TO authenticated
USING (auth.uid() = id);

-- 3. User Profiles - Allow users to update their own profile
CREATE POLICY "users_can_update_own_profile" ON user_profiles
FOR UPDATE TO authenticated
USING (auth.uid() = id);

-- 4. User Profiles - Allow admins to read all profiles
CREATE POLICY "admins_can_read_all_profiles" ON user_profiles
FOR SELECT TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM user_profiles up
        WHERE up.id = auth.uid()
        AND up.role IN ('super_admin', 'group_admin', 'division_head', 'team_lead', 'sub_team_lead')
    )
);

-- 5. Attendance - Allow users to read their own attendance
CREATE POLICY "users_can_read_own_attendance" ON attendance
FOR SELECT TO authenticated
USING (user_id = auth.uid());

-- 6. Attendance - Allow users to insert their own attendance
CREATE POLICY "users_can_insert_own_attendance" ON attendance
FOR INSERT TO authenticated
WITH CHECK (user_id = auth.uid());

-- 7. Attendance - Allow admins to read all attendance
CREATE POLICY "admins_can_read_all_attendance" ON attendance
FOR SELECT TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM user_profiles up
        WHERE up.id = auth.uid()
        AND up.role IN ('super_admin', 'group_admin', 'division_head', 'team_lead', 'sub_team_lead')
    )
);

-- 8. Activities - Allow everyone to read activities
CREATE POLICY "everyone_can_read_activities" ON activities
FOR SELECT TO authenticated
USING (true);

-- 9. Activities - Allow admins to insert/update/delete
CREATE POLICY "admins_can_manage_activities" ON activities
FOR ALL TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM user_profiles up
        WHERE up.id = auth.uid()
        AND up.role IN ('super_admin', 'group_admin', 'division_head', 'team_lead', 'sub_team_lead')
    )
);

-- 10. Leave Requests - Users can read their own
CREATE POLICY "users_can_read_own_leave" ON leave_requests
FOR SELECT TO authenticated
USING (user_id = auth.uid());

-- 11. Leave Requests - Users can insert their own
CREATE POLICY "users_can_insert_own_leave" ON leave_requests
FOR INSERT TO authenticated
WITH CHECK (user_id = auth.uid());

-- 12. Leave Requests - Admins can read all
CREATE POLICY "admins_can_read_all_leave" ON leave_requests
FOR SELECT TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM user_profiles up
        WHERE up.id = auth.uid()
        AND up.role IN ('super_admin', 'group_admin', 'division_head', 'team_lead', 'sub_team_lead')
    )
);

-- 13. Groups - Everyone can read
CREATE POLICY "everyone_can_read_groups" ON groups
FOR SELECT TO authenticated
USING (true);

-- 14. Notifications - Users can read their own
CREATE POLICY "users_can_read_own_notifications" ON notifications
FOR SELECT TO authenticated
USING (user_id = auth.uid());

-- 15. Notifications - Users can insert notifications for themselves
CREATE POLICY "users_can_insert_own_notifications" ON notifications
FOR INSERT TO authenticated
WITH CHECK (user_id = auth.uid() OR user_id IS NULL);

-- 16. Registration Tokens - Admins only
CREATE POLICY "admins_can_manage_tokens" ON registration_tokens
FOR ALL TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM user_profiles up
        WHERE up.id = auth.uid()
        AND up.role = 'super_admin'
    )
);

-- 17. Teams - Everyone can read
CREATE POLICY "everyone_can_read_teams" ON teams
FOR SELECT TO authenticated
USING (true);

-- 18. Sub Teams - Everyone can read
CREATE POLICY "everyone_can_read_sub_teams" ON sub_teams
FOR SELECT TO authenticated
USING (true);

-- ============================================================
-- GRANT PERMISSIONS
-- ============================================================

-- Grant select on all tables to authenticated users
GRANT SELECT ON user_profiles TO authenticated;
GRANT SELECT ON attendance TO authenticated;
GRANT SELECT ON activities TO authenticated;
GRANT SELECT ON leave_requests TO authenticated;
GRANT SELECT ON groups TO authenticated;
GRANT SELECT ON teams TO authenticated;
GRANT SELECT ON sub_teams TO authenticated;
GRANT SELECT ON notifications TO authenticated;
GRANT SELECT ON registration_tokens TO authenticated;

-- Grant insert/update on user_profiles to authenticated users
GRANT UPDATE ON user_profiles TO authenticated;

-- Grant insert on attendance to authenticated users
GRANT INSERT ON attendance TO authenticated;

-- Grant insert on leave_requests to authenticated users
GRANT INSERT ON leave_requests TO authenticated;

-- Grant insert on notifications to authenticated users
GRANT INSERT ON notifications TO authenticated;

-- Grant all on registration_tokens to super_admin
GRANT ALL ON registration_tokens TO authenticated;

-- ============================================================
-- VERIFY RLS STATUS
-- ============================================================

SELECT 
    schemaname,
    tablename,
    policyname,
    permissive,
    roles,
    cmd
FROM pg_policies
WHERE schemaname = 'public'
ORDER BY tablename, policyname;
