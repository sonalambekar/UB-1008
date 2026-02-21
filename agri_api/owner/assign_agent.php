<?php
// Assign Agent to Session API for Owners
require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../utils/response.php';
require_once __DIR__ . '/../utils/middleware.php';

header('Access-Control-Allow-Methods: POST');

// Authenticate user
$middleware = new Middleware();
$user = $middleware->authenticate();
$middleware->requireRole($user, 'owner');

// Get posted data
$data = json_decode(file_get_contents('php://input'));

// Validate required fields
if (empty($data->session_id) || empty($data->agent_id)) {
    Response::error('Missing required fields: session_id, agent_id');
}

try {
    $database = new Database();
    $conn = $database->getConnection();

    // Verify session ownership and status
    $sessionQuery = "SELECT id, status FROM sessions WHERE id = :session_id AND owner_id = :owner_id";
    $sessionStmt = $conn->prepare($sessionQuery);
    $sessionStmt->bindParam(':session_id', $data->session_id);
    $sessionStmt->bindParam(':owner_id', $user['id']);
    $sessionStmt->execute();

    if ($sessionStmt->rowCount() === 0) {
        Response::error('Session not found or you do not own this session');
    }

    $session = $sessionStmt->fetch(PDO::FETCH_ASSOC);
    
    if ($session['status'] !== 'pending') {
        Response::error('Session cannot be assigned. Current status: ' . $session['status']);
    }

    // Verify agent exists and is available
    $agentQuery = "SELECT id, name, availability FROM users WHERE id = :agent_id AND role = 'agent'";
    $agentStmt = $conn->prepare($agentQuery);
    $agentStmt->bindParam(':agent_id', $data->agent_id);
    $agentStmt->execute();

    if ($agentStmt->rowCount() === 0) {
        Response::error('Agent not found');
    }

    $agent = $agentStmt->fetch(PDO::FETCH_ASSOC);
    
    if (!$agent['availability']) {
        Response::error('Agent is not available for assignment');
    }

    // Update session with agent assignment
    $updateQuery = "UPDATE sessions SET agent_id = :agent_id, status = 'assigned', assigned_at = CURRENT_TIMESTAMP WHERE id = :session_id";
    $updateStmt = $conn->prepare($updateQuery);
    $updateStmt->bindParam(':agent_id', $data->agent_id);
    $updateStmt->bindParam(':session_id', $data->session_id);

    if ($updateStmt->execute()) {
        Response::success([
            'session_id' => intval($data->session_id),
            'agent_id' => intval($data->agent_id),
            'agent_name' => $agent['name'],
            'status' => 'assigned',
            'assigned_at' => date('Y-m-d H:i:s')
        ], 'Agent assigned to session successfully');
    } else {
        Response::error('Failed to assign agent to session');
    }

} catch(PDOException $e) {
    Response::error('Database error: ' . $e->getMessage());
}
?>
