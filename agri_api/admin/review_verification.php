<?php
// Review Owner Verification API (Admin only)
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

if (empty($data->verification_id) || empty($data->action)) {
    Response::error('Missing required fields: verification_id, action');
}

if (!in_array($data->action, ['approve', 'reject'])) {
    Response::error('Invalid action. Must be approve or reject');
}

$verificationId = intval($data->verification_id);
$action         = $data->action;
$adminRemarks   = isset($data->admin_remarks) ? trim($data->admin_remarks) : null;
$newStatus      = $action === 'approve' ? 'approved' : 'rejected';
$userStatus     = $action === 'approve' ? 'approved' : 'rejected';

try {
    $database = new Database();
    $conn = $database->getConnection();

    // Fetch verification record
    $fetchStmt = $conn->prepare("SELECT ov.id, ov.user_id, u.name, u.email 
                                 FROM owner_verifications ov 
                                 JOIN users u ON u.id = ov.user_id
                                 WHERE ov.id = :id");
    $fetchStmt->bindParam(':id', $verificationId);
    $fetchStmt->execute();

    if ($fetchStmt->rowCount() === 0) {
        Response::error('Verification record not found');
    }

    $record = $fetchStmt->fetch(PDO::FETCH_ASSOC);
    $userId = $record['user_id'];

    // Begin transaction
    $conn->beginTransaction();

    // Update owner_verifications
    $updateVerif = $conn->prepare("UPDATE owner_verifications 
                                   SET status = :status, admin_remarks = :remarks, reviewed_at = CURRENT_TIMESTAMP
                                   WHERE id = :id");
    $updateVerif->bindParam(':status',  $newStatus);
    $updateVerif->bindParam(':remarks', $adminRemarks);
    $updateVerif->bindParam(':id',      $verificationId);
    $updateVerif->execute();

    // Update users table
    $updateUser = $conn->prepare("UPDATE users SET status = :status WHERE id = :user_id");
    $updateUser->bindParam(':status',  $userStatus);
    $updateUser->bindParam(':user_id', $userId);
    $updateUser->execute();

    $conn->commit();

    Response::success([
        'verification_id' => $verificationId,
        'user_id'         => $userId,
        'owner_name'      => $record['name'],
        'owner_email'     => $record['email'],
        'action'          => $action,
        'new_status'      => $newStatus,
        'admin_remarks'   => $adminRemarks,
    ], 'Verification ' . $action . 'd successfully');

} catch (PDOException $e) {
    if (isset($conn) && $conn->inTransaction()) {
        $conn->rollBack();
    }
    Response::error('Database error: ' . $e->getMessage());
}
?>
