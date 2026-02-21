<?php
// Reject Milestone API for Owners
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
if (empty($data->milestone_id) || empty($data->remarks)) {
    Response::error('Missing required fields: milestone_id, remarks');
}

try {
    $database = new Database();
    $conn = $database->getConnection();

    // Get milestone details with session verification
    $milestoneQuery = "SELECT m.*, s.owner_id FROM milestones m
                      JOIN sessions s ON m.session_id = s.id
                      WHERE m.id = :milestone_id AND s.owner_id = :owner_id";

    $milestoneStmt = $conn->prepare($milestoneQuery);
    $milestoneStmt->bindParam(':milestone_id', $data->milestone_id);
    $milestoneStmt->bindParam(':owner_id', $user['id']);
    $milestoneStmt->execute();

    if ($milestoneStmt->rowCount() === 0) {
        Response::error('Milestone not found or you do not own this session');
    }

    $milestone = $milestoneStmt->fetch(PDO::FETCH_ASSOC);

    if ($milestone['status'] !== 'completed') {
        Response::error('Only completed milestones waiting for approval can be rejected');
    }

    // Update milestone status back to in_progress and add remarks
    $updateQuery = "UPDATE milestones 
                   SET status = 'in_progress', 
                       owner_remarks = :remarks,
                       completed_at = NULL 
                   WHERE id = :milestone_id";
    
    $updateStmt = $conn->prepare($updateQuery);
    $updateStmt->bindParam(':remarks', $data->remarks);
    $updateStmt->bindParam(':milestone_id', $data->milestone_id);

    if ($updateStmt->execute()) {
        Response::success([
            'milestone_id' => intval($data->milestone_id),
            'status' => 'in_progress',
            'owner_remarks' => $data->remarks
        ], 'Milestone rejected and returned to agent with remarks');
    } else {
        Response::error('Failed to reject milestone');
    }

} catch(PDOException $e) {
    Response::error('Database error: ' . $e->getMessage());
}
?>
