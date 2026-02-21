-- Add address column to users table for agents
ALTER TABLE users 
ADD COLUMN address TEXT NULL AFTER phone;

-- Add index for address searching
CREATE INDEX idx_address ON users(address(100));

-- Update existing agents with sample addresses (optional)
UPDATE users 
SET address = 'Bangalore, Karnataka' 
WHERE role = 'agent' AND address IS NULL;
