-- ============================================================
-- ORGANIZATIONS TABLE - Multi-organization support
-- Run this SQL to add multi-organization feature
-- ============================================================

-- 1. Create organizations table
CREATE TABLE IF NOT EXISTS organizations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    description TEXT,
    logo TEXT,
    address TEXT,
    phone VARCHAR(50),
    email VARCHAR(255),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. Enable RLS
ALTER TABLE organizations ENABLE ROW LEVEL SECURITY;

-- 3. Create policies
CREATE POLICY "everyone_can_read_organizations" ON organizations
FOR SELECT TO authenticated
USING (is_active = true);

CREATE POLICY "admins_can_manage_organizations" ON organizations
FOR ALL TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM user_profiles up
        WHERE up.id = auth.uid()
        AND up.role = 'super_admin'
    )
);

-- 4. Add organization_id to groups table
ALTER TABLE groups ADD COLUMN IF NOT EXISTS organization_id UUID REFERENCES organizations(id);

-- 5. Add organization_id to user_profiles table
ALTER TABLE user_profiles ADD COLUMN IF NOT EXISTS organization_id UUID REFERENCES organizations(id);

-- 6. Create indexes
CREATE INDEX IF NOT EXISTS idx_groups_organization ON groups(organization_id);
CREATE INDEX IF NOT EXISTS idx_user_profiles_organization ON user_profiles(organization_id);

-- 7. Create default organization (for existing data)
INSERT INTO organizations (name, description, is_active)
SELECT 'Organization 1', 'Default organization', true
WHERE NOT EXISTS (SELECT 1 FROM organizations LIMIT 1);

-- 8. Update existing groups to belong to first organization
UPDATE groups 
SET organization_id = (SELECT id FROM organizations LIMIT 1)
WHERE organization_id IS NULL;

-- 9. Update existing user_profiles to belong to first organization
UPDATE user_profiles 
SET organization_id = (SELECT organization_id FROM groups WHERE groups.id = user_profiles.group_id LIMIT 1)
WHERE organization_id IS NULL;

SELECT 'Organizations table created successfully!' as result;
