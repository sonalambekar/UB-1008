<?php
// Accept Session API for Agents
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

// Validate required fields
if (empty($data->session_id)) {
    Response::error('Missing required field: session_id');
}

try {
    $database = new Database();
    $conn = $database->getConnection();

    // Verify session is assigned to this agent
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
        Response::error('Session cannot be accepted. Current status: ' . $session['status']);
    }

    // Update session status to ongoing
    $updateQuery = "UPDATE sessions SET status = 'ongoing', started_at = CURRENT_TIMESTAMP WHERE id = :session_id";
    $updateStmt = $conn->prepare($updateQuery);
    $updateStmt->bindParam(':session_id', $data->session_id);

    if ($updateStmt->execute()) {
        // Update agent availability to false
        $updateAgentQuery = "UPDATE users SET availability = FALSE WHERE id = :agent_id";
        $updateAgentStmt = $conn->prepare($updateAgentQuery);
        $updateAgentStmt->bindParam(':agent_id', $user['id']);
        $updateAgentStmt->execute();

        Response::success([
            'session_id' => intval($data->session_id),
            'status' => 'ongoing',
            'started_at' => date('Y-m-d H:i:s')
        ], 'Session accepted successfully. You are now marked as unavailable.');
    } else {
        Response::error('Failed to accept session');
    }

} catch(PDOException $e) {
    Response::error('Database error: ' . $e->getMessage());
}
?>
