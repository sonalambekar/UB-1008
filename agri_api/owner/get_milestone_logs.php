<?php
// Get Milestone Logs API for Owners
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
$milestoneId = isset($_GET['milestone_id']) ? $_GET['milestone_id'] : null;

if (empty($milestoneId)) {
    Response::error('Missing required parameter: milestone_id');
}

try {
    $database = new Database();
    $conn = $database->getConnection();

    // Verify milestone belongs to owner's session
    $verifyQuery = "SELECT m.id FROM milestones m 
                   JOIN sessions s ON m.session_id = s.id 
                   WHERE m.id = :milestone_id AND s.owner_id = :owner_id";

    $verifyStmt = $conn->prepare($verifyQuery);
    $verifyStmt->bindParam(':milestone_id', $milestoneId);
    $verifyStmt->bindParam(':owner_id', $user['id']);
    $verifyStmt->execute();

    if ($verifyStmt->rowCount() === 0) {
        Response::error('Milestone not found or you do not have access to it');
    }

    // Get milestone logs with agent info
    $logsQuery = "SELECT ml.*, u.name as agent_name, u.phone as agent_phone
                  FROM milestone_logs ml
                  LEFT JOIN users u ON ml.agent_id = u.id
                  WHERE ml.milestone_id = :milestone_id
                  ORDER BY ml.timestamp DESC";

    $logsStmt = $conn->prepare($logsQuery);
    $logsStmt->bindParam(':milestone_id', $milestoneId);
    $logsStmt->execute();

    $logs = [];
    while ($log = $logsStmt->fetch(PDO::FETCH_ASSOC)) {
        $logs[] = [
            'id' => intval($log['id']),
            'agent_id' => intval($log['agent_id']),
            'agent_name' => $log['agent_name'],
            'agent_phone' => $log['agent_phone'],
            'proof_image' => $log['proof_image'],
            'notes' => $log['notes'],
            'latitude' => $log['latitude'] ? floatval($log['latitude']) : null,
            'longitude' => $log['longitude'] ? floatval($log['longitude']) : null,
            'timestamp' => $log['timestamp']
        ];
    }

    Response::success([
        'milestone_id' => intval($milestoneId),
        'logs' => $logs,
        'total_logs' => count($logs)
    ], 'Milestone logs retrieved successfully');

} catch(PDOException $e) {
    Response::error('Database error: ' . $e->getMessage());
}
?>
