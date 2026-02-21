<?php
// Fix Database Schema Script
require_once 'config/database.php';

header('Content-Type: text/plain');

try {
    $database = new Database();
    $conn = $database->getConnection();
    
    if (!$conn) {
        throw new Exception("Database connection failed");
    }
    
    echo "Connected to database successfully.\n\n";
    
    // 1. Update sessions table
    echo "Checking 'sessions' table...\n";
    $sessionsColumns = [
        'budget_min' => "ALTER TABLE sessions ADD COLUMN budget_min DECIMAL(10, 2) NULL AFTER budget",
        'budget_max' => "ALTER TABLE sessions ADD COLUMN budget_max DECIMAL(10, 2) NULL AFTER budget_min",
        'payment_type' => "ALTER TABLE sessions ADD COLUMN payment_type ENUM('fixed', 'milestone') DEFAULT 'fixed' AFTER budget_max"
    ];
    
    foreach ($sessionsColumns as $col => $sql) {
        $check = $conn->query("SHOW COLUMNS FROM sessions LIKE '$col'");
        if ($check->rowCount() == 0) {
            echo "Adding '$col' to sessions...\n";
            $conn->exec($sql);
            echo "Done.\n";
        } else {
            echo "'$col' already exists in sessions.\n";
        }
    }
    
    // 2. Update milestones table
    echo "\nChecking 'milestones' table...\n";
    $milestonesColumns = [
        'agent_planned_description' => "ALTER TABLE milestones ADD COLUMN agent_planned_description TEXT NULL AFTER payment_amount",
        'agent_planned_cost' => "ALTER TABLE milestones ADD COLUMN agent_planned_cost DECIMAL(10, 2) NULL AFTER agent_planned_description",
        'owner_remarks' => "ALTER TABLE milestones ADD COLUMN owner_remarks TEXT NULL AFTER agent_planned_cost"
    ];
    
    foreach ($milestonesColumns as $col => $sql) {
        $check = $conn->query("SHOW COLUMNS FROM milestones LIKE '$col'");
        if ($check->rowCount() == 0) {
            echo "Adding '$col' to milestones...\n";
            $conn->exec($sql);
            echo "Done.\n";
        } else {
            echo "'$col' already exists in milestones.\n";
        }
    }
    
    echo "\nDatabase schema fix completed successfully!";
    
} catch(Exception $e) {
    echo "\nError: " . $e->getMessage();
}
?>
