<?php
// Reject Session API for Agents
require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../utils/response.php';
require_once __DIR__ . '/../utils/middleware.php';

header('Access-Control-Allow-Methods: POST');

// Authenticate user
$middleware = new Middleware();
$user = $middleware->authenticate();
$middleware->requireRole($user, 'agent');

// Get posted data
$data = json_decode(file_get_contents('php://input'));

if (empty($data->session_id)) {
    Response::error('Missing required field: session_id');
}

try {
    $database = new Database();
    $conn = $database->getConnection();

    // Verify session is assigned to this agent and is in 'assigned' state
    $sessionQuery = "SELECT id, status FROM sessions WHERE id = :session_id AND agent_id = :agent_id";
    $sessionStmt = $conn->prepare($sessionQuery);
    $sessionStmt->bindParam(':session_id', $data->session_id);
    $sessionStmt->bindParam(':agent_id', $user['id']);
    $sessionStmt->execute();

    if ($sessionStmt->rowCount() === 0) {
        Response::error('Session not found or not assigned to you');
    }

    $session = $sessionStmt->fetch(PDO::FETCH_ASSOC);

    if ($session['status'] !== 'assigned') {
        Response::error('Session cannot be rejected. Current status: ' . $session['status']);
    }

    // Reset session back to 'pending' and clear agent_id so owner can re-assign
    $updateQuery = "UPDATE sessions SET status = 'pending', agent_id = NULL, assigned_at = NULL WHERE id = :session_id";
    $updateStmt = $conn->prepare($updateQuery);
    $updateStmt->bindParam(':session_id', $data->session_id);

    if ($updateStmt->execute()) {
        Response::success([
            'session_id' => intval($data->session_id),
            'status' => 'pending'
        ], 'Session rejected. It has been returned to the owner for re-assignment.');
    } else {
        Response::error('Failed to reject session');
    }

} catch(PDOException $e) {
    Response::error('Database error: ' . $e->getMessage());
}
?>
