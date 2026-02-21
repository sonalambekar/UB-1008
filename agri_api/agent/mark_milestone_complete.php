<?php
// Mark Milestone Complete API for Agents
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
if (empty($data->milestone_id)) {
    Response::error('Missing required field: milestone_id');
}

try {
    $database = new Database();
    $conn = $database->getConnection();

    // Verify milestone belongs to agent's assigned session
    $milestoneQuery = "SELECT m.*, s.agent_id FROM milestones m
                       JOIN sessions s ON m.session_id = s.id
                       WHERE m.id = :milestone_id AND s.agent_id = :agent_id";

    $milestoneStmt = $conn->prepare($milestoneQuery);
    $milestoneStmt->bindParam(':milestone_id', $data->milestone_id);
    $milestoneStmt->bindParam(':agent_id', $user['id']);
    $milestoneStmt->execute();

    if ($milestoneStmt->rowCount() === 0) {
        Response::error('Milestone not found or not assigned to you');
    }

    $milestone = $milestoneStmt->fetch(PDO::FETCH_ASSOC);

    if ($milestone['status'] === 'completed') {
        Response::error('Milestone is already completed');
    }

    if ($milestone['status'] === 'approved') {
        Response::error('Milestone is already approved');
    }

    // Check if milestone has at least one log entry
    $logCheckQuery = "SELECT COUNT(*) as log_count FROM milestone_logs WHERE milestone_id = :milestone_id";
    $logCheckStmt = $conn->prepare($logCheckQuery);
    $logCheckStmt->bindParam(':milestone_id', $data->milestone_id);
    $logCheckStmt->execute();
    $logCount = $logCheckStmt->fetch(PDO::FETCH_ASSOC)['log_count'];

    if ($logCount == 0) {
        Response::error('Please upload proof before marking milestone as complete');
    }

    // Update milestone status to completed
    $updateQuery = "UPDATE milestones SET status = 'completed', completed_at = CURRENT_TIMESTAMP WHERE id = :milestone_id";
    $updateStmt = $conn->prepare($updateQuery);
    $updateStmt->bindParam(':milestone_id', $data->milestone_id);

    if ($updateStmt->execute()) {
        Response::success([
            'milestone_id' => intval($data->milestone_id),
            'session_id' => intval($milestone['session_id']),
            'status' => 'completed',
            'completed_at' => date('Y-m-d H:i:s'),
            'next_milestone_id' => null // No longer auto-activating
        ], 'Milestone marked as complete successfully');
    } else {
        Response::error('Failed to mark milestone as complete');
    }

} catch(PDOException $e) {
    Response::error('Database error: ' . $e->getMessage());
}
?>
