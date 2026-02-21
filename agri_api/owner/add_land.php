<?php
// Add Land API for Owners
require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../utils/response.php';
require_once __DIR__ . '/../utils/middleware.php';

header('Access-Control-Allow-Methods: POST');

// Debug: Log start of API
error_log("ADD LAND API: Starting request");

// Authenticate user
$middleware = new Middleware();
$user = $middleware->authenticate();
$middleware->requireRole($user, 'owner');

// Debug: Log authenticated user
error_log("ADD LAND API: Authenticated user ID: " . $user['id']);

// Get posted data
$data = json_decode(file_get_contents('php://input'));

// Debug: Log received data
error_log("ADD LAND API: Received data: " . json_encode($data));

// Validate required fields
if (
    empty($data->land_name) ||
    empty($data->survey_number) ||
    empty($data->land_size) ||
    empty($data->soil_type) ||
    empty($data->address) ||
    empty($data->owner_id)
) {
    error_log("ADD LAND API: Validation failed - missing fields");
    error_log("ADD LAND API: land_name: " . (empty($data->land_name) ? 'EMPTY' : 'OK'));
    error_log("ADD LAND API: survey_number: " . (empty($data->survey_number) ? 'EMPTY' : 'OK'));
    error_log("ADD LAND API: land_size: " . (empty($data->land_size) ? 'EMPTY' : 'OK'));
    error_log("ADD LAND API: soil_type: " . (empty($data->soil_type) ? 'EMPTY' : 'OK'));
    error_log("ADD LAND API: address: " . (empty($data->address) ? 'EMPTY' : 'OK'));
    error_log("ADD LAND API: owner_id: " . (empty($data->owner_id) ? 'EMPTY' : 'OK'));
    
    Response::error('Missing required fields: land_name, survey_number, land_size, soil_type, address, owner_id');
}

try {
    error_log("ADD LAND API: Connecting to database");
    $database = new Database();
    $conn = $database->getConnection();
    
    if (!$conn) {
        error_log("ADD LAND API: Database connection failed");
        Response::error('Database connection failed');
    }
    
    error_log("ADD LAND API: Database connected successfully");

    // Check if survey number already exists
    error_log("ADD LAND API: Checking for existing survey number: " . $data->survey_number);
    $checkQuery = "SELECT id FROM land_details WHERE survey_number = :survey_number";
    $checkStmt = $conn->prepare($checkQuery);
    $checkStmt->bindParam(':survey_number', $data->survey_number);
    $checkStmt->execute();
    
    if ($checkStmt->rowCount() > 0) {
        error_log("ADD LAND API: Survey number already exists: " . $data->survey_number);
        Response::error('Survey number already exists');
    }
    
    error_log("ADD LAND API: Survey number is unique");

    // Insert land details
    $query = "INSERT INTO land_details (owner_id, land_name, survey_number, land_size, soil_type, address) 
              VALUES (:owner_id, :land_name, :survey_number, :land_size, :soil_type, :address)";
    
    error_log("ADD LAND API: Preparing query: " . $query);
    error_log("ADD LAND API: Parameters - owner_id: " . $data->owner_id . ", land_name: " . $data->land_name . ", survey_number: " . $data->survey_number . ", land_size: " . $data->land_size . ", soil_type: " . $data->soil_type . ", address: " . $data->address);

    $stmt = $conn->prepare($query);
    $stmt->bindParam(':owner_id', $data->owner_id);
    $stmt->bindParam(':land_name', $data->land_name);
    $stmt->bindParam(':survey_number', $data->survey_number);
    $stmt->bindParam(':land_size', $data->land_size);
    $stmt->bindParam(':soil_type', $data->soil_type);
    $stmt->bindParam(':address', $data->address);

    error_log("ADD LAND API: Executing insert query");
    
    if ($stmt->execute()) {
        $landId = $conn->lastInsertId();
        error_log("ADD LAND API: Land inserted successfully with ID: " . $landId);
        
        Response::success([
            'land_id' => $landId,
            'land_name' => $data->land_name,
            'survey_number' => $data->survey_number,
            'land_size' => $data->land_size,
            'soil_type' => $data->soil_type,
            'address' => $data->address
        ], 'Land added successfully');
    } else {
        error_log("ADD LAND API: Insert failed - PDO error info: " . print_r($stmt->errorInfo(), true));
        Response::error('Failed to add land');
    }

} catch(PDOException $e) {
    error_log("ADD LAND API: PDO Exception: " . $e->getMessage());
    error_log("ADD LAND API: Exception trace: " . $e->getTraceAsString());
    Response::error('Database error: ' . $e->getMessage());
} catch(Exception $e) {
    error_log("ADD LAND API: General Exception: " . $e->getMessage());
    error_log("ADD LAND API: Exception trace: " . $e->getTraceAsString());
    Response::error('General error: ' . $e->getMessage());
}
?>
