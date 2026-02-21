<?php
// Approve Milestone API for Owners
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
if (empty($data->milestone_id)) {
    Response::error('Missing required field: milestone_id');
}

try {
    $database = new Database();
    $conn = $database->getConnection();

    // Get milestone details with session verification
    $milestoneQuery = "SELECT m.*, s.owner_id, s.agent_id FROM milestones m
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
        Response::error('Milestone must be completed before approval');
    }

    // Start transaction
    $conn->beginTransaction();

    // Update milestone status to approved
    $updateMilestoneQuery = "UPDATE milestones SET status = 'approved', approved_at = CURRENT_TIMESTAMP WHERE id = :milestone_id";
    $updateMilestoneStmt = $conn->prepare($updateMilestoneQuery);
    $updateMilestoneStmt->bindParam(':milestone_id', $data->milestone_id);

    if (!$updateMilestoneStmt->execute()) {
        $conn->rollBack();
        Response::error('Failed to approve milestone');
    }

    // Create or update payment record
    $paymentQuery = "INSERT INTO payments (session_id, milestone_id, amount, payment_status, paid_at) 
                    VALUES (:session_id, :milestone_id, :amount, 'paid', CURRENT_TIMESTAMP)
                    ON DUPLICATE KEY UPDATE payment_status = 'paid', paid_at = CURRENT_TIMESTAMP";

    $paymentStmt = $conn->prepare($paymentQuery);
    $paymentStmt->bindParam(':session_id', $milestone['session_id']);
    $paymentStmt->bindParam(':milestone_id', $data->milestone_id);
    $paymentStmt->bindParam(':amount', $milestone['payment_amount']);

    if (!$paymentStmt->execute()) {
        $conn->rollBack();
        Response::error('Failed to process payment');
    }

    // Check if all milestones are approved
    $checkQuery = "SELECT COUNT(*) as total, SUM(CASE WHEN status = 'approved' THEN 1 ELSE 0 END) as approved 
                  FROM milestones WHERE session_id = :session_id";
    $checkStmt = $conn->prepare($checkQuery);
    $checkStmt->bindParam(':session_id', $milestone['session_id']);
    $checkStmt->execute();
    $checkResult = $checkStmt->fetch(PDO::FETCH_ASSOC);

    if ($checkResult['total'] == $checkResult['approved']) {
        // Mark session as completed
        $updateSessionQuery = "UPDATE sessions SET status = 'completed', completed_at = CURRENT_TIMESTAMP WHERE id = :session_id";
        $updateSessionStmt = $conn->prepare($updateSessionQuery);
        $updateSessionStmt->bindParam(':session_id', $milestone['session_id']);
        $updateSessionStmt->execute();
    }

    // Commit transaction
    $conn->commit();

    Response::success([
        'milestone_id' => intval($data->milestone_id),
        'session_id' => intval($milestone['session_id']),
        'payment_amount' => floatval($milestone['payment_amount']),
        'status' => 'approved',
        'approved_at' => date('Y-m-d H:i:s'),
        'all_milestones_completed' => ($checkResult['total'] == $checkResult['approved'])
    ], 'Milestone approved and payment processed successfully');

} catch(PDOException $e) {
    if (isset($conn) && $conn->inTransaction()) {
        $conn->rollBack();
    }
    Response::error('Database error: ' . $e->getMessage());
}
?>
