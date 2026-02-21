<?php
// Get Available Agents API for Owners
require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../utils/response.php';
require_once __DIR__ . '/../utils/middleware.php';

header('Access-Control-Allow-Methods: GET');

// Authenticate user
$middleware = new Middleware();
$user = $middleware->authenticate();
$middleware->requireRole($user, 'owner');

try {
    $database = new Database();
    $conn = $database->getConnection();

    // Get all available agents (regardless of approval status, so owners can assign any registered agent)
    $query = "SELECT 
                id, name, email, phone, latitude, longitude, rating, availability, status
              FROM users 
              WHERE role = 'agent' 
              AND availability = TRUE
              ORDER BY rating DESC, name ASC";

    $stmt = $conn->prepare($query);
    $stmt->execute();

    $agents = [];
    while ($row = $stmt->fetch(PDO::FETCH_ASSOC)) {
        $agents[] = [
            'id' => $row['id'],
            'name' => $row['name'],
            'email' => $row['email'],
            'phone' => $row['phone'],
            'rating' => floatval($row['rating']),
            'availability' => boolval($row['availability']),
            'location' => [
                'latitude' => $row['latitude'] ? floatval($row['latitude']) : null,
                'longitude' => $row['longitude'] ? floatval($row['longitude']) : null
            ]
        ];
    }

    Response::success([
        'agents' => $agents,
        'total_agents' => count($agents)
    ], 'Available agents retrieved successfully');

} catch(PDOException $e) {
    Response::error('Database error: ' . $e->getMessage());
}
?>
