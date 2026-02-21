<?php
// Get Pending Users API for Admin
require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../utils/response.php';
require_once __DIR__ . '/../utils/middleware.php';

header('Access-Control-Allow-Methods: GET');

// Authenticate user
$middleware = new Middleware();
$user = $middleware->authenticate();
$middleware->requireRole($user, 'admin');

// Get query parameters
$role = isset($_GET['role']) ? $_GET['role'] : 'all';
$status = isset($_GET['status']) ? $_GET['status'] : 'pending';

try {
    $database = new Database();
    $conn = $database->getConnection();

    // Build query based on filters
    $whereClause = "WHERE 1=1";
    if ($role !== 'all') {
        $whereClause .= " AND role = :role";
    }
    if ($status !== 'all') {
        $whereClause .= " AND status = :status";
    }

    $query = "SELECT id, name, email, phone, role, status, latitude, longitude, availability, rating, created_at
              FROM users 
              $whereClause
              ORDER BY created_at DESC";

    $stmt = $conn->prepare($query);
    
    if ($role !== 'all') {
        $stmt->bindParam(':role', $role);
    }
    if ($status !== 'all') {
        $stmt->bindParam(':status', $status);
    }
    
    $stmt->execute();

    $users = [];
    while ($row = $stmt->fetch(PDO::FETCH_ASSOC)) {
        $users[] = [
            'id' => intval($row['id']),
            'name' => $row['name'],
            'email' => $row['email'],
            'phone' => $row['phone'],
            'role' => $row['role'],
            'status' => $row['status'],
            'latitude' => $row['latitude'] ? floatval($row['latitude']) : null,
            'longitude' => $row['longitude'] ? floatval($row['longitude']) : null,
            'availability' => (bool)$row['availability'],
            'rating' => floatval($row['rating']),
            'created_at' => $row['created_at']
        ];
    }

    Response::success([
        'users' => $users,
        'total_users' => count($users),
        'filters' => [
            'role' => $role,
            'status' => $status
        ]
    ], 'Users retrieved successfully');

} catch(PDOException $e) {
    Response::error('Database error: ' . $e->getMessage());
}
?>
