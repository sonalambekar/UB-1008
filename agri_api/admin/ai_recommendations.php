<?php
// AI Recommendations API for Admin
require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../utils/response.php';
require_once __DIR__ . '/../utils/middleware.php';

header('Access-Control-Allow-Methods: GET, POST');

// Authenticate user
$middleware = new Middleware();
$user = $middleware->authenticate();
$middleware->requireRole($user, 'admin');

if ($_SERVER['REQUEST_METHOD'] === 'GET') {
    // Get AI recommendations for a specific session
    $sessionId = isset($_GET['session_id']) ? $_GET['session_id'] : null;

    if (empty($sessionId)) {
        Response::error('Missing required parameter: session_id');
    }

    try {
        $database = new Database();
        $conn = $database->getConnection();

        // Get session details with performance data
        $sessionQuery = "SELECT s.*, l.soil_type, l.land_size,
                        (SELECT SUM(amount) FROM payments p WHERE p.session_id = s.id AND p.payment_status = 'paid') as total_cost,
                        (SELECT COUNT(*) FROM milestones m WHERE m.session_id = s.id AND m.status = 'approved') as completed_milestones,
                        (SELECT COUNT(*) FROM milestones m WHERE m.session_id = s.id) as total_milestones
                        FROM sessions s
                        LEFT JOIN land_details l ON s.land_id = l.id
                        WHERE s.id = :session_id";

        $sessionStmt = $conn->prepare($sessionQuery);
        $sessionStmt->bindParam(':session_id', $sessionId);
        $sessionStmt->execute();

        if ($sessionStmt->rowCount() === 0) {
            Response::error('Session not found');
        }

        $session = $sessionStmt->fetch(PDO::FETCH_ASSOC);

        // Generate AI recommendations based on data
        $recommendations = generateRecommendations($session);

        Response::success([
            'session_id' => intval($sessionId),
            'recommendations' => $recommendations,
            'generated_at' => date('Y-m-d H:i:s')
        ], 'AI recommendations generated successfully');

    } catch(PDOException $e) {
        Response::error('Database error: ' . $e->getMessage());
    }

} elseif ($_SERVER['REQUEST_METHOD'] === 'POST') {
    // Save AI recommendations to reports table
    $data = json_decode(file_get_contents('php://input'));

    if (empty($data->session_id) || empty($data->recommendations)) {
        Response::error('Missing required fields: session_id, recommendations');
    }

    try {
        $database = new Database();
        $conn = $database->getConnection();

        // Check if report already exists
        $checkQuery = "SELECT id FROM reports WHERE session_id = :session_id";
        $checkStmt = $conn->prepare($checkQuery);
        $checkStmt->bindParam(':session_id', $data->session_id);
        $checkStmt->execute();

        if ($checkStmt->rowCount() > 0) {
            // Update existing report
            $updateQuery = "UPDATE reports SET ai_recommendations = :recommendations WHERE session_id = :session_id";
            $updateStmt = $conn->prepare($updateQuery);
            $updateStmt->bindParam(':recommendations', $data->recommendations);
            $updateStmt->bindParam(':session_id', $data->session_id);
            $updateStmt->execute();
        } else {
            // Create new report
            $insertQuery = "INSERT INTO reports (session_id, ai_recommendations) VALUES (:session_id, :recommendations)";
            $insertStmt = $conn->prepare($insertQuery);
            $insertStmt->bindParam(':session_id', $data->session_id);
            $insertStmt->bindParam(':recommendations', $data->recommendations);
            $insertStmt->execute();
        }

        Response::success([
            'session_id' => intval($data->session_id),
            'recommendations_saved' => true
        ], 'AI recommendations saved successfully');

    } catch(PDOException $e) {
        Response::error('Database error: ' . $e->getMessage());
    }
}

// AI Recommendation Logic
function generateRecommendations($session) {
    $recommendations = [];
    
    $actualCost = floatval($session['total_cost'] ?: 0);
    $budget = floatval($session['budget']);
    $expectedYield = floatval($session['expected_yield']);
    $expectedProfit = floatval($session['expected_profit']);
    $soilType = $session['soil_type'];
    $cropType = $session['crop_type'];
    $landSize = floatval($session['land_size']);
    $completedMilestones = intval($session['completed_milestones']);
    $totalMilestones = intval($session['total_milestones']);
    
    // Cost analysis
    if ($actualCost > $budget * 1.2) {
        $recommendations[] = [
            'type' => 'cost_optimization',
            'priority' => 'high',
            'title' => 'High Cost Detected',
            'description' => "Actual cost (₹{$actualCost}) is 20%+ over budget (₹{$budget}). Consider optimizing resource usage or negotiating better prices for inputs.",
            'action_items' => [
                'Review input costs (seeds, fertilizers, pesticides)',
                'Consider alternative suppliers',
                'Implement precision farming techniques'
            ]
        ];
    }
    
    // Profit analysis
    if ($expectedProfit < $budget * 0.3) {
        $recommendations[] = [
            'type' => 'profit_improvement',
            'priority' => 'high',
            'title' => 'Low Profit Margin',
            'description' => "Expected profit (₹{$expectedProfit}) is less than 30% of budget. Consider higher value crops or improved yield techniques.",
            'action_items' => [
                'Research higher value crop alternatives',
                'Implement yield improvement techniques',
                'Consider organic certification for premium pricing'
            ]
        ];
    }
    
    // Soil-based recommendations
    $soilRecommendations = [
        'Clay Loam' => 'Excellent for wheat, rice, and vegetables. Consider adding organic matter to improve drainage.',
        'Sandy Loam' => 'Good for root vegetables and legumes. Add compost to improve water retention.',
        'Clay' => 'Suitable for rice but needs drainage improvement for other crops. Consider raised beds.',
        'Sandy' => 'Ideal for drought-resistant crops like millets and sorghum. Add organic matter regularly.',
        'Loam' => 'Versatile soil suitable for most crops. Maintain with regular organic amendments.'
    ];
    
    if (isset($soilRecommendations[$soilType])) {
        $recommendations[] = [
            'type' => 'soil_management',
            'priority' => 'medium',
            'title' => 'Soil Type: ' . $soilType,
            'description' => $soilRecommendations[$soilType],
            'action_items' => [
                'Conduct soil pH testing',
                'Add appropriate organic amendments',
                'Consider crop rotation for soil health'
            ]
        ];
    }
    
    // Progress-based recommendations
    $progressPercentage = ($completedMilestones / $totalMilestones) * 100;
    if ($progressPercentage < 50 && $session['status'] === 'ongoing') {
        $recommendations[] = [
            'type' => 'progress_acceleration',
            'priority' => 'medium',
            'title' => 'Slow Progress Detected',
            'description' => "Only {$progressPercentage}% of milestones completed. Consider accelerating farming activities.",
            'action_items' => [
                'Review milestone delays',
                'Allocate additional resources if needed',
                'Consider weather-dependent adjustments'
            ]
        ];
    }
    
    // Crop-specific recommendations
    $cropRecommendations = [
        'Wheat' => 'Consider implementing integrated pest management and timely irrigation for better yields.',
        'Rice' => 'Ensure proper water management and consider System of Rice Intensification (SRI) for higher yields.',
        'Cotton' => 'Implement pest monitoring and consider Bt varieties for better pest resistance.',
        'Sugarcane' => 'Focus on proper nutrient management and consider drip irrigation for water efficiency.',
        'Vegetables' => 'Implement crop rotation and consider protected cultivation for better quality and yield.'
    ];
    
    if (isset($cropRecommendations[$cropType])) {
        $recommendations[] = [
            'type' => 'crop_specific',
            'priority' => 'medium',
            'title' => $cropType . ' Farming Tips',
            'description' => $cropRecommendations[$cropType],
            'action_items' => [
                'Follow crop-specific best practices',
                'Monitor for common pests and diseases',
                'Implement appropriate irrigation schedule'
            ]
        ];
    }
    
    // Land size optimization
    if ($landSize > 5) {
        $recommendations[] = [
            'type' => 'scale_optimization',
            'priority' => 'low',
            'title' => 'Large Farm Optimization',
            'description' => "With {$landSize} hectares, consider mechanization and precision farming for better efficiency.",
            'action_items' => [
                'Evaluate mechanization options',
                'Consider GPS-guided equipment',
                'Implement farm management software'
            ]
        ];
    }
    
    return $recommendations;
}
?>
