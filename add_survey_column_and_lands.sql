-- Add survey_number column to land_details table
ALTER TABLE land_details 
ADD COLUMN survey_number VARCHAR(100) UNIQUE AFTER land_name;

-- Add index for survey_number
CREATE INDEX idx_survey_number ON land_details(survey_number);

-- Update existing lands to add coordinates and survey numbers
UPDATE land_details SET 
    latitude = 28.6139, 
    longitude = 77.2090, 
    survey_number = 'SUR-001' 
WHERE id = 1;

-- Add sample lands for testing (assuming user ID 2 exists)
INSERT IGNORE INTO land_details (owner_id, land_name, survey_number, latitude, longitude, land_size, soil_type, address, status, created_at) 
VALUES 
(2, 'Green Valley Farm', 'SUR-001', 28.6139, 77.2090, 3.5, 'Clay Loam', 'Harihar, Davanagere', 'active', NOW()),
(2, 'Sunset Fields', 'SUR-002', 28.6145, 77.2095, 2.0, 'Sandy Loam', 'Davanagere, Karnataka', 'active', NOW()),
(2, 'Golden Harvest', 'SUR-003', 28.6133, 77.2085, 4.8, 'Black Soil', 'Chitradurga, Karnataka', 'active', NOW()),
(2, 'River View Farm', 'SUR-004', 28.6140, 77.2100, 1.5, 'Red Loam', 'Bangalore, Karnataka', 'active', NOW()),
(2, 'Mountain Top Estate', 'SUR-005', 28.6135, 77.2080, 6.0, 'Mixed Soil', 'Mysore, Karnataka', 'active', NOW());

-- Add sample agents with coordinates for testing
INSERT IGNORE INTO users (name, email, password, phone, role, status, latitude, longitude, availability, rating) VALUES 
('Ramesh Kumar', 'ramesh@agent.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', '9876543211', 'agent', 'approved', 28.6150, 77.2080, TRUE, 4.5),
('Suresh Patel', 'suresh@agent.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', '9876543212', 'agent', 'approved', 28.6130, 77.2110, TRUE, 4.2),
('Vikram Singh', 'vikram@agent.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', '9876543213', 'agent', 'approved', 28.6160, 77.2070, TRUE, 4.8);
