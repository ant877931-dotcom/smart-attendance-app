-- ============================================================
-- ORGANIZATIONS TABLE - Simple version (handles existing policies)
-- ============================================================

-- 1. Create organizations table (if not exists)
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

-- 2. Add organization_id to groups table (if not exists)
ALTER TABLE groups ADD COLUMN IF NOT EXISTS organization_id UUID REFERENCES organizations(id);

-- 3. Add organization_id to user_profiles table (if not exists)
ALTER TABLE user_profiles ADD COLUMN IF NOT EXISTS organization_id UUID REFERENCES organizations(id);

-- 4. Create indexes
CREATE INDEX IF NOT EXISTS idx_groups_organization ON groups(organization_id);
CREATE INDEX IF NOT EXISTS idx_user_profiles_organization ON user_profiles(organization_id);

-- 5. Create default organization if not exists
INSERT INTO organizations (name, description, is_active)
SELECT 'Organization 1', 'Default organization', true
WHERE NOT EXISTS (SELECT 1 FROM organizations LIMIT 1);

-- 6. Update existing groups to belong to first organization
UPDATE groups 
SET organization_id = (SELECT id FROM organizations LIMIT 1)
WHERE organization_id IS NULL
AND EXISTS (SELECT 1 FROM organizations LIMIT 1);

SELECT 'Organizations table ready!' as result;
