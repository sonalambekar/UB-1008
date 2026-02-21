<?php
// Get Dashboard Statistics API for Admin
require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../utils/response.php';
require_once __DIR__ . '/../utils/middleware.php';

header('Access-Control-Allow-Methods: GET');

// Authenticate user
$middleware = new Middleware();
$user = $middleware->authenticate();
$middleware->requireRole($user, 'admin');

try {
    $database = new Database();
    $conn = $database->getConnection();

    // Get user statistics
    $userStatsQuery = "SELECT 
                        COUNT(CASE WHEN role = 'owner' THEN 1 END) as total_owners,
                        COUNT(CASE WHEN role = 'agent' THEN 1 END) as total_agents,
                        COUNT(CASE WHEN status = 'pending' THEN 1 END) as pending_users,
                        COUNT(CASE WHEN status = 'approved' THEN 1 END) as approved_users,
                        COUNT(CASE WHEN status = 'rejected' THEN 1 END) as rejected_users
                        FROM users WHERE role != 'admin'";

    $userStatsStmt = $conn->prepare($userStatsQuery);
    $userStatsStmt->execute();
    $userStats = $userStatsStmt->fetch(PDO::FETCH_ASSOC);

    // Get session statistics
    $sessionStatsQuery = "SELECT 
                          COUNT(*) as total_sessions,
                          COUNT(CASE WHEN status = 'pending' THEN 1 END) as pending_sessions,
                          COUNT(CASE WHEN status = 'assigned' THEN 1 END) as assigned_sessions,
                          COUNT(CASE WHEN status = 'ongoing' THEN 1 END) as ongoing_sessions,
                          COUNT(CASE WHEN status = 'completed' THEN 1 END) as completed_sessions,
                          COUNT(CASE WHEN status = 'cancelled' THEN 1 END) as cancelled_sessions,
                          SUM(budget) as total_investment,
                          SUM(expected_profit) as total_expected_profit
                          FROM sessions";

    $sessionStatsStmt = $conn->prepare($sessionStatsQuery);
    $sessionStatsStmt->execute();
    $sessionStats = $sessionStatsStmt->fetch(PDO::FETCH_ASSOC);

    // Get milestone statistics
    $milestoneStatsQuery = "SELECT 
                            COUNT(*) as total_milestones,
                            COUNT(CASE WHEN status = 'pending' THEN 1 END) as pending_milestones,
                            COUNT(CASE WHEN status = 'in_progress' THEN 1 END) as active_milestones,
                            COUNT(CASE WHEN status = 'completed' THEN 1 END) as completed_milestones,
                            COUNT(CASE WHEN status = 'approved' THEN 1 END) as approved_milestones
                            FROM milestones";

    $milestoneStatsStmt = $conn->prepare($milestoneStatsQuery);
    $milestoneStatsStmt->execute();
    $milestoneStats = $milestoneStatsStmt->fetch(PDO::FETCH_ASSOC);

    // Get payment statistics
    $paymentStatsQuery = "SELECT 
                          COUNT(*) as total_payments,
                          COUNT(CASE WHEN payment_status = 'paid' THEN 1 END) as paid_payments,
                          COUNT(CASE WHEN payment_status = 'pending' THEN 1 END) as pending_payments,
                          SUM(CASE WHEN payment_status = 'paid' THEN amount ELSE 0 END) as total_paid_amount,
                          SUM(CASE WHEN payment_status = 'pending' THEN amount ELSE 0 END) as total_pending_amount
                          FROM payments";

    $paymentStatsStmt = $conn->prepare($paymentStatsQuery);
    $paymentStatsStmt->execute();
    $paymentStats = $paymentStatsStmt->fetch(PDO::FETCH_ASSOC);

    // Get recent activities (last 10)
    $recentActivitiesQuery = "SELECT 
                             'session_created' as activity_type, s.created_at as timestamp,
                             CONCAT('New session created for ', s.crop_type) as description,
                             owner.name as user_name
                             FROM sessions s
                             JOIN users owner ON s.owner_id = owner.id
                             ORDER BY s.created_at DESC LIMIT 5";

    $recentActivitiesStmt = $conn->prepare($recentActivitiesQuery);
    $recentActivitiesStmt->execute();

    $recentActivities = [];
    while ($activity = $recentActivitiesStmt->fetch(PDO::FETCH_ASSOC)) {
        $recentActivities[] = [
            'type' => $activity['activity_type'],
            'description' => $activity['description'],
            'user_name' => $activity['user_name'],
            'timestamp' => $activity['timestamp']
        ];
    }

    // Format response
    $dashboardData = [
        'users' => [
            'total_owners' => intval($userStats['total_owners']),
            'total_agents' => intval($userStats['total_agents']),
            'pending_approval' => intval($userStats['pending_users']),
            'approved_users' => intval($userStats['approved_users']),
            'rejected_users' => intval($userStats['rejected_users'])
        ],
        'sessions' => [
            'total' => intval($sessionStats['total_sessions']),
            'pending' => intval($sessionStats['pending_sessions']),
            'assigned' => intval($sessionStats['assigned_sessions']),
            'ongoing' => intval($sessionStats['ongoing_sessions']),
            'completed' => intval($sessionStats['completed_sessions']),
            'cancelled' => intval($sessionStats['cancelled_sessions']),
            'total_investment' => floatval($sessionStats['total_investment'] ?: 0),
            'total_expected_profit' => floatval($sessionStats['total_expected_profit'] ?: 0)
        ],
        'milestones' => [
            'total' => intval($milestoneStats['total_milestones']),
            'pending' => intval($milestoneStats['pending_milestones']),
            'active' => intval($milestoneStats['active_milestones']),
            'completed' => intval($milestoneStats['completed_milestones']),
            'approved' => intval($milestoneStats['approved_milestones'])
        ],
        'payments' => [
            'total' => intval($paymentStats['total_payments']),
            'paid' => intval($paymentStats['paid_payments']),
            'pending' => intval($paymentStats['pending_payments']),
            'total_paid_amount' => floatval($paymentStats['total_paid_amount'] ?: 0),
            'total_pending_amount' => floatval($paymentStats['total_pending_amount'] ?: 0)
        ],
        'recent_activities' => $recentActivities
    ];

    Response::success($dashboardData, 'Dashboard statistics retrieved successfully');

} catch(PDOException $e) {
    Response::error('Database error: ' . $e->getMessage());
}
?>
