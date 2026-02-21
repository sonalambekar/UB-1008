<?php
// Registration API
require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../utils/response.php';

header('Access-Control-Allow-Methods: POST');

// Get posted data
$data = json_decode(file_get_contents('php://input'));

// Validate required fields
if (
    empty($data->name) ||
    empty($data->email) ||
    empty($data->password) ||
    empty($data->phone) ||
    empty($data->role)
) {
    Response::error('Missing required fields: name, email, password, phone, role');
}

// Validate role
if (!in_array($data->role, ['owner', 'agent'])) {
    Response::error('Invalid role. Must be owner or agent');
}

// Validate email format
if (!filter_var($data->email, FILTER_VALIDATE_EMAIL)) {
    Response::error('Invalid email format');
}

// Validate phone
if (!preg_match('/^[0-9]{10,15}$/', $data->phone)) {
    Response::error('Invalid phone number');
}

// Validate password length
if (strlen($data->password) < 6) {
    Response::error('Password must be at least 6 characters');
}

try {
    $database = new Database();
    $conn = $database->getConnection();

    // Check if email already exists
    $checkQuery = "SELECT id FROM users WHERE email = :email";
    $checkStmt = $conn->prepare($checkQuery);
    $checkStmt->bindParam(':email', $data->email);
    $checkStmt->execute();

    if ($checkStmt->rowCount() > 0) {
        Response::error('Email already exists');
    }

    // Hash password
    $hashedPassword = password_hash($data->password, PASSWORD_DEFAULT);

    // Insert new user
    $query = "INSERT INTO users (name, email, password, phone, role, status";
    $values = "VALUES (:name, :email, :password, :phone, :role, 'pending'";
    
    // Add location data if provided
    if (!empty($data->latitude) && !empty($data->longitude)) {
        $query .= ", latitude, longitude";
        $values .= ", :latitude, :longitude";
    }
    
    $query .= ") " . $values . ")";

    $stmt = $conn->prepare($query);
    $stmt->bindParam(':name', $data->name);
    $stmt->bindParam(':email', $data->email);
    $stmt->bindParam(':password', $hashedPassword);
    $stmt->bindParam(':phone', $data->phone);
    $stmt->bindParam(':role', $data->role);

    if (!empty($data->latitude) && !empty($data->longitude)) {
        $stmt->bindParam(':latitude', $data->latitude);
        $stmt->bindParam(':longitude', $data->longitude);
    }

    if ($stmt->execute()) {
        $userId = $conn->lastInsertId();
        
        Response::success([
            'user_id' => $userId,
            'name' => $data->name,
            'email' => $data->email,
            'role' => $data->role,
            'status' => 'pending'
        ], 'Registration successful. Please wait for admin approval.');
    } else {
        Response::error('Registration failed');
    }

} catch(PDOException $e) {
    Response::error('Database error: ' . $e->getMessage());
}
?>
