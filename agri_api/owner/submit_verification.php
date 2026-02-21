<?php
// Submit Owner Verification API
// NOTE: This endpoint is intentionally unauthenticated — it is called right after
// registration before the user has a session token. We validate user_id from POST body.
require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../utils/response.php';

header('Access-Control-Allow-Methods: POST');

// Get user_id from POST body (sent by Flutter right after registration)
$userId = isset($_POST['user_id']) ? intval($_POST['user_id']) : 0;
if ($userId <= 0) {
    Response::error('Missing user_id');
}

// Get posted data (multipart/form-data)
$aadhaar  = isset($_POST['aadhaar_number']) ? trim($_POST['aadhaar_number']) : '';
$dob      = isset($_POST['dob'])            ? trim($_POST['dob'])            : '';
$age      = isset($_POST['age'])            ? intval($_POST['age'])          : 0;
$address  = isset($_POST['address'])        ? trim($_POST['address'])        : '';
$city     = isset($_POST['city'])           ? trim($_POST['city'])           : '';
$state    = isset($_POST['state'])          ? trim($_POST['state'])          : '';
$pincode  = isset($_POST['pincode'])        ? trim($_POST['pincode'])        : '';

// Validate required fields
if (empty($aadhaar) || empty($dob) || $age <= 0 || empty($address) || empty($city) || empty($state) || empty($pincode)) {
    Response::error('Missing required fields: aadhaar_number, dob, age, address, city, state, pincode');
}

// Validate Aadhaar (12 digits)
if (!preg_match('/^\d{12}$/', $aadhaar)) {
    Response::error('Aadhaar number must be exactly 12 digits');
}

// Validate pincode (6 digits for India)
if (!preg_match('/^\d{6}$/', $pincode)) {
    Response::error('Pincode must be exactly 6 digits');
}

// Handle proof file upload (optional)
$proofFilePath = null;
$proofFileType = null;

if (isset($_FILES['proof_file']) && $_FILES['proof_file']['error'] === UPLOAD_ERR_OK) {
    $allowedTypes = ['image/jpeg', 'image/png', 'image/jpg', 'application/pdf'];
    $maxSize = 5 * 1024 * 1024; // 5 MB

    $fileMime = mime_content_type($_FILES['proof_file']['tmp_name']);
    $fileSize = $_FILES['proof_file']['size'];

    if (!in_array($fileMime, $allowedTypes)) {
        Response::error('Invalid file type. Only JPG, PNG, and PDF are allowed.');
    }

    if ($fileSize > $maxSize) {
        Response::error('File size must not exceed 5 MB.');
    }

    $uploadDir = __DIR__ . '/../../agri_api/uploads/verifications/';
    if (!is_dir($uploadDir)) {
        mkdir($uploadDir, 0755, true);
    }

    $ext = pathinfo($_FILES['proof_file']['name'], PATHINFO_EXTENSION);
    $fileName = 'proof_' . $userId . '_' . time() . '.' . $ext;
    $destPath = $uploadDir . $fileName;

    if (!move_uploaded_file($_FILES['proof_file']['tmp_name'], $destPath)) {
        Response::error('Failed to save uploaded file.');
    }

    $proofFilePath = 'uploads/verifications/' . $fileName;
    $proofFileType = $fileMime;
}

try {
    $database = new Database();
    $conn = $database->getConnection();

    // Validate that user_id exists and is an owner with pending/rejected status
    $userCheck = $conn->prepare("SELECT id FROM users WHERE id = :id AND role = 'owner'");
    $userCheck->bindParam(':id', $userId);
    $userCheck->execute();
    if ($userCheck->rowCount() === 0) {
        Response::error('Invalid user_id or user is not an owner');
    }

    // Check if verification already submitted
    $checkStmt = $conn->prepare("SELECT id, status FROM owner_verifications WHERE user_id = :user_id");
    $checkStmt->bindParam(':user_id', $userId);
    $checkStmt->execute();

    if ($checkStmt->rowCount() > 0) {
        $existing = $checkStmt->fetch(PDO::FETCH_ASSOC);
        if ($existing['status'] === 'pending' || $existing['status'] === 'approved') {
            Response::error('Verification already submitted with status: ' . $existing['status']);
        }
        // If rejected, allow re-submission (UPDATE)
        $updateQ = "UPDATE owner_verifications SET 
                    aadhaar_number = :aadhaar, dob = :dob, age = :age,
                    address = :address, city = :city, state = :state, pincode = :pincode,
                    proof_file_path = :proof_path, proof_file_type = :proof_type,
                    status = 'pending', admin_remarks = NULL,
                    submitted_at = CURRENT_TIMESTAMP, reviewed_at = NULL
                    WHERE user_id = :user_id";
        $stmt = $conn->prepare($updateQ);
        $stmt->bindParam(':user_id', $userId);
    } else {
        $updateQ = "INSERT INTO owner_verifications 
                    (user_id, aadhaar_number, dob, age, address, city, state, pincode, proof_file_path, proof_file_type)
                    VALUES (:user_id, :aadhaar, :dob, :age, :address, :city, :state, :pincode, :proof_path, :proof_type)";
        $stmt = $conn->prepare($updateQ);
        $stmt->bindParam(':user_id', $userId);
    }

    $stmt->bindParam(':aadhaar',     $aadhaar);
    $stmt->bindParam(':dob',         $dob);
    $stmt->bindParam(':age',         $age);
    $stmt->bindParam(':address',     $address);
    $stmt->bindParam(':city',        $city);
    $stmt->bindParam(':state',       $state);
    $stmt->bindParam(':pincode',     $pincode);
    $stmt->bindParam(':proof_path',  $proofFilePath);
    $stmt->bindParam(':proof_type',  $proofFileType);

    if ($stmt->execute()) {
        // Also reset user status to pending in case of re-submission after rejection
        $conn->prepare("UPDATE users SET status = 'pending' WHERE id = :id")
             ->execute([':id' => $userId]);

        Response::success([
            'user_id'   => $userId,
            'status'    => 'pending'
        ], 'Verification submitted successfully. Please wait for admin approval.');
    } else {
        Response::error('Failed to submit verification');
    }

} catch (PDOException $e) {
    Response::error('Database error: ' . $e->getMessage());
}
?>
