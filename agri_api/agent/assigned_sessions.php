<?php
// Get Assigned Sessions API for Agents
require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../utils/response.php';
require_once __DIR__ . '/../utils/middleware.php';

header('Access-Control-Allow-Methods: GET');

$middleware = new Middleware();
$user = $middleware->authenticate();
$middleware->requireRole($user, 'agent');

$status = isset($_GET['status']) ? $_GET['status'] : 'all';

try {
    $database = new Database();
    $conn = $database->getConnection();

    $whereClause = "WHERE s.agent_id = :agent_id";
    if ($status !== 'all') {
        $whereClause .= " AND s.status = :status";
    }

    $query = "SELECT s.id, s.crop_type, s.duration_days, s.budget,
                s.budget_min, s.budget_max, s.payment_type,
                s.seeds_provided, s.fertilizer_provided, s.pesticides_provided,
                s.preferred_start_date, s.harvest_deadline, s.is_urgent,
                s.special_instructions, s.risk_acknowledged,
                s.expected_yield, s.expected_profit,
                s.status, s.created_at, s.assigned_at, s.started_at, s.completed_at,
                l.land_name, l.land_size, l.soil_type, l.address,
                u.name as owner_name, u.phone as owner_phone,
                (SELECT COUNT(*) FROM milestones m WHERE m.session_id = s.id AND m.status = 'pending') as pending_milestones,
                (SELECT COUNT(*) FROM milestones m WHERE m.session_id = s.id AND m.status = 'in_progress') as active_milestones,
                (SELECT COUNT(*) FROM milestones m WHERE m.session_id = s.id AND m.status = 'completed') as completed_milestones
              FROM sessions s
              LEFT JOIN land_details l ON s.land_id = l.id
              LEFT JOIN users u ON s.owner_id = u.id
              $whereClause
              ORDER BY s.created_at DESC";

    $stmt = $conn->prepare($query);
    $stmt->bindParam(':agent_id', $user['id']);
    if ($status !== 'all') {
        $stmt->bindParam(':status', $status);
    }
    $stmt->execute();

    $sessions = [];
    while ($row = $stmt->fetch(PDO::FETCH_ASSOC)) {
        $sessions[] = [
            'id'           => intval($row['id']),
            'crop_type'    => $row['crop_type'],
            'duration_days'=> intval($row['duration_days']),
            'budget'       => floatval($row['budget']),
            'budget_min'   => $row['budget_min'] ? floatval($row['budget_min']) : null,
            'budget_max'   => $row['budget_max'] ? floatval($row['budget_max']) : null,
            'payment_type' => $row['payment_type'] ?? 'fixed',
            'inputs_provided' => [
                'seeds'      => (bool)$row['seeds_provided'],
                'fertilizer' => (bool)$row['fertilizer_provided'],
                'pesticides' => (bool)$row['pesticides_provided'],
            ],
            'preferred_start_date' => $row['preferred_start_date'],
            'harvest_deadline'     => $row['harvest_deadline'],
            'is_urgent'            => (bool)$row['is_urgent'],
            'special_instructions' => $row['special_instructions'],
            'expected_yield'       => floatval($row['expected_yield']),
            'expected_profit'      => floatval($row['expected_profit']),
            'status'               => $row['status'],
            'created_at'           => $row['created_at'],
            'assigned_at'          => $row['assigned_at'],
            'started_at'           => $row['started_at'],
            'completed_at'         => $row['completed_at'],
            'land' => [
                'id'        => intval($row['id']),
                'name'      => $row['land_name'],
                'size'      => floatval($row['land_size']),
                'soil_type' => $row['soil_type'],
                'address'   => $row['address'],
            ],
            'owner' => [
                'name'  => $row['owner_name'],
                'phone' => $row['owner_phone'],
            ],
            'milestones_summary' => [
                'pending'   => intval($row['pending_milestones']),
                'active'    => intval($row['active_milestones']),
                'completed' => intval($row['completed_milestones']),
            ],
            'milestones' => []
        ];

        // Fetch milestones for this session
        $msQuery = "SELECT * FROM milestones WHERE session_id = :session_id ORDER BY sequence_order";
        $msStmt = $conn->prepare($msQuery);
        $msStmt->bindParam(':session_id', $row['id']);
        $msStmt->execute();
        
        while($ms = $msStmt->fetch(PDO::FETCH_ASSOC)) {
            $sessions[count($sessions)-1]['milestones'][] = [
                'id' => intval($ms['id']),
                'title' => $ms['title'],
                'description' => $ms['description'],
                'status' => $ms['status'],
                'sequence_order' => intval($ms['sequence_order']),
                'payment_amount' => floatval($ms['payment_amount']),
                'agent_planned_description' => $ms['agent_planned_description'],
                'agent_planned_cost' => $ms['agent_planned_cost'] ? floatval($ms['agent_planned_cost']) : null,
                'owner_remarks' => $ms['owner_remarks']
            ];
        }
    }

    Response::success([
        'sessions'      => $sessions,
        'total_sessions'=> count($sessions),
        'filter_status' => $status
    ], 'Assigned sessions retrieved successfully');

} catch(PDOException $e) {
    Response::error('Database error: ' . $e->getMessage());
}
?>
