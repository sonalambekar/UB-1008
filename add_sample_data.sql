-- Add sample data for testing (run this if tables are empty)

-- First, check if user ID 2 exists and add sample land if no lands exist
INSERT IGNORE INTO land_details (owner_id, land_name, survey_number, land_size, soil_type, address, status) 
VALUES 
(2, 'Sample Farm', 'SUR-001', 2.5, 'Clay Loam', 'Bangalore, Karnataka', 'active'),
(2, 'Green Valley', 'SUR-002', 5.0, 'Sandy Loam', 'Mumbai, Maharashtra', 'active');

-- Add sample agents with addresses if no agents exist
INSERT IGNORE INTO users (name, email, password, phone, role, status, address, availability, rating) 
VALUES 
('Raj Kumar', 'raj@agent.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', '9876543210', 'agent', 'approved', 'Bangalore, Karnataka', 1, 4.5),
('Priya Sharma', 'priya@agent.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', '9876543211', 'agent', 'approved', 'Mumbai, Maharashtra', 1, 4.2),
('Amit Patel', 'amit@agent.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', '9876543212', 'agent', 'approved', 'Delhi, NCR', 1, 4.8);

-- Check if owner ID 2 exists, if not, create it
INSERT IGNORE INTO users (id, name, email, password, phone, role, status) 
VALUES 
(2, 'Test Owner', 'owner@test.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', '9876543210', 'owner', 'approved');
