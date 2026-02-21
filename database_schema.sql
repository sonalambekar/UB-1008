-- Geo-Based Smart Agriculture Management Platform Database Schema
-- MySQL Database

CREATE DATABASE IF NOT EXISTS agri_platform;
USE agri_platform;

-- 1️⃣ users table
CREATE TABLE users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    phone VARCHAR(20) NOT NULL,
    role ENUM('owner', 'agent', 'admin') NOT NULL,
    status ENUM('pending', 'approved', 'rejected') DEFAULT 'pending',
    latitude DECIMAL(10, 8) NULL,
    longitude DECIMAL(11, 8) NULL,
    availability BOOLEAN DEFAULT TRUE,
    rating DECIMAL(3, 2) DEFAULT 0.00,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_email (email),
    INDEX idx_role_status (role, status),
    INDEX idx_location (latitude, longitude)
);

-- 2️⃣ land_details table
CREATE TABLE land_details (
    id INT AUTO_INCREMENT PRIMARY KEY,
    owner_id INT NOT NULL,
    land_name VARCHAR(255) NOT NULL,
    latitude DECIMAL(10, 8) NOT NULL,
    longitude DECIMAL(11, 8) NOT NULL,
    polygon_coordinates JSON NOT NULL,
    land_size DECIMAL(10, 2) NOT NULL,
    soil_type VARCHAR(100) NOT NULL,
    address TEXT NOT NULL,
    status ENUM('active', 'inactive') DEFAULT 'active',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (owner_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_owner (owner_id),
    INDEX idx_location (latitude, longitude)
);

-- 3️⃣ land_documents table
CREATE TABLE land_documents (
    id INT AUTO_INCREMENT PRIMARY KEY,
    land_id INT NOT NULL,
    document_path VARCHAR(500) NOT NULL,
    document_type ENUM('government_id', 'ownership_proof', 'other') NOT NULL,
    uploaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (land_id) REFERENCES land_details(id) ON DELETE CASCADE,
    INDEX idx_land (land_id)
);

-- 4️⃣ sessions table
CREATE TABLE sessions (
    id INT AUTO_INCREMENT PRIMARY KEY,
    land_id INT NOT NULL,
    owner_id INT NOT NULL,
    agent_id INT NULL,
    crop_type VARCHAR(100) NOT NULL,
    duration_days INT NOT NULL,
    budget DECIMAL(10, 2) NOT NULL,
    budget_min DECIMAL(10, 2) NULL,
    budget_max DECIMAL(10, 2) NULL,
    payment_type ENUM('fixed', 'milestone') DEFAULT 'fixed',
    seeds_provided BOOLEAN DEFAULT FALSE,
    fertilizer_provided BOOLEAN DEFAULT FALSE,
    pesticides_provided BOOLEAN DEFAULT FALSE,
    preferred_start_date DATE NULL,
    harvest_deadline DATE NULL,
    is_urgent BOOLEAN DEFAULT FALSE,
    special_instructions TEXT NULL,
    risk_acknowledged BOOLEAN DEFAULT FALSE,
    expected_yield DECIMAL(10, 2) NOT NULL,
    expected_profit DECIMAL(10, 2) NOT NULL,
    status ENUM('pending', 'assigned', 'ongoing', 'completed', 'cancelled') DEFAULT 'pending',
    assigned_at TIMESTAMP NULL,
    started_at TIMESTAMP NULL,
    completed_at TIMESTAMP NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (land_id) REFERENCES land_details(id) ON DELETE CASCADE,
    FOREIGN KEY (owner_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (agent_id) REFERENCES users(id) ON DELETE SET NULL,
    INDEX idx_owner (owner_id),
    INDEX idx_agent (agent_id),
    INDEX idx_status (status)
);

-- 5️⃣ milestones table
CREATE TABLE milestones (
    id INT AUTO_INCREMENT PRIMARY KEY,
    session_id INT NOT NULL,
    title VARCHAR(255) NOT NULL,
    description TEXT NOT NULL,
    sequence_order INT NOT NULL,
    status ENUM('pending', 'in_progress', 'completed', 'approved') DEFAULT 'pending',
    payment_amount DECIMAL(10, 2) NOT NULL,
    agent_planned_description TEXT NULL,
    agent_planned_cost DECIMAL(10, 2) NULL,
    owner_remarks TEXT NULL,
    completed_at TIMESTAMP NULL,
    approved_at TIMESTAMP NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (session_id) REFERENCES sessions(id) ON DELETE CASCADE,
    INDEX idx_session (session_id),
    INDEX idx_status (status),
    INDEX idx_sequence (session_id, sequence_order)
);

-- 6️⃣ milestone_logs table
CREATE TABLE milestone_logs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    milestone_id INT NOT NULL,
    agent_id INT NOT NULL,
    proof_image VARCHAR(500) NULL,
    latitude DECIMAL(10, 8) NULL,
    longitude DECIMAL(11, 8) NULL,
    notes TEXT NULL,
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (milestone_id) REFERENCES milestones(id) ON DELETE CASCADE,
    FOREIGN KEY (agent_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_milestone (milestone_id),
    INDEX idx_agent (agent_id)
);

-- 7️⃣ payments table
CREATE TABLE payments (
    id INT AUTO_INCREMENT PRIMARY KEY,
    session_id INT NOT NULL,
    milestone_id INT NOT NULL,
    amount DECIMAL(10, 2) NOT NULL,
    payment_status ENUM('pending', 'paid', 'failed') DEFAULT 'pending',
    paid_at TIMESTAMP NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (session_id) REFERENCES sessions(id) ON DELETE CASCADE,
    FOREIGN KEY (milestone_id) REFERENCES milestones(id) ON DELETE CASCADE,
    INDEX idx_session (session_id),
    INDEX idx_status (payment_status)
);

-- 8️⃣ reports table
CREATE TABLE reports (
    id INT AUTO_INCREMENT PRIMARY KEY,
    session_id INT NOT NULL,
    total_yield DECIMAL(10, 2) NULL,
    total_cost DECIMAL(10, 2) NULL,
    profit DECIMAL(10, 2) NULL,
    performance_score DECIMAL(5, 2) NULL,
    delays_days INT DEFAULT 0,
    notes TEXT NULL,
    ai_recommendations TEXT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (session_id) REFERENCES sessions(id) ON DELETE CASCADE,
    INDEX idx_session (session_id)
);

-- 9️⃣ owner_verifications table
CREATE TABLE owner_verifications (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL UNIQUE,
    aadhaar_number VARCHAR(12) NOT NULL,
    dob DATE NOT NULL,
    age INT NOT NULL,
    address TEXT NOT NULL,
    city VARCHAR(100) NOT NULL,
    state VARCHAR(100) NOT NULL,
    pincode VARCHAR(10) NOT NULL,
    proof_file_path VARCHAR(500) NULL,
    proof_file_type VARCHAR(50) NULL,
    status ENUM('pending', 'approved', 'rejected') DEFAULT 'pending',
    admin_remarks TEXT NULL,
    submitted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    reviewed_at TIMESTAMP NULL,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_user (user_id),
    INDEX idx_status (status)
);

-- Insert default admin user (password: admin123)
INSERT INTO users (name, email, password, phone, role, status) VALUES 
('System Admin', 'admin@agri.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', '1234567890', 'admin', 'approved');

-- Insert sample data for testing
INSERT INTO users (name, email, password, phone, role, status, latitude, longitude) VALUES 
('John Farmer', 'john@farmer.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', '9876543210', 'owner', 'approved', 28.6139, 77.2090),
('Raj Agent', 'raj@agent.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', '8765432109', 'agent', 'approved', 28.6239, 77.2190);

-- Insert sample land
INSERT INTO land_details (owner_id, land_name, latitude, longitude, polygon_coordinates, land_size, soil_type, address) VALUES 
(2, 'Green Valley Farm', 28.6139, 77.2090, 
'[[[77.2090, 28.6139], [77.2100, 28.6139], [77.2100, 28.6149], [77.2090, 28.6149], [77.2090, 28.6139]]]', 
2.5, 'Clay Loam', 'Near Delhi, India');

-- Insert sample session
INSERT INTO sessions (land_id, owner_id, crop_type, duration_days, budget, expected_yield, expected_profit) VALUES 
(1, 2, 'Wheat', 120, 50000.00, 80000.00, 30000.00);

-- Insert default milestones for the session
INSERT INTO milestones (session_id, title, description, sequence_order, payment_amount) VALUES 
(1, 'Land Preparation', 'Clear and prepare the land for cultivation', 1, 10000.00),
(1, 'Sowing', 'Plant wheat seeds in prepared soil', 2, 15000.00),
(1, 'Irrigation Setup', 'Install irrigation system and first watering', 3, 10000.00),
(1, 'Growth Monitoring', 'Monitor crop growth and apply fertilizers', 4, 10000.00),
(1, 'Harvesting', 'Harvest mature wheat crops', 5, 5000.00);
