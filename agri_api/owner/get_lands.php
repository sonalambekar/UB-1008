<?php
// Get Lands API for Owners
require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../utils/response.php';
require_once __DIR__ . '/../utils/middleware.php';

header('Access-Control-Allow-Methods: GET');

// Authenticate user
$middleware = new Middleware();
$user = $middleware->authenticate();
$middleware->requireRole($user, 'owner');

error_log("GET LANDS: Authenticated user ID: " . $user['id']);
error_log("GET LANDS: Full user data: " . json_encode($user));

try {
    $database = new Database();
    $conn = $database->getConnection();

    error_log("GET LANDS: Database connection successful");

    // First check if land_details table exists and has the right structure
    $tableCheck = "DESCRIBE land_details";
    $tableStmt = $conn->prepare($tableCheck);
    $tableStmt->execute();
    $tableStructure = $tableStmt->fetchAll(PDO::FETCH_ASSOC);
    
    error_log("GET LANDS: land_details table structure: " . json_encode($tableStructure));

    // Check if survey_number column exists
    $surveyColumnExists = false;
    foreach ($tableStructure as $column) {
        if ($column['Field'] === 'survey_number') {
            $surveyColumnExists = true;
            break;
        }
    }
    
    error_log("GET LANDS: survey_number column exists: " . ($surveyColumnExists ? 'YES' : 'NO'));

    // Get lands for authenticated owner - try both with and without survey_number
    if ($surveyColumnExists) {
        $query = "SELECT id, land_name, survey_number, latitude, longitude, land_size, soil_type, address, status, created_at 
                  FROM land_details 
                  WHERE owner_id = :owner_id 
                  ORDER BY created_at DESC";
        error_log("GET LANDS: Using query with survey_number column");
    } else {
        $query = "SELECT id, land_name, latitude, longitude, land_size, soil_type, address, status, created_at 
                  FROM land_details 
                  WHERE owner_id = :owner_id 
                  ORDER BY created_at DESC";
        error_log("GET LANDS: Using query without survey_number column");
    }
    
    error_log("GET LANDS: Query: " . $query);
    error_log("GET LANDS: Owner ID: " . $user['id']);
    
    $stmt = $conn->prepare($query);
    $stmt->bindParam(':owner_id', $user['id']);
    $stmt->execute();
    
    $lands = $stmt->fetchAll(PDO::FETCH_ASSOC);
    
    error_log("GET LANDS: Found " . count($lands) . " lands");
    error_log("GET LANDS: Lands data: " . json_encode($lands));
    
    // If no lands found, try to get any land to see if table has data
    if (empty($lands)) {
        $anyLandQuery = "SELECT COUNT(*) as total FROM land_details";
        $anyLandStmt = $conn->prepare($anyLandQuery);
        $anyLandStmt->execute();
        $totalResult = $anyLandStmt->fetch(PDO::FETCH_ASSOC);
        
        error_log("GET LANDS: Total lands in database: " . $totalResult['total']);
    }
    
    Response::success([
        'lands' => $lands,
        'total_lands' => count($lands),
        'survey_column_exists' => $surveyColumnExists,
        'debug_info' => [
            'user_id' => $user['id'],
            'query_used' => $query,
            'table_structure' => $tableStructure
        ]
    ], 'Lands retrieved successfully');

} catch(PDOException $e) {
    error_log("GET LANDS: Database error: " . $e->getMessage());
    error_log("GET LANDS: Exception trace: " . $e->getTraceAsString());
    Response::error('Database error: ' . $e->getMessage());
}
?>
