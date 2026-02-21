<?php
// Get Owner Verifications API (Admin only)
require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../utils/response.php';
require_once __DIR__ . '/../utils/middleware.php';

header('Access-Control-Allow-Methods: GET');

// Authenticate user
$middleware = new Middleware();
$user = $middleware->authenticate();
$middleware->requireRole($user, 'admin');

$status = isset($_GET['status']) ? $_GET['status'] : 'pending';

try {
    $database = new Database();
    $conn = $database->getConnection();

    $whereClause = $status !== 'all' ? "WHERE ov.status = :status" : "";

    $query = "SELECT 
                ov.id,
                ov.user_id,
                u.name,
                u.email,
                u.phone,
                ov.aadhaar_number,
                ov.dob,
                ov.age,
                ov.address,
                ov.city,
                ov.state,
                ov.pincode,
                ov.proof_file_path,
                ov.proof_file_type,
                ov.status,
                ov.admin_remarks,
                ov.submitted_at,
                ov.reviewed_at
              FROM owner_verifications ov
              JOIN users u ON u.id = ov.user_id
              $whereClause
              ORDER BY ov.submitted_at DESC";

    $stmt = $conn->prepare($query);
    if ($status !== 'all') {
        $stmt->bindParam(':status', $status);
    }
    $stmt->execute();

    $verifications = [];
    while ($row = $stmt->fetch(PDO::FETCH_ASSOC)) {
        $verifications[] = [
            'id'             => intval($row['id']),
            'user_id'        => intval($row['user_id']),
            'name'           => $row['name'],
            'email'          => $row['email'],
            'phone'          => $row['phone'],
            'aadhaar_number' => $row['aadhaar_number'],
            'dob'            => $row['dob'],
            'age'            => intval($row['age']),
            'address'        => $row['address'],
            'city'           => $row['city'],
            'state'          => $row['state'],
            'pincode'        => $row['pincode'],
            'proof_file_path'=> $row['proof_file_path'],
            'proof_file_type'=> $row['proof_file_type'],
            'status'         => $row['status'],
            'admin_remarks'  => $row['admin_remarks'],
            'submitted_at'   => $row['submitted_at'],
            'reviewed_at'    => $row['reviewed_at'],
        ];
    }

    Response::success([
        'verifications' => $verifications,
        'total'         => count($verifications),
        'filter_status' => $status,
    ], 'Verifications retrieved successfully');

} catch (PDOException $e) {
    Response::error('Database error: ' . $e->getMessage());
}
?>
