<?php
// Check Data API for debugging
require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../utils/response.php';
require_once __DIR__ . '/../utils/middleware.php';

header('Access-Control-Allow-Methods: GET');

// Authenticate user
$middleware = new Middleware();
$user = $middleware->authenticate();
$middleware->requireRole($user, 'owner');

error_log("CHECK DATA: Authenticated user: " . json_encode($user));

try {
    $database = new Database();
    $conn = $database->getConnection();

    error_log("CHECK DATA: Database connection successful");

    // Check all users
    $usersQuery = "SELECT id, name, email, role, status, address FROM users ORDER BY id";
    $usersStmt = $conn->prepare($usersQuery);
    $usersStmt->execute();
    $allUsers = $usersStmt->fetchAll(PDO::FETCH_ASSOC);
    
    error_log("CHECK DATA: All users in database: " . json_encode($allUsers));

    // Check all lands
    $landsQuery = "SELECT id, owner_id, land_name, survey_number, address FROM land_details ORDER BY id";
    $landsStmt = $conn->prepare($landsQuery);
    $landsStmt->execute();
    $allLands = $landsStmt->fetchAll(PDO::FETCH_ASSOC);
    
    error_log("CHECK DATA: All lands in database: " . json_encode($allLands));

    // Check lands for this specific user
    $userLandsQuery = "SELECT * FROM land_details WHERE owner_id = :owner_id";
    $userLandsStmt = $conn->prepare($userLandsQuery);
    $userLandsStmt->bindParam(':owner_id', $user['id']);
    $userLandsStmt->execute();
    $userLands = $userLandsStmt->fetchAll(PDO::FETCH_ASSOC);
    
    error_log("CHECK DATA: Lands for user {$user['id']}: " . json_encode($userLands));

    // Check agents
    $agentsQuery = "SELECT id, name, email, address, availability, rating FROM users WHERE role = 'agent' AND status = 'approved'";
    $agentsStmt = $conn->prepare($agentsQuery);
    $agentsStmt->execute();
    $allAgents = $agentsStmt->fetchAll(PDO::FETCH_ASSOC);
    
    error_log("CHECK DATA: All agents in database: " . json_encode($allAgents));

    Response::success([
        'authenticated_user' => $user,
        'all_users_count' => count($allUsers),
        'all_lands_count' => count($allLands),
        'user_lands_count' => count($userLands),
        'all_agents_count' => count($allAgents),
        'data_summary' => [
            'users_table_has_data' => count($allUsers) > 0,
            'lands_table_has_data' => count($allLands) > 0,
            'user_has_lands' => count($userLands) > 0,
            'agents_available' => count($allAgents) > 0,
            'user_id_in_lands' => array_column($userLands, 'owner_id'),
            'unique_owners_in_lands' => array_unique(array_column($allLands, 'owner_id'))
        ]
    ], 'Data check completed successfully');

} catch(PDOException $e) {
    error_log("CHECK DATA: Database error: " . $e->getMessage());
    Response::error('Database error: ' . $e->getMessage());
}
?>
