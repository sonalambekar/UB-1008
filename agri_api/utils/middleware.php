<?php
// Authentication and Role-based Middleware
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/response.php';

class Middleware {
    private $conn;

    public function __construct() {
        $database = new Database();
        $this->conn = $database->getConnection();
    }

    // Get user from session/token (simplified - using email for demo)
    public function authenticate() {
        $headers = getallheaders();
        
        // Debug: Log all headers to see what we're receiving
        error_log("MIDDLEWARE: All headers received: " . json_encode($headers));
        
        // Try different ways to get the Authorization header
        $authHeader = null;
        
        // Method 1: Direct Authorization header
        if (isset($headers['Authorization'])) {
            $authHeader = $headers['Authorization'];
            error_log("MIDDLEWARE: Found Authorization header (direct): $authHeader");
        }
        // Method 2: HTTP_AUTHORIZATION (some servers use this)
        elseif (isset($headers['HTTP_AUTHORIZATION'])) {
            $authHeader = $headers['HTTP_AUTHORIZATION'];
            error_log("MIDDLEWARE: Found Authorization header (HTTP_AUTHORIZATION): $authHeader");
        }
        // Method 3: REDIRECT_HTTP_AUTHORIZATION
        elseif (isset($headers['REDIRECT_HTTP_AUTHORIZATION'])) {
            $authHeader = $headers['REDIRECT_HTTP_AUTHORIZATION'];
            error_log("MIDDLEWARE: Found Authorization header (REDIRECT_HTTP_AUTHORIZATION): $authHeader");
        }
        // Method 4: Apache specific
        elseif (isset($_SERVER['HTTP_AUTHORIZATION'])) {
            $authHeader = $_SERVER['HTTP_AUTHORIZATION'];
            error_log("MIDDLEWARE: Found Authorization header (\$_SERVER): $authHeader");
        }
        // Method 5: Lowercase
        elseif (isset($headers['authorization'])) {
            $authHeader = $headers['authorization'];
            error_log("MIDDLEWARE: Found Authorization header (lowercase): $authHeader");
        }
        
        if (!$authHeader) {
            error_log("MIDDLEWARE: No Authorization header found in any method");
            Response::unauthorized('No authorization token provided');
        }
        
        // Extract token from Bearer
        $token = null;
        if (strpos($authHeader, 'Bearer ') === 0) {
            $token = substr($authHeader, 7);
        } else {
            $token = $authHeader;
        }
        
        error_log("MIDDLEWARE: Extracted token: $token");
        
        if (!$token) {
            error_log("MIDDLEWARE: Token extraction failed");
            Response::unauthorized('Invalid authorization token format');
        }

        try {
            $query = "SELECT id, name, email, role, status FROM users WHERE email = :email AND status = 'approved'";
            $stmt = $this->conn->prepare($query);
            $stmt->bindParam(':email', $token);
            $stmt->execute();

            if ($stmt->rowCount() > 0) {
                $user = $stmt->fetch(PDO::FETCH_ASSOC);
                error_log("MIDDLEWARE: User found: " . json_encode($user));
                return $user;
            } else {
                error_log("MIDDLEWARE: User not found for email: $token");
                Response::unauthorized('Invalid or unauthorized user');
            }
        } catch(PDOException $e) {
            error_log("MIDDLEWARE: Database error: " . $e->getMessage());
            Response::error('Database error: ' . $e->getMessage());
        }
    }

    // Check if user has specific role
    public function requireRole($user, $requiredRole) {
        if ($user['role'] !== $requiredRole && $user['role'] !== 'admin') {
            Response::forbidden('Access denied. Required role: ' . $requiredRole);
        }
        return $user;
    }

    // Check if user owns the resource
    public function requireOwnership($userId, $resourceOwnerId) {
        if ($userId != $resourceOwnerId) {
            Response::forbidden('Access denied. You do not own this resource.');
        }
    }

    // File upload validation
    public function validateFileUpload($file, $allowedTypes = ['jpg', 'jpeg', 'png', 'pdf'], $maxSize = 5242880) {
        if (!isset($file) || $file['error'] !== UPLOAD_ERR_OK) {
            Response::error('File upload failed');
        }

        $fileInfo = pathinfo($file['name']);
        $extension = strtolower($fileInfo['extension']);

        if (!in_array($extension, $allowedTypes)) {
            Response::error('Invalid file type. Allowed: ' . implode(', ', $allowedTypes));
        }

        if ($file['size'] > $maxSize) {
            Response::error('File size too large. Maximum: ' . ($maxSize / 1024 / 1024) . 'MB');
        }

        return true;
    }

    // Generate unique filename
    public function generateUniqueFilename($originalName) {
        $fileInfo = pathinfo($originalName);
        $extension = strtolower($fileInfo['extension']);
        return uniqid() . '_' . time() . '.' . $extension;
    }

    // Calculate distance between two coordinates (Haversine formula)
    public function calculateDistance($lat1, $lon1, $lat2, $lon2) {
        $earthRadius = 6371; // Earth's radius in kilometers

        $latDiff = deg2rad($lat2 - $lat1);
        $lonDiff = deg2rad($lon2 - $lon1);

        $a = sin($latDiff / 2) * sin($latDiff / 2) +
             cos(deg2rad($lat1)) * cos(deg2rad($lat2)) *
             sin($lonDiff / 2) * sin($lonDiff / 2);

        $c = 2 * atan2(sqrt($a), sqrt(1 - $a));
        $distance = $earthRadius * $c;

        return $distance;
    }
}
?>
