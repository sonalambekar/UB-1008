<?php
// Get Agents by Land Address API for Owners
require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../utils/response.php';
require_once __DIR__ . '/../utils/middleware.php';

header('Access-Control-Allow-Methods: GET');

// Authenticate user
$middleware = new Middleware();
$user = $middleware->authenticate();
$middleware->requireRole($user, 'owner');

error_log("GET AGENTS BY ADDRESS: Authenticated user ID: " . $user['id']);

try {
    $database = new Database();
    $conn = $database->getConnection();

    error_log("GET AGENTS BY ADDRESS: Database connection successful");

    // First check if users table has address column
    $tableCheck = "DESCRIBE users";
    $tableStmt = $conn->prepare($tableCheck);
    $tableStmt->execute();
    $tableStructure = $tableStmt->fetchAll(PDO::FETCH_ASSOC);
    
    error_log("GET AGENTS BY ADDRESS: users table structure: " . json_encode($tableStructure));

    // Check if address column exists
    $addressColumnExists = false;
    foreach ($tableStructure as $column) {
        if ($column['Field'] === 'address') {
            $addressColumnExists = true;
            break;
        }
    }
    
    error_log("GET AGENTS BY ADDRESS: address column exists: " . ($addressColumnExists ? 'YES' : 'NO'));

    // Get all land addresses for the owner
    if ($addressColumnExists) {
        $landQuery = "SELECT DISTINCT address FROM land_details WHERE owner_id = :owner_id AND address IS NOT NULL";
        error_log("GET AGENTS BY ADDRESS: Using query with address column");
    } else {
        $landQuery = "SELECT DISTINCT CONCAT(land_name, ' (No Address)') as address FROM land_details WHERE owner_id = :owner_id";
        error_log("GET AGENTS BY ADDRESS: Using query without address column");
    }
    
    error_log("GET AGENTS BY ADDRESS: Land query: " . $landQuery);
    
    $landStmt = $conn->prepare($landQuery);
    $landStmt->bindParam(':owner_id', $user['id']);
    $landStmt->execute();
    
    $landAddresses = $landStmt->fetchAll(PDO::FETCH_COLUMN);
    error_log("GET AGENTS BY ADDRESS: Found land addresses: " . json_encode($landAddresses));
    
    if (empty($landAddresses)) {
        // Check if there are any lands at all
        $anyLandQuery = "SELECT COUNT(*) as total FROM land_details WHERE owner_id = :owner_id";
        $anyLandStmt = $conn->prepare($anyLandQuery);
        $anyLandStmt->bindParam(':owner_id', $user['id']);
        $anyLandStmt->execute();
        $totalResult = $anyLandStmt->fetch(PDO::FETCH_ASSOC);
        
        error_log("GET AGENTS BY ADDRESS: Total lands for user: " . $totalResult['total']);
        
        Response::success([
            'agents' => [],
            'total_agents' => 0,
            'matched_addresses' => [],
            'address_column_exists' => $addressColumnExists,
            'debug_info' => [
                'user_id' => $user['id'],
                'total_lands' => $totalResult['total'],
                'message' => $totalResult['total'] > 0 ? 'No addresses found for lands' : 'No lands found for user'
            ]
        ], 'No agents found');
        return;
    }
    
    // Find agents whose addresses match or are similar to land addresses
    $agents = [];
    $matchedAddresses = [];
    
    foreach ($landAddresses as $landAddress) {
        // Extract city from land address for broader matching
        $landCity = extractCity($landAddress);
        error_log("GET AGENTS BY ADDRESS: Extracted city from land address '$landAddress': '$landCity'");
        
        // Find agents with similar addresses
        if ($addressColumnExists) {
            $agentQuery = "SELECT 
                            id, name, email, phone, address, rating, availability,
                            latitude, longitude
                          FROM users 
                          WHERE role = 'agent' 
                          AND status = 'approved' 
                          AND availability = TRUE
                          AND address IS NOT NULL";
        } else {
            $agentQuery = "SELECT 
                            id, name, email, phone, rating, availability,
                            latitude, longitude
                          FROM users 
                          WHERE role = 'agent' 
                          AND status = 'approved' 
                          AND availability = TRUE";
        }
        
        $agentStmt = $conn->prepare($agentQuery);
        $agentStmt->execute();
        $allAgents = $agentStmt->fetchAll(PDO::FETCH_ASSOC);
        
        error_log("GET AGENTS BY ADDRESS: Found " . count($allAgents) . " total agents");
        
        foreach ($allAgents as $agent) {
            $agentCity = extractCity($agent['address'] ?? '');
            
            // Check if agent city matches land city (case-insensitive)
            if ($addressColumnExists && strcasecmp($landCity, $agentCity) === 0) {
                $agentId = $agent['id'];
                
                // Avoid duplicate agents
                if (!isset($agents[$agentId])) {
                    $agents[$agentId] = [
                        'id' => $agent['id'],
                        'name' => $agent['name'],
                        'email' => $agent['email'],
                        'phone' => $agent['phone'],
                        'address' => $agent['address'],
                        'rating' => floatval($agent['rating']),
                        'availability' => boolval($agent['availability']),
                        'location' => [
                            'latitude' => $agent['latitude'] ? floatval($agent['latitude']) : null,
                            'longitude' => $agent['longitude'] ? floatval($agent['longitude']) : null
                        ],
                        'matched_address' => $landAddress,
                        'match_type' => 'City Match'
                    ];
                    $matchedAddresses[] = $landAddress;
                }
            } else if (!$addressColumnExists) {
                // If no address column, return all agents
                $agentId = $agent['id'];
                if (!isset($agents[$agentId])) {
                    $agents[$agentId] = [
                        'id' => $agent['id'],
                        'name' => $agent['name'],
                        'email' => $agent['email'],
                        'phone' => $agent['phone'],
                        'address' => 'No address provided',
                        'rating' => floatval($agent['rating']),
                        'availability' => boolval($agent['availability']),
                        'location' => [
                            'latitude' => $agent['latitude'] ? floatval($agent['latitude']) : null,
                            'longitude' => $agent['longitude'] ? floatval($agent['longitude']) : null
                        ],
                        'matched_address' => $landAddress,
                        'match_type' => 'All Agents (No Address Matching)'
                    ];
                }
            }
        }
    }
    
    // Convert to indexed array and sort by rating
    $agents = array_values($agents);
    usort($agents, function($a, $b) {
        return $b['rating'] <=> $a['rating'];
    });
    
    error_log("GET AGENTS BY ADDRESS: Found " . count($agents) . " matching agents");
    error_log("GET AGENTS BY ADDRESS: Matched addresses: " . json_encode(array_unique($matchedAddresses)));
    
    Response::success([
        'agents' => $agents,
        'total_agents' => count($agents),
        'your_land_addresses' => $landAddresses,
        'matched_addresses' => array_unique($matchedAddresses),
        'address_column_exists' => $addressColumnExists,
        'search_method' => $addressColumnExists ? 'Address Matching' : 'All Available Agents',
        'debug_info' => [
            'user_id' => $user['id'],
            'total_agents_in_db' => count($allAgents),
            'matching_used' => $addressColumnExists ? 'city_based' : 'all_agents'
        ]
    ], 'Agents found by address matching');

} catch(PDOException $e) {
    error_log("GET AGENTS BY ADDRESS: Database error: " . $e->getMessage());
    Response::error('Database error: ' . $e->getMessage());
}

// Helper function to extract city from address
function extractCity($address) {
    if (empty($address)) return '';
    
    // Remove extra spaces and convert to lowercase for processing
    $address = trim($address);
    
    // Indian address patterns - handle common formats
    $patterns = [
        // City, State format (most common)
        '/^([^,]+),\s*([^,]+),\s*([^,]+)$/',  // City, District, State
        '/^([^,]+),\s*([^,]+)$/',              // City, State
        // Handle specific Karnataka cities and districts
        '/(Harihar|Davanagere|Chitradurga|Bangalore|Mysore|Tumkur|Bellary|Hubli|Mangalore|Udupi)/i',
        // Extract first part before comma
        '/^([^,]+)/',
    ];
    
    foreach ($patterns as $pattern) {
        if (preg_match($pattern, $address, $matches)) {
            $city = trim($matches[1]);
            // Clean up common suffixes
            $city = preg_replace('/\s+(District|Taluk|City|Town)$/i', '', $city);
            return $city;
        }
    }
    
    // If no pattern matches, return first word or whole address
    $words = explode(' ', $address);
    return count($words) > 1 ? $words[0] : $address;
}
?>
