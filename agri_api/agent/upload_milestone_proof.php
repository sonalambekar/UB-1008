<?php
// Upload Milestone Proof API for Agents
require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../utils/response.php';
require_once __DIR__ . '/../utils/middleware.php';

header('Access-Control-Allow-Methods: POST');

// Authenticate user
$middleware = new Middleware();
$user = $middleware->authenticate();
$middleware->requireRole($user, 'agent');

// Get posted data (using $_POST because this is likely multipart/form-data with file)
$milestoneId = isset($_POST['milestone_id']) ? $_POST['milestone_id'] : null;
$notes = isset($_POST['notes']) ? $_POST['notes'] : '';
$latitude = isset($_POST['latitude']) ? $_POST['latitude'] : null;
$longitude = isset($_POST['longitude']) ? $_POST['longitude'] : null;

// Validate required fields
if (empty($milestoneId)) {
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
    $milestoneStmt->bindParam(':milestone_id', $milestoneId);
    $milestoneStmt->bindParam(':agent_id', $user['id']);
    $milestoneStmt->execute();

    if ($milestoneStmt->rowCount() === 0) {
        Response::error('Milestone not found or not assigned to you');
    }

    $milestone = $milestoneStmt->fetch(PDO::FETCH_ASSOC);

    if ($milestone['status'] !== 'in_progress') {
        Response::error('Milestone must be in progress to upload proof');
    }

    // Handle file upload if provided
    $proofImagePath = null;
    if (isset($_FILES['proof_image']) && $_FILES['proof_image']['error'] === UPLOAD_ERR_OK) {
        $middleware->validateFileUpload($_FILES['proof_image'], ['jpg', 'jpeg', 'png'], 5242880);
        
        $uploadDir = __DIR__ . '/../uploads/milestones/';
        if (!is_dir($uploadDir)) {
            mkdir($uploadDir, 0777, true);
        }

        $filename = $middleware->generateUniqueFilename($_FILES['proof_image']['name']);
        $uploadPath = $uploadDir . $filename;

        if (move_uploaded_file($_FILES['proof_image']['tmp_name'], $uploadPath)) {
            $proofImagePath = 'uploads/milestones/' . $filename;
        } else {
            Response::error('Failed to upload proof image');
        }
    }

    // Create milestone log
    $logQuery = "INSERT INTO milestone_logs (milestone_id, agent_id, proof_image, notes, latitude, longitude) 
                 VALUES (:milestone_id, :agent_id, :proof_image, :notes, :latitude, :longitude)";

    $logStmt = $conn->prepare($logQuery);
    $logStmt->bindParam(':milestone_id', $milestoneId);
    $logStmt->bindParam(':agent_id', $user['id']);
    $logStmt->bindParam(':proof_image', $proofImagePath);
    $logStmt->bindParam(':notes', $notes);
    $logStmt->bindParam(':latitude', $latitude);
    $logStmt->bindParam(':longitude', $longitude);

    if ($logStmt->execute()) {
        Response::success([
            'milestone_id' => intval($milestoneId),
            'log_id' => $conn->lastInsertId(),
            'proof_image' => $proofImagePath,
            'notes' => $notes,
            'latitude' => $latitude ? floatval($latitude) : null,
            'longitude' => $longitude ? floatval($longitude) : null,
            'timestamp' => date('Y-m-d H:i:s')
        ], 'Milestone proof uploaded successfully');
    } else {
        Response::error('Failed to upload milestone proof');
    }

} catch(PDOException $e) {
    Response::error('Database error: ' . $e->getMessage());
}
?>
