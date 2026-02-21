<?php
// Get All Sessions API for Admin
require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../utils/response.php';
require_once __DIR__ . '/../utils/middleware.php';

header('Access-Control-Allow-Methods: GET');

// Authenticate user
$middleware = new Middleware();
$user = $middleware->authenticate();
$middleware->requireRole($user, 'admin');

// Get query parameters
$status = isset($_GET['status']) ? $_GET['status'] : 'all';
$page = isset($_GET['page']) ? intval($_GET['page']) : 1;
$limit = isset($_GET['limit']) ? intval($_GET['limit']) : 20;
$offset = ($page - 1) * $limit;

try {
    $database = new Database();
    $conn = $database->getConnection();

    // Build query based on status filter
    $whereClause = "WHERE 1=1";
    if ($status !== 'all') {
        $whereClause .= " AND s.status = :status";
    }

    // Get sessions with user and land details
    $query = "SELECT s.*, l.land_name, l.land_size, l.soil_type,
              owner.name as owner_name, owner.phone as owner_phone,
              agent.name as agent_name, agent.phone as agent_phone, agent.rating as agent_rating,
              (SELECT COUNT(*) FROM milestones m WHERE m.session_id = s.id AND m.status = 'completed') as completed_milestones,
              (SELECT COUNT(*) FROM milestones m WHERE m.session_id = s.id) as total_milestones
              FROM sessions s
              LEFT JOIN land_details l ON s.land_id = l.id
              LEFT JOIN users owner ON s.owner_id = owner.id
              LEFT JOIN users agent ON s.agent_id = agent.id
              $whereClause
              ORDER BY s.created_at DESC
              LIMIT :limit OFFSET :offset";

    $stmt = $conn->prepare($query);
    
    if ($status !== 'all') {
        $stmt->bindParam(':status', $status);
    }
    $stmt->bindParam(':limit', $limit, PDO::PARAM_INT);
    $stmt->bindParam(':offset', $offset, PDO::PARAM_INT);
    
    $stmt->execute();

    $sessions = [];
    while ($row = $stmt->fetch(PDO::FETCH_ASSOC)) {
        $sessions[] = [
            'id' => intval($row['id']),
            'crop_type' => $row['crop_type'],
            'duration_days' => intval($row['duration_days']),
            'budget' => floatval($row['budget']),
            'expected_yield' => floatval($row['expected_yield']),
            'expected_profit' => floatval($row['expected_profit']),
            'status' => $row['status'],
            'created_at' => $row['created_at'],
            'assigned_at' => $row['assigned_at'],
            'started_at' => $row['started_at'],
            'completed_at' => $row['completed_at'],
            'land' => [
                'name' => $row['land_name'],
                'size' => floatval($row['land_size']),
                'soil_type' => $row['soil_type']
            ],
            'owner' => [
                'name' => $row['owner_name'],
                'phone' => $row['owner_phone']
            ],
            'agent' => $row['agent_name'] ? [
                'name' => $row['agent_name'],
                'phone' => $row['agent_phone'],
                'rating' => floatval($row['agent_rating'])
            ] : null,
            'milestones_progress' => [
                'completed' => intval($row['completed_milestones']),
                'total' => intval($row['total_milestones']),
                'percentage' => $row['total_milestones'] > 0 ? round(($row['completed_milestones'] / $row['total_milestones']) * 100, 2) : 0
            ]
        ];
    }

    // Get total count for pagination
    $countQuery = "SELECT COUNT(*) as total FROM sessions s $whereClause";
    $countStmt = $conn->prepare($countQuery);
    
    if ($status !== 'all') {
        $countStmt->bindParam(':status', $status);
    }
    $countStmt->execute();
    $totalCount = $countStmt->fetch(PDO::FETCH_ASSOC)['total'];

    Response::success([
        'sessions' => $sessions,
        'pagination' => [
            'current_page' => $page,
            'limit' => $limit,
            'total_sessions' => intval($totalCount),
            'total_pages' => ceil($totalCount / $limit)
        ],
        'filters' => [
            'status' => $status
        ]
    ], 'Sessions retrieved successfully');

} catch(PDOException $e) {
    Response::error('Database error: ' . $e->getMessage());
}
?>
