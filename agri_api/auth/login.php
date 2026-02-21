<?php
// Login API
require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../utils/response.php';

header('Access-Control-Allow-Methods: POST');

// Get posted data
$data = json_decode(file_get_contents('php://input'));

// Validate required fields
if (empty($data->email) || empty($data->password)) {
    Response::error('Missing required fields: email, password');
}

// Validate email format
if (!filter_var($data->email, FILTER_VALIDATE_EMAIL)) {
    Response::error('Invalid email format');
}

try {
    $database = new Database();
    $conn = $database->getConnection();

    // Query user
    $query = "SELECT id, name, email, password, phone, role, status, latitude, longitude FROM users WHERE email = :email";
    $stmt = $conn->prepare($query);
    $stmt->bindParam(':email', $data->email);
    $stmt->execute();

    if ($stmt->rowCount() > 0) {
        $user = $stmt->fetch(PDO::FETCH_ASSOC);

        // Verify password
        if (password_verify($data->password, $user['password'])) {
            
            // Check if user is approved
            if ($user['status'] !== 'approved') {
                Response::error('Your account is ' . $user['status'] . '. Please contact admin.', 403);
            }

            // Remove password from response
            unset($user['password']);

            Response::success([
                'user' => $user,
                'token' => $user['email'] // Simple token using email (in production, use JWT)
            ], 'Login successful');

        } else {
            Response::error('Invalid password');
        }
    } else {
        Response::error('User not found');
    }

} catch(PDOException $e) {
    Response::error('Database error: ' . $e->getMessage());
}
?>
