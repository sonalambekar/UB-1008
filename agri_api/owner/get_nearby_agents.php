<?php
// Get Nearby Agents API for Owners
require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../utils/response.php';
require_once __DIR__ . '/../utils/middleware.php';

header('Access-Control-Allow-Methods: GET');

// Authenticate user
$middleware = new Middleware();
$user = $middleware->authenticate();
$middleware->requireRole($user, 'owner');

// Get query parameters
$landId = isset($_GET['land_id']) ? $_GET['land_id'] : null;
$radiusKm = isset($_GET['radius']) ? floatval($_GET['radius']) : 50; // Default 50km radius

if (empty($landId)) {
    Response::error('Missing required parameter: land_id');
}

try {
    $database = new Database();
    $conn = $database->getConnection();

    // Get land coordinates
    $landQuery = "SELECT latitude, longitude FROM land_details WHERE id = :land_id AND owner_id = :owner_id";
    $landStmt = $conn->prepare($landQuery);
    $landStmt->bindParam(':land_id', $landId);
    $landStmt->bindParam(':owner_id', $user['id']);
    $landStmt->execute();

    if ($landStmt->rowCount() === 0) {
        Response::error('Land not found or you do not own this land');
    }

    $land = $landStmt->fetch(PDO::FETCH_ASSOC);
    $landLat = $land['latitude'];
    $landLng = $land['longitude'];

    // Find nearby agents using Haversine formula
    $query = "SELECT 
                id, name, email, phone, latitude, longitude, rating,
                (6371 * acos(cos(radians(:land_lat)) * cos(radians(latitude)) * 
                cos(radians(longitude) - radians(:land_lng)) + sin(radians(:land_lat)) * 
                sin(radians(latitude)))) AS distance_km
              FROM users 
              WHERE role = 'agent' 
              AND status = 'approved' 
              AND availability = TRUE
              AND latitude IS NOT NULL 
              AND longitude IS NOT NULL
              HAVING distance_km <= :radius
              ORDER BY distance_km ASC, rating DESC";

    $stmt = $conn->prepare($query);
    $stmt->bindParam(':land_lat', $landLat);
    $stmt->bindParam(':land_lng', $landLng);
    $stmt->bindParam(':radius', $radiusKm);
    $stmt->execute();

    $agents = [];
    while ($row = $stmt->fetch(PDO::FETCH_ASSOC)) {
        $agents[] = [
            'id' => $row['id'],
            'name' => $row['name'],
            'email' => $row['email'],
            'phone' => $row['phone'],
            'rating' => floatval($row['rating']),
            'distance_km' => round(floatval($row['distance_km']), 2),
            'location' => [
                'latitude' => floatval($row['latitude']),
                'longitude' => floatval($row['longitude'])
            ]
        ];
    }

    Response::success([
        'land_location' => [
            'latitude' => floatval($landLat),
            'longitude' => floatval($landLng)
        ],
        'search_radius_km' => $radiusKm,
        'agents_found' => count($agents),
        'agents' => $agents
    ], 'Nearby agents retrieved successfully');

} catch(PDOException $e) {
    Response::error('Database error: ' . $e->getMessage());
}
?>
