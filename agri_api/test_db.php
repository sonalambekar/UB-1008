<?php
// Test database connection and check users
require_once 'config/database.php';

try {
    $database = new Database();
    $conn = $database->getConnection();
    
    if (!$conn) {
        echo "Database connection failed\n";
        exit;
    }
    
    echo "Database connected successfully\n";
    
    // Check all users
    $query = "SELECT id, name, email, role, status FROM users ORDER BY id";
    $stmt = $conn->prepare($query);
    $stmt->execute();
    
    $users = $stmt->fetchAll(PDO::FETCH_ASSOC);
    
    echo "\nUsers in database:\n";
    echo "ID\tName\t\tEmail\t\t\tRole\tStatus\n";
    echo "------------------------------------------------\n";
    
    foreach ($users as $user) {
        echo "{$user['id']}\t{$user['name']}\t\t{$user['email']}\t{$user['role']}\t{$user['status']}\n";
    }
    
    // Check lands
    $query = "SELECT id, land_name, owner_id, latitude, longitude FROM land_details";
    $stmt = $conn->prepare($query);
    $stmt->execute();
    
    $lands = $stmt->fetchAll(PDO::FETCH_ASSOC);
    
    echo "\nLands in database:\n";
    echo "ID\tLand Name\t\tOwner ID\tLatitude\tLongitude\n";
    echo "--------------------------------------------------------\n";
    
    foreach ($lands as $land) {
        echo "{$land['id']}\t{$land['land_name']}\t\t{$land['owner_id']}\t{$land['latitude']}\t{$land['longitude']}\n";
    }
    
} catch(Exception $e) {
    echo "Error: " . $e->getMessage() . "\n";
}
?>
