<?php
// Start Milestone API for Agents (Detailed Planning)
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
if (empty($data->milestone_id) || empty($data->planned_description) || empty($data->planned_cost)) {
    Response::error('Missing required fields: milestone_id, planned_description, or planned_cost');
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

    if ($milestone['status'] !== 'pending') {
        Response::error('Milestone is already ' . $milestone['status']);
    }

    // Update milestone with planned tasks and cost, change status to in_progress
    $updateQuery = "UPDATE milestones 
                   SET status = 'in_progress', 
                       agent_planned_description = :planned_description, 
                       agent_planned_cost = :planned_cost 
                   WHERE id = :milestone_id";
    
    $updateStmt = $conn->prepare($updateQuery);
    $updateStmt->bindParam(':planned_description', $data->planned_description);
    $updateStmt->bindParam(':planned_cost', $data->planned_cost);
    $updateStmt->bindParam(':milestone_id', $data->milestone_id);

    if ($updateStmt->execute()) {
        Response::success([
            'milestone_id' => intval($data->milestone_id),
            'status' => 'in_progress',
            'agent_planned_description' => $data->planned_description,
            'agent_planned_cost' => floatval($data->planned_cost)
        ], 'Milestone started successfully (Ongoing)');
    } else {
        Response::error('Failed to start milestone');
    }

} catch(PDOException $e) {
    Response::error('Database error: ' . $e->getMessage());
}
?>
