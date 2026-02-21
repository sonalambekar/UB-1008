<?php
// Get Session Details API for Owners
require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../utils/response.php';
require_once __DIR__ . '/../utils/middleware.php';

header('Access-Control-Allow-Methods: GET');

$middleware = new Middleware();
$user = $middleware->authenticate();
$middleware->requireRole($user, 'owner');

$sessionId = isset($_GET['session_id']) ? $_GET['session_id'] : null;

if (empty($sessionId)) {
    Response::error('Missing required parameter: session_id');
}

try {
    $database = new Database();
    $conn = $database->getConnection();

    // Get session details with land info, agent info, AND owner name
    $sessionQuery = "SELECT s.*,
                    l.land_name, l.land_size, l.soil_type, l.address, l.polygon_coordinates,
                    a.name as agent_name, a.phone as agent_phone, a.rating as agent_rating, a.email as agent_email,
                    o.name as owner_name, o.phone as owner_phone, o.email as owner_email
                    FROM sessions s
                    LEFT JOIN land_details l ON s.land_id = l.id
                    LEFT JOIN users a ON s.agent_id = a.id
                    LEFT JOIN users o ON s.owner_id = o.id
                    WHERE s.id = :session_id AND s.owner_id = :owner_id";

    $sessionStmt = $conn->prepare($sessionQuery);
    $sessionStmt->bindParam(':session_id', $sessionId);
    $sessionStmt->bindParam(':owner_id', $user['id']);
    $sessionStmt->execute();

    if ($sessionStmt->rowCount() === 0) {
        Response::error('Session not found or you do not own this session');
    }

    $session = $sessionStmt->fetch(PDO::FETCH_ASSOC);

    // Get milestones with logs
    $milestoneQuery = "SELECT m.*,
                      (SELECT COUNT(*) FROM milestone_logs ml WHERE ml.milestone_id = m.id) as log_count,
                      (SELECT ml.timestamp FROM milestone_logs ml WHERE ml.milestone_id = m.id ORDER BY ml.timestamp DESC LIMIT 1) as last_update
                      FROM milestones m
                      WHERE m.session_id = :session_id
                      ORDER BY m.sequence_order";

    $milestoneStmt = $conn->prepare($milestoneQuery);
    $milestoneStmt->bindParam(':session_id', $sessionId);
    $milestoneStmt->execute();

    $milestones = [];
    while ($milestone = $milestoneStmt->fetch(PDO::FETCH_ASSOC)) {
        $milestones[] = [
            'id'             => intval($milestone['id']),
            'title'          => $milestone['title'],
            'description'    => $milestone['description'],
            'sequence_order' => intval($milestone['sequence_order']),
            'status'         => $milestone['status'],
            'payment_amount' => floatval($milestone['payment_amount']),
            'owner_remarks'  => $milestone['owner_remarks'],
            'log_count'      => intval($milestone['log_count']),
            'agent_planned_description' => $milestone['agent_planned_description'],
            'agent_planned_cost' => $milestone['agent_planned_cost'] ? floatval($milestone['agent_planned_cost']) : null,
            'last_update'    => $milestone['last_update'],
            'completed_at'   => $milestone['completed_at'],
            'approved_at'    => $milestone['approved_at']
        ];
    }

    // Get payments summary
    $paymentQuery = "SELECT COUNT(*) as total_payments,
                    SUM(CASE WHEN payment_status = 'paid' THEN amount ELSE 0 END) as paid_amount,
                    SUM(CASE WHEN payment_status = 'pending' THEN amount ELSE 0 END) as pending_amount
                    FROM payments WHERE session_id = :session_id";

    $paymentStmt = $conn->prepare($paymentQuery);
    $paymentStmt->bindParam(':session_id', $sessionId);
    $paymentStmt->execute();
    $paymentSummary = $paymentStmt->fetch(PDO::FETCH_ASSOC);

    $sessionData = [
        'id'             => intval($session['id']),
        'crop_type'      => $session['crop_type'],
        'duration_days'  => intval($session['duration_days']),
        'budget'         => floatval($session['budget']),
        'budget_min'     => $session['budget_min'] ? floatval($session['budget_min']) : null,
        'budget_max'     => $session['budget_max'] ? floatval($session['budget_max']) : null,
        'payment_type'   => $session['payment_type'] ?? 'fixed',
        'inputs_provided'=> [
            'seeds'      => (bool)$session['seeds_provided'],
            'fertilizer' => (bool)$session['fertilizer_provided'],
            'pesticides' => (bool)$session['pesticides_provided'],
        ],
        'preferred_start_date'  => $session['preferred_start_date'],
        'harvest_deadline'      => $session['harvest_deadline'],
        'is_urgent'             => (bool)$session['is_urgent'],
        'special_instructions'  => $session['special_instructions'],
        'expected_yield'        => floatval($session['expected_yield']),
        'expected_profit'       => floatval($session['expected_profit']),
        'status'                => $session['status'],
        'created_at'            => $session['created_at'],
        'assigned_at'           => $session['assigned_at'],
        'started_at'            => $session['started_at'],
        'completed_at'          => $session['completed_at'],
        'land' => [
            'id'                  => intval($session['land_id']),
            'name'                => $session['land_name'],
            'size'                => floatval($session['land_size']),
            'soil_type'           => $session['soil_type'],
            'address'             => $session['address'],
            'polygon_coordinates' => json_decode($session['polygon_coordinates'])
        ],
        'owner' => [
            'name'  => $session['owner_name'],
            'phone' => $session['owner_phone'],
            'email' => $session['owner_email'],
        ],
        'agent' => $session['agent_id'] ? [
            'id'     => intval($session['agent_id']),
            'name'   => $session['agent_name'],
            'phone'  => $session['agent_phone'],
            'email'  => $session['agent_email'],
            'rating' => floatval($session['agent_rating'])
        ] : null,
        'milestones' => $milestones,
        'payments'   => [
            'total_payments' => intval($paymentSummary['total_payments']),
            'paid_amount'    => floatval($paymentSummary['paid_amount'] ?: 0),
            'pending_amount' => floatval($paymentSummary['pending_amount'] ?: 0)
        ]
    ];

    Response::success($sessionData, 'Session details retrieved successfully');

} catch(PDOException $e) {
    Response::error('Database error: ' . $e->getMessage());
}
?>
