<?php
// Database Update Script
require_once 'config/database.php';

echo "Starting database updates...\n";

try {
    $database = new Database();
    $conn = $database->getConnection();
    
    if (!$conn) {
        throw new Exception("Database connection failed");
    }
    
    echo "Connected to database successfully\n";
    
    // Check if survey_number column exists
    $checkColumn = "SHOW COLUMNS FROM land_details LIKE 'survey_number'";
    $stmt = $conn->prepare($checkColumn);
    $stmt->execute();
    
    if ($stmt->rowCount() == 0) {
        echo "Adding survey_number column...\n";
        $alterTable = "ALTER TABLE land_details ADD COLUMN survey_number VARCHAR(100) UNIQUE AFTER land_name";
        $conn->exec($alterTable);
        echo "survey_number column added successfully\n";
        
        // Add index
        $addIndex = "CREATE INDEX idx_survey_number ON land_details(survey_number)";
        $conn->exec($addIndex);
        echo "Index for survey_number added successfully\n";
    } else {
        echo "survey_number column already exists\n";
    }
    
    // Update existing land with coordinates
    echo "Updating existing land with coordinates...\n";
    $updateLand = "UPDATE land_details SET latitude = 28.6139, longitude = 77.2090, survey_number = 'SUR-001' WHERE id = 1";
    $conn->exec($updateLand);
    echo "Existing land updated\n";
    
    // Insert sample lands
    $lands = [
        [
            'owner_id' => 2,
            'land_name' => 'Green Valley Farm',
            'survey_number' => 'SUR-001',
            'latitude' => 28.6139,
            'longitude' => 77.2090,
            'land_size' => 3.5,
            'soil_type' => 'Clay Loam',
            'address' => 'Harihar, Davanagere'
        ],
        [
            'owner_id' => 2,
            'land_name' => 'Sunset Fields',
            'survey_number' => 'SUR-002',
            'latitude' => 28.6145,
            'longitude' => 77.2095,
            'land_size' => 2.0,
            'soil_type' => 'Sandy Loam',
            'address' => 'Davanagere, Karnataka'
        ],
        [
            'owner_id' => 2,
            'land_name' => 'Golden Harvest',
            'survey_number' => 'SUR-003',
            'latitude' => 28.6133,
            'longitude' => 77.2085,
            'land_size' => 4.8,
            'soil_type' => 'Black Soil',
            'address' => 'Chitradurga, Karnataka'
        ],
        [
            'owner_id' => 2,
            'land_name' => 'River View Farm',
            'survey_number' => 'SUR-004',
            'latitude' => 28.6140,
            'longitude' => 77.2100,
            'land_size' => 1.5,
            'soil_type' => 'Red Loam',
            'address' => 'Bangalore, Karnataka'
        ],
        [
            'owner_id' => 2,
            'land_name' => 'Mountain Top Estate',
            'survey_number' => 'SUR-005',
            'latitude' => 28.6135,
            'longitude' => 77.2080,
            'land_size' => 6.0,
            'soil_type' => 'Mixed Soil',
            'address' => 'Mysore, Karnataka'
        ]
    ];
    
    foreach ($lands as $land) {
        $checkLand = "SELECT id FROM land_details WHERE survey_number = :survey_number";
        $stmt = $conn->prepare($checkLand);
        $stmt->bindParam(':survey_number', $land['survey_number']);
        $stmt->execute();
        
        if ($stmt->rowCount() == 0) {
            echo "Inserting land: {$land['land_name']}\n";
            $insertLand = "INSERT INTO land_details (owner_id, land_name, survey_number, latitude, longitude, land_size, soil_type, address, status, created_at) 
                           VALUES (:owner_id, :land_name, :survey_number, :latitude, :longitude, :land_size, :soil_type, :address, 'active', NOW())";
            $stmt = $conn->prepare($insertLand);
            $stmt->execute($land);
            echo "Land inserted successfully\n";
        } else {
            echo "Land {$land['land_name']} already exists\n";
        }
    }
    
    // Insert sample agents
    $agents = [
        [
            'name' => 'Ramesh Kumar',
            'email' => 'ramesh@agent.com',
            'password' => '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi',
            'phone' => '9876543211',
            'role' => 'agent',
            'status' => 'approved',
            'latitude' => 28.6150,
            'longitude' => 77.2080,
            'availability' => 1,
            'rating' => 4.5
        ],
        [
            'name' => 'Suresh Patel',
            'email' => 'suresh@agent.com',
            'password' => '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi',
            'phone' => '9876543212',
            'role' => 'agent',
            'status' => 'approved',
            'latitude' => 28.6130,
            'longitude' => 77.2110,
            'availability' => 1,
            'rating' => 4.2
        ],
        [
            'name' => 'Vikram Singh',
            'email' => 'vikram@agent.com',
            'password' => '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi',
            'phone' => '9876543213',
            'role' => 'agent',
            'status' => 'approved',
            'latitude' => 28.6160,
            'longitude' => 77.2070,
            'availability' => 1,
            'rating' => 4.8
        ]
    ];
    
    foreach ($agents as $agent) {
        $checkAgent = "SELECT id FROM users WHERE email = :email";
        $stmt = $conn->prepare($checkAgent);
        $stmt->bindParam(':email', $agent['email']);
        $stmt->execute();
        
        if ($stmt->rowCount() == 0) {
            echo "Inserting agent: {$agent['name']}\n";
            $insertAgent = "INSERT INTO users (name, email, password, phone, role, status, latitude, longitude, availability, rating) 
                            VALUES (:name, :email, :password, :phone, :role, :status, :latitude, :longitude, :availability, :rating)";
            $stmt = $conn->prepare($insertAgent);
            $stmt->execute($agent);
            echo "Agent inserted successfully\n";
        } else {
            echo "Agent {$agent['name']} already exists\n";
        }
    }
    
    echo "\nDatabase updates completed successfully!\n";
    
    // Verify data
    echo "\nVerifying data:\n";
    $countLands = "SELECT COUNT(*) as count FROM land_details WHERE owner_id = 2";
    $stmt = $conn->prepare($countLands);
    $stmt->execute();
    $landCount = $stmt->fetch(PDO::FETCH_ASSOC);
    echo "Total lands for owner ID 2: {$landCount['count']}\n";
    
    $countAgents = "SELECT COUNT(*) as count FROM users WHERE role = 'agent' AND status = 'approved'";
    $stmt = $conn->prepare($countAgents);
    $stmt->execute();
    $agentCount = $stmt->fetch(PDO::FETCH_ASSOC);
    echo "Total approved agents: {$agentCount['count']}\n";
    
} catch(Exception $e) {
    echo "Error: " . $e->getMessage() . "\n";
}
?>
