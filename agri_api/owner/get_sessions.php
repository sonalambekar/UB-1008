<?php
// Get All Sessions API for Owners
require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../utils/response.php';
require_once __DIR__ . '/../utils/middleware.php';

header('Access-Control-Allow-Methods: GET');

// Authenticate user
$middleware = new Middleware();
$user = $middleware->authenticate();
$middleware->requireRole($user, 'owner');

try {
    $database = new Database();
    $conn = $database->getConnection();

    error_log("GET_SESSIONS: Authenticated user ID: " . $user['id']);
    error_log("GET_SESSIONS: Full user data: " . json_encode($user));

    // Get all sessions for the owner with land and agent info
    $query = "SELECT s.*, l.land_name, l.land_size, l.soil_type, l.address,
             u.name as agent_name, u.phone as agent_phone, u.rating as agent_rating,
             (SELECT COUNT(*) FROM milestones m WHERE m.session_id = s.id) as total_milestones,
             (SELECT COUNT(*) FROM milestones m WHERE m.session_id = s.id AND m.status = 'completed') as completed_milestones,
             (SELECT COUNT(*) FROM milestones m WHERE m.session_id = s.id AND m.status = 'in_progress') as in_progress_milestones
             FROM sessions s
             LEFT JOIN land_details l ON s.land_id = l.id
             LEFT JOIN users u ON s.agent_id = u.id
             WHERE s.owner_id = :owner_id
             ORDER BY s.created_at DESC";

    error_log("GET_SESSIONS: Query: " . $query);
    error_log("GET_SESSIONS: Owner ID parameter: " . $user['id']);

    $stmt = $conn->prepare($query);
    $stmt->bindParam(':owner_id', $user['id']);
    $stmt->execute();

    $sessions = [];
    while ($session = $stmt->fetch(PDO::FETCH_ASSOC)) {
        $sessions[] = [
            'id' => intval($session['id']),
            'crop_type' => $session['crop_type'],
            'duration_days' => intval($session['duration_days']),
            'budget' => floatval($session['budget']),
            'expected_yield' => floatval($session['expected_yield']),
            'expected_profit' => floatval($session['expected_profit']),
            'status' => $session['status'],
            'created_at' => $session['created_at'],
            'assigned_at' => $session['assigned_at'],
            'started_at' => $session['started_at'],
            'completed_at' => $session['completed_at'],
            'land' => [
                'id' => intval($session['land_id']),
                'name' => $session['land_name'],
                'size' => floatval($session['land_size']),
                'soil_type' => $session['soil_type'],
                'address' => $session['address']
            ],
            'agent' => $session['agent_id'] ? [
                'id' => intval($session['agent_id']),
                'name' => $session['agent_name'],
                'phone' => $session['agent_phone'],
                'rating' => floatval($session['agent_rating'])
            ] : null,
            'progress' => [
                'total_milestones' => intval($session['total_milestones']),
                'completed_milestones' => intval($session['completed_milestones']),
                'in_progress_milestones' => intval($session['in_progress_milestones'])
            ]
        ];
    }

    error_log("GET_SESSIONS: Found " . count($sessions) . " sessions for user " . $user['id']);
    error_log("GET_SESSIONS: Sessions data: " . json_encode($sessions));

    // Also check if there are any sessions at all in the database
    $allSessionsQuery = "SELECT COUNT(*) as total FROM sessions";
    $allSessionsStmt = $conn->prepare($allSessionsQuery);
    $allSessionsStmt->execute();
    $totalSessionsResult = $allSessionsStmt->fetch(PDO::FETCH_ASSOC);
    
    error_log("GET_SESSIONS: Total sessions in database: " . $totalSessionsResult['total']);

    Response::success([
        'sessions' => $sessions,
        'total_sessions' => count($sessions),
        'active_sessions' => count(array_filter($sessions, function($s) { return in_array($s['status'], ['pending', 'assigned', 'ongoing']); })),
        'completed_sessions' => count(array_filter($sessions, function($s) { return $s['status'] == 'completed'; })),
        'debug_info' => [
            'user_id' => $user['id'],
            'user_email' => $user['email'],
            'user_role' => $user['role'],
            'total_db_sessions' => $totalSessionsResult['total']
        ]
    ], 'Sessions retrieved successfully');

} catch(PDOException $e) {
    Response::error('Database error: ' . $e->getMessage());
}
?>
