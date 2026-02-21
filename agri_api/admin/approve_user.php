<?php
// Approve/Reject User API for Admin
require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../utils/response.php';
require_once __DIR__ . '/../utils/middleware.php';

header('Access-Control-Allow-Methods: POST');

// Authenticate user
$middleware = new Middleware();
$user = $middleware->authenticate();
$middleware->requireRole($user, 'admin');

// Get posted data
$data = json_decode(file_get_contents('php://input'));

// Validate required fields
if (empty($data->user_id) || empty($data->action)) {
    Response::error('Missing required fields: user_id, action');
}

if (!in_array($data->action, ['approve', 'reject'])) {
    Response::error('Invalid action. Must be approve or reject');
}

try {
    $database = new Database();
    $conn = $database->getConnection();

    // Verify user exists and is not admin
    $userQuery = "SELECT id, name, email, role, status FROM users WHERE id = :user_id AND role != 'admin'";
    $userStmt = $conn->prepare($userQuery);
    $userStmt->bindParam(':user_id', $data->user_id);
    $userStmt->execute();

    if ($userStmt->rowCount() === 0) {
        Response::error('User not found or cannot be modified');
    }

    $targetUser = $userStmt->fetch(PDO::FETCH_ASSOC);

    // Update user status
    $newStatus = $data->action === 'approve' ? 'approved' : 'rejected';
    $updateQuery = "UPDATE users SET status = :status WHERE id = :user_id";
    $updateStmt = $conn->prepare($updateQuery);
    $updateStmt->bindParam(':status', $newStatus);
    $updateStmt->bindParam(':user_id', $data->user_id);

    if ($updateStmt->execute()) {
        Response::success([
            'user_id' => intval($data->user_id),
            'name' => $targetUser['name'],
            'email' => $targetUser['email'],
            'role' => $targetUser['role'],
            'previous_status' => $targetUser['status'],
            'new_status' => $newStatus,
            'action' => $data->action
        ], 'User status updated successfully');
    } else {
        Response::error('Failed to update user status');
    }

} catch(PDOException $e) {
    Response::error('Database error: ' . $e->getMessage());
}
?>
