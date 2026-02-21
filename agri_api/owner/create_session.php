<?php
// Create Farming Session API for Owners
require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../utils/response.php';
require_once __DIR__ . '/../utils/middleware.php';

header('Access-Control-Allow-Methods: POST');

$middleware = new Middleware();
$user = $middleware->authenticate();
$middleware->requireRole($user, 'owner');

$data = json_decode(file_get_contents('php://input'));

if (
    empty($data->land_id) ||
    empty($data->crop_type) ||
    empty($data->duration_days) ||
    empty($data->budget) ||
    empty($data->expected_yield) ||
    empty($data->expected_profit)
) {
    Response::error('Missing required fields: land_id, crop_type, duration_days, budget, expected_yield, expected_profit');
}

// Parse optional new fields
$budget_min           = isset($data->budget_min)           ? floatval($data->budget_min)         : null;
$budget_max           = isset($data->budget_max)           ? floatval($data->budget_max)         : null;
$payment_type         = isset($data->payment_type)         ? $data->payment_type                 : 'fixed';
$seeds_provided       = isset($data->seeds_provided)       ? (bool)$data->seeds_provided         : false;
$fertilizer_provided  = isset($data->fertilizer_provided)  ? (bool)$data->fertilizer_provided    : false;
$pesticides_provided  = isset($data->pesticides_provided)  ? (bool)$data->pesticides_provided    : false;
$preferred_start_date = isset($data->preferred_start_date) ? $data->preferred_start_date         : null;
$harvest_deadline     = isset($data->harvest_deadline)     ? $data->harvest_deadline             : null;
$is_urgent            = isset($data->is_urgent)            ? (bool)$data->is_urgent              : false;
$special_instructions = isset($data->special_instructions) ? $data->special_instructions         : null;
$risk_acknowledged    = isset($data->risk_acknowledged)    ? (bool)$data->risk_acknowledged      : false;

try {
    $database = new Database();
    $conn = $database->getConnection();

    // Verify land ownership
    $landQuery = "SELECT id FROM land_details WHERE id = :land_id AND owner_id = :owner_id";
    $landStmt = $conn->prepare($landQuery);
    $landStmt->bindParam(':land_id', $data->land_id);
    $landStmt->bindParam(':owner_id', $user['id']);
    $landStmt->execute();

    if ($landStmt->rowCount() === 0) {
        Response::error('Land not found or you do not own this land');
    }

    $conn->beginTransaction();

    $sessionQuery = "INSERT INTO sessions 
        (land_id, owner_id, crop_type, duration_days, budget,
         budget_min, budget_max, payment_type,
         seeds_provided, fertilizer_provided, pesticides_provided,
         preferred_start_date, harvest_deadline, is_urgent,
         special_instructions, risk_acknowledged,
         expected_yield, expected_profit) 
        VALUES 
        (:land_id, :owner_id, :crop_type, :duration_days, :budget,
         :budget_min, :budget_max, :payment_type,
         :seeds_provided, :fertilizer_provided, :pesticides_provided,
         :preferred_start_date, :harvest_deadline, :is_urgent,
         :special_instructions, :risk_acknowledged,
         :expected_yield, :expected_profit)";

    $sessionStmt = $conn->prepare($sessionQuery);
    $sessionStmt->bindParam(':land_id',              $data->land_id);
    $sessionStmt->bindParam(':owner_id',             $user['id']);
    $sessionStmt->bindParam(':crop_type',            $data->crop_type);
    $sessionStmt->bindParam(':duration_days',        $data->duration_days);
    $sessionStmt->bindParam(':budget',               $data->budget);
    $sessionStmt->bindParam(':budget_min',           $budget_min);
    $sessionStmt->bindParam(':budget_max',           $budget_max);
    $sessionStmt->bindParam(':payment_type',         $payment_type);
    $sessionStmt->bindParam(':seeds_provided',       $seeds_provided,      PDO::PARAM_BOOL);
    $sessionStmt->bindParam(':fertilizer_provided',  $fertilizer_provided, PDO::PARAM_BOOL);
    $sessionStmt->bindParam(':pesticides_provided',  $pesticides_provided, PDO::PARAM_BOOL);
    $sessionStmt->bindParam(':preferred_start_date', $preferred_start_date);
    $sessionStmt->bindParam(':harvest_deadline',     $harvest_deadline);
    $sessionStmt->bindParam(':is_urgent',            $is_urgent,           PDO::PARAM_BOOL);
    $sessionStmt->bindParam(':special_instructions', $special_instructions);
    $sessionStmt->bindParam(':risk_acknowledged',    $risk_acknowledged,   PDO::PARAM_BOOL);
    $sessionStmt->bindParam(':expected_yield',       $data->expected_yield);
    $sessionStmt->bindParam(':expected_profit',      $data->expected_profit);

    if ($sessionStmt->execute()) {
        $sessionId = $conn->lastInsertId();

        $milestones = [
            ['Land Preparation',  'Clear and prepare the land for cultivation',             1, $data->budget * 0.2],
            ['Sowing',            'Plant ' . $data->crop_type . ' seeds in prepared soil',  2, $data->budget * 0.3],
            ['Irrigation Setup',  'Install irrigation system and first watering',            3, $data->budget * 0.2],
            ['Growth Monitoring', 'Monitor crop growth and apply fertilizers',               4, $data->budget * 0.2],
            ['Harvesting',        'Harvest mature ' . $data->crop_type . ' crops',           5, $data->budget * 0.1],
        ];

        $milestoneQuery = "INSERT INTO milestones (session_id, title, description, sequence_order, payment_amount) 
                           VALUES (:session_id, :title, :description, :sequence_order, :payment_amount)";

        foreach ($milestones as $milestone) {
            $milestoneStmt = $conn->prepare($milestoneQuery);
            $milestoneStmt->bindParam(':session_id',     $sessionId);
            $milestoneStmt->bindParam(':title',          $milestone[0]);
            $milestoneStmt->bindParam(':description',    $milestone[1]);
            $milestoneStmt->bindParam(':sequence_order', $milestone[2]);
            $milestoneStmt->bindParam(':payment_amount', $milestone[3]);
            $milestoneStmt->execute();
        }

        $conn->commit();

        Response::success([
            'session_id'    => $sessionId,
            'crop_type'     => $data->crop_type,
            'duration_days' => $data->duration_days,
            'budget'        => $data->budget,
            'payment_type'  => $payment_type,
            'status'        => 'pending'
        ], 'Farming session created successfully with default milestones');
    } else {
        $conn->rollBack();
        Response::error('Failed to create farming session');
    }

} catch(PDOException $e) {
    if (isset($conn) && $conn->inTransaction()) $conn->rollBack();
    Response::error('Database error: ' . $e->getMessage());
}
?>
