<?php
// Test Dashboard Data API
require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../utils/response.php';
require_once __DIR__ . '/../utils/middleware.php';

header('Access-Control-Allow-Methods: GET');

// Authenticate user
$middleware = new Middleware();
$user = $middleware->authenticate();
$middleware->requireRole($user, 'owner');

error_log("TEST DASHBOARD: Authenticated user: " . json_encode($user));

try {
    $database = new Database();
    $conn = $database->getConnection();
    
    error_log("TEST DASHBOARD: Database connected successfully");

    // Test 1: Check if land_details table exists and has data
    $landTestQuery = "SELECT COUNT(*) as land_count FROM land_details WHERE owner_id = :owner_id";
    $landStmt = $conn->prepare($landTestQuery);
    $landStmt->bindParam(':owner_id', $user['id']);
    $landStmt->execute();
    $landResult = $landStmt->fetch(PDO::FETCH_ASSOC);
    
    error_log("TEST DASHBOARD: Land count for user {$user['id']}: " . $landResult['land_count']);

    // Test 2: Check if users table has agents with addresses
    $agentTestQuery = "SELECT COUNT(*) as agent_count FROM users WHERE role = 'agent' AND status = 'approved' AND availability = TRUE";
    $agentStmt = $conn->prepare($agentTestQuery);
    $agentStmt->execute();
    $agentResult = $agentStmt->fetch(PDO::FETCH_ASSOC);
    
    error_log("TEST DASHBOARD: Available agent count: " . $agentResult['agent_count']);

    // Test 3: Check if address column exists in users table
    $columnQuery = "SHOW COLUMNS FROM users LIKE 'address'";
    $columnStmt = $conn->prepare($columnQuery);
    $columnStmt->execute();
    $columns = $columnStmt->fetchAll(PDO::FETCH_ASSOC);
    
    $addressColumnExists = false;
    foreach ($columns as $column) {
        if ($column['Field'] === 'address') {
            $addressColumnExists = true;
            break;
        }
    }
    
    error_log("TEST DASHBOARD: Address column exists: " . ($addressColumnExists ? 'YES' : 'NO'));
    error_log("TEST DASHBOARD: Columns in users table: " . json_encode($columns));

    // Test 4: Get sample land data
    $sampleLandQuery = "SELECT * FROM land_details WHERE owner_id = :owner_id LIMIT 1";
    $sampleLandStmt = $conn->prepare($sampleLandQuery);
    $sampleLandStmt->bindParam(':owner_id', $user['id']);
    $sampleLandStmt->execute();
    $sampleLand = $sampleLandStmt->fetch(PDO::FETCH_ASSOC);
    
    error_log("TEST DASHBOARD: Sample land data: " . json_encode($sampleLand));

    // Test 5: Get sample agent data
    $sampleAgentQuery = "SELECT * FROM users WHERE role = 'agent' AND status = 'approved' LIMIT 1";
    $sampleAgentStmt = $conn->prepare($sampleAgentQuery);
    $sampleAgentStmt->execute();
    $sampleAgent = $sampleAgentStmt->fetch(PDO::FETCH_ASSOC);
    
    error_log("TEST DASHBOARD: Sample agent data: " . json_encode($sampleAgent));

    Response::success([
        'user_info' => $user,
        'land_count' => intval($landResult['land_count']),
        'agent_count' => intval($agentResult['agent_count']),
        'address_column_exists' => $addressColumnExists,
        'sample_land' => $sampleLand,
        'sample_agent' => $sampleAgent,
        'database_columns' => $columns
    ], 'Dashboard test completed successfully');

} catch(PDOException $e) {
    error_log("TEST DASHBOARD: Database error: " . $e->getMessage());
    Response::error('Database error: ' . $e->getMessage());
}
?>
