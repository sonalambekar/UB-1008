-- Fix Database Issues for agri_platform
-- Run these queries to resolve any database inconsistencies

-- 1. Ensure proper indexes exist for performance
CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);
CREATE INDEX IF NOT EXISTS idx_users_role_status ON users(role, status);
CREATE INDEX IF NOT EXISTS idx_users_location ON users(latitude, longitude);

CREATE INDEX IF NOT EXISTS idx_land_details_owner ON land_details(owner_id);
CREATE INDEX IF NOT EXISTS idx_land_details_location ON land_details(latitude, longitude);
CREATE INDEX IF NOT EXISTS idx_land_details_survey_number ON land_details(survey_number);

CREATE INDEX IF NOT EXISTS idx_sessions_owner ON sessions(owner_id);
CREATE INDEX IF NOT EXISTS idx_sessions_agent ON sessions(agent_id);
CREATE INDEX IF NOT EXISTS idx_sessions_status ON sessions(status);

-- 2. Fix survey_number uniqueness constraint (allow NULL values)
-- Check if the index exists before dropping and recreating
SET @index_exists = (
    SELECT COUNT(*) 
    FROM INFORMATION_SCHEMA.STATISTICS 
    WHERE TABLE_SCHEMA = 'agri_platform' 
    AND TABLE_NAME = 'land_details' 
    AND INDEX_NAME = 'idx_survey_number_unique'
);

SET @sql = IF(@index_exists > 0, 
    'ALTER TABLE land_details DROP INDEX idx_survey_number_unique',
    'SELECT ''Index idx_survey_number_unique does not exist'' as message'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- Now add the unique index
ALTER TABLE land_details ADD UNIQUE KEY idx_survey_number_unique (survey_number);

-- 3. Ensure polygon_coordinates is properly validated
ALTER TABLE land_details 
MODIFY COLUMN polygon_coordinates LONGTEXT CHARACTER SET utf8mb4 COLLATE utf8mb4_bin 
DEFAULT NULL CHECK (json_valid(`polygon_coordinates`) OR `polygon_coordinates` IS NULL);

-- 4. Update any NULL polygon_coordinates with valid JSON
UPDATE land_details 
SET polygon_coordinates = '[]' 
WHERE polygon_coordinates IS NULL;

-- 5. Ensure proper foreign key constraints
-- Note: MariaDB doesn't support IF NOT EXISTS with ADD CONSTRAINT, so we check first
SET @fk_exists = (
    SELECT COUNT(*) 
    FROM INFORMATION_SCHEMA.KEY_COLUMN_USAGE 
    WHERE TABLE_SCHEMA = 'agri_platform' 
    AND TABLE_NAME = 'land_details' 
    AND CONSTRAINT_NAME = 'fk_land_details_owner'
);

SET @sql = IF(@fk_exists = 0, 
    'ALTER TABLE land_details ADD CONSTRAINT fk_land_details_owner FOREIGN KEY (owner_id) REFERENCES users(id) ON DELETE CASCADE',
    'SELECT ''Constraint fk_land_details_owner already exists'' as message'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @fk_exists = (
    SELECT COUNT(*) 
    FROM INFORMATION_SCHEMA.KEY_COLUMN_USAGE 
    WHERE TABLE_SCHEMA = 'agri_platform' 
    AND TABLE_NAME = 'sessions' 
    AND CONSTRAINT_NAME = 'fk_sessions_land'
);

SET @sql = IF(@fk_exists = 0, 
    'ALTER TABLE sessions ADD CONSTRAINT fk_sessions_land FOREIGN KEY (land_id) REFERENCES land_details(id) ON DELETE CASCADE',
    'SELECT ''Constraint fk_sessions_land already exists'' as message'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @fk_exists = (
    SELECT COUNT(*) 
    FROM INFORMATION_SCHEMA.KEY_COLUMN_USAGE 
    WHERE TABLE_SCHEMA = 'agri_platform' 
    AND TABLE_NAME = 'sessions' 
    AND CONSTRAINT_NAME = 'fk_sessions_owner'
);

SET @sql = IF(@fk_exists = 0, 
    'ALTER TABLE sessions ADD CONSTRAINT fk_sessions_owner FOREIGN KEY (owner_id) REFERENCES users(id) ON DELETE CASCADE',
    'SELECT ''Constraint fk_sessions_owner already exists'' as message'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @fk_exists = (
    SELECT COUNT(*) 
    FROM INFORMATION_SCHEMA.KEY_COLUMN_USAGE 
    WHERE TABLE_SCHEMA = 'agri_platform' 
    AND TABLE_NAME = 'sessions' 
    AND CONSTRAINT_NAME = 'fk_sessions_agent'
);

SET @sql = IF(@fk_exists = 0, 
    'ALTER TABLE sessions ADD CONSTRAINT fk_sessions_agent FOREIGN KEY (agent_id) REFERENCES users(id) ON DELETE SET NULL',
    'SELECT ''Constraint fk_sessions_agent already exists'' as message'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 6. Fix any agents with NULL coordinates by setting default values
UPDATE users 
SET latitude = 28.6139, longitude = 77.2090 
WHERE role = 'agent' AND (latitude IS NULL OR longitude IS NULL);

-- 7. Update land_details that have NULL coordinates
UPDATE land_details 
SET latitude = 28.6139, longitude = 77.2090 
WHERE latitude IS NULL OR longitude IS NULL;

-- 8. Verify data integrity
SELECT 
    'users' as table_name,
    COUNT(*) as total_records,
    COUNT(CASE WHEN email IS NULL OR email = '' THEN 1 END) as invalid_emails,
    COUNT(CASE WHEN role NOT IN ('owner', 'agent', 'admin') THEN 1 END) as invalid_roles
FROM users

UNION ALL

SELECT 
    'land_details' as table_name,
    COUNT(*) as total_records,
    COUNT(CASE WHEN owner_id IS NULL THEN 1 END) as invalid_owners,
    COUNT(CASE WHEN latitude IS NULL OR longitude IS NULL THEN 1 END) as invalid_coordinates
FROM land_details

UNION ALL

SELECT 
    'sessions' as table_name,
    COUNT(*) as total_records,
    COUNT(CASE WHEN land_id IS NULL OR owner_id IS NULL THEN 1 END) as invalid_relations,
    COUNT(CASE WHEN status NOT IN ('pending', 'assigned', 'ongoing', 'completed', 'cancelled') THEN 1 END) as invalid_status
FROM sessions;
