import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = 'http://10.144.57.86:90/agri_api';
  
  // Headers for API requests
  static Future<Map<String, String>> _getHeaders({bool includeAuth = true}) async {
    Map<String, String> headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    
    if (includeAuth) {
      final prefs = await SharedPreferences.getInstance();
      final userData = prefs.getString('user_data');
      print('🔐 [API] Getting auth headers...');
      print('🔐 [API] User data from prefs: $userData');
      
      if (userData != null) {
        final user = json.decode(userData);
        final email = user['email'];
        headers['Authorization'] = 'Bearer $email';
        print('🔐 [API] Authorization header set: Bearer $email');
      } else {
        print('🔐 [API] No user data found in preferences');
      }
    }
    
    return headers;
  }

  // Generic HTTP request method
  static Future<Map<String, dynamic>> _makeRequest(
    String method,
    String endpoint, {
    Map<String, dynamic>? body,
    bool includeAuth = true,
  }) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final headers = await _getHeaders(includeAuth: includeAuth);

    try {
      http.Response response;

      switch (method.toUpperCase()) {
        case 'GET':
          response = await http.get(url, headers: headers);
          break;
        case 'POST':
          response = await http.post(
            url,
            headers: headers,
            body: body != null ? json.encode(body) : null,
          );
          break;
        case 'PUT':
          response = await http.put(
            url,
            headers: headers,
            body: body != null ? json.encode(body) : null,
          );
          break;
        case 'DELETE':
          response = await http.delete(url, headers: headers);
          break;
        default:
          throw Exception('Unsupported HTTP method: $method');
      }

      final responseData = json.decode(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return responseData;
      } else {
        throw Exception(responseData['message'] ?? 'Request failed');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  // Authentication APIs
  static Future<Map<String, dynamic>> register(Map<String, dynamic> userData) async {
    return await _makeRequest('POST', '/auth/register.php', body: userData, includeAuth: false);
  }

  static Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await _makeRequest(
      'POST',
      '/auth/login.php',
      body: {'email': email, 'password': password},
      includeAuth: false,
    );
    
    // Store user session
    if (response['success']) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_token', response['data']['token']);
      await prefs.setString('user_data', json.encode(response['data']['user']));
    }
    
    return response;
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_token');
    await prefs.remove('user_data');
  }

  static Future<Map<String, dynamic>?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userData = prefs.getString('user_data');
    return userData != null ? json.decode(userData) : null;
  }

  // Owner APIs
  static Future<Map<String, dynamic>> addLand(Map<String, dynamic> landData) async {
    print('🌐 [API] addLand called with data: $landData');
    final response = await _makeRequest('POST', '/owner/add_land.php', body: landData);
    print('🌐 [API] addLand response: $response');
    return response;
  }

  static Future<Map<String, dynamic>> getLands() async {
    print('🌐 [API] getLands called');
    final response = await _makeRequest('GET', '/owner/get_lands.php');
    print('🌐 [API] getLands response: $response');
    
    // Handle both response formats for backward compatibility
    if (response['success'] == true) {
      if (response['lands'] != null) {
        return response;
      } else if (response['data'] != null && response['data']['lands'] != null) {
        return {
          'success': true,
          'lands': response['data']['lands'],
          'message': response['message'] ?? 'Lands retrieved successfully'
        };
      }
    }
    
    return response;
  }

  static Future<Map<String, dynamic>> getAvailableAgents() async {
    print('🌐 [API] getAvailableAgents called');
    final response = await _makeRequest('GET', '/owner/get_available_agents.php');
    print('🌐 [API] getAvailableAgents response: $response');
    return response;
  }

  static Future<Map<String, dynamic>> getAgentsByLandAddress() async {
    print('🌐 [API] getAgentsByLandAddress called');
    final response = await _makeRequest('GET', '/owner/get_agents_by_land_address.php');
    print('🌐 [API] getAgentsByLandAddress response: $response');
    return response;
  }

  static Future<Map<String, dynamic>> testDashboard() async {
    print('🌐 [API] testDashboard called');
    final response = await _makeRequest('GET', '/owner/test_dashboard.php');
    print('🌐 [API] testDashboard response: $response');
    return response;
  }

  static Future<Map<String, dynamic>> checkData() async {
    print('🌐 [API] checkData called');
    final response = await _makeRequest('GET', '/owner/check_data.php');
    print('🌐 [API] checkData response: $response');
    return response;
  }

  static Future<Map<String, dynamic>> createSession(Map<String, dynamic> sessionData) async {
    return await _makeRequest('POST', '/owner/create_session.php', body: sessionData);
  }

  static Future<Map<String, dynamic>> getNearbyAgents(int landId, {double radius = 50.0}) async {
    return await _makeRequest('GET', '/owner/get_nearby_agents.php?land_id=$landId&radius=$radius');
  }

  static Future<Map<String, dynamic>> assignAgent(int sessionId, int agentId) async {
    print('🌐 [API] assignAgent: sessionId=$sessionId agentId=$agentId');
    try {
      final url = Uri.parse('$baseUrl/owner/assign_agent.php');
      final headers = await _getHeaders();
      final body = json.encode({'session_id': sessionId, 'agent_id': agentId});
      print('🌐 [API] assignAgent URL: $url');
      print('🌐 [API] assignAgent body: $body');
      print('🌐 [API] assignAgent headers: $headers');

      final httpResponse = await http.post(url, headers: headers, body: body);
      print('🌐 [API] assignAgent HTTP status: ${httpResponse.statusCode}');
      print('🌐 [API] assignAgent raw body: ${httpResponse.body}');

      final data = json.decode(httpResponse.body);
      return data; // always return — let caller handle success/failure
    } catch (e, st) {
      print('🌐 [API] assignAgent exception: $e\n$st');
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getSessionDetails(int sessionId) async {
    return await _makeRequest('GET', '/owner/session_details.php?session_id=$sessionId');
  }

  static Future<Map<String, dynamic>> getSessions() async {
    print('🌐 [API] getSessions called');
    final response = await _makeRequest('GET', '/owner/get_sessions.php');
    print('🌐 [API] getSessions response: $response');
    return response;
  }

  static Future<Map<String, dynamic>> getMilestoneLogs(int milestoneId) async {
    return await _makeRequest('GET', '/owner/get_milestone_logs.php?milestone_id=$milestoneId');
  }

  static Future<Map<String, dynamic>> approveMilestone(int milestoneId) async {
    return await _makeRequest('POST', '/owner/approve_milestone.php', body: {
      'milestone_id': milestoneId,
    });
  }

  static Future<Map<String, dynamic>> rejectMilestone(int milestoneId, String remarks) async {
    return await _makeRequest('POST', '/owner/reject_milestone.php', body: {
      'milestone_id': milestoneId,
      'remarks': remarks,
    });
  }

  static Future<Map<String, dynamic>> startMilestone(int milestoneId, String description, double cost) async {
    return await _makeRequest('POST', '/agent/start_milestone.php', body: {
      'milestone_id': milestoneId,
      'planned_description': description,
      'planned_cost': cost,
    });
  }

  // Submit Owner Verification (multipart form with optional file)
  static Future<Map<String, dynamic>> submitOwnerVerification(
    Map<String, String> formData, {
    String? filePath,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('user_token') ?? '';

    final uri = Uri.parse('$baseUrl/owner/submit_verification.php');
    print('🌐 [API] submitOwnerVerification → URL: $uri');
    print('🌐 [API] token present: ${token.isNotEmpty} (length: ${token.length})');
    print('🌐 [API] fields: $formData');

    final request = http.MultipartRequest('POST', uri)
      ..headers['Authorization'] = 'Bearer $token'
      ..fields.addAll(formData);

    if (filePath != null && File(filePath).existsSync()) {
      print('🌐 [API] Attaching file: $filePath');
      request.files.add(await http.MultipartFile.fromPath('proof_file', filePath));
    } else if (filePath != null) {
      print('🌐 [API] ⚠️ File path given but file does not exist: $filePath');
    } else {
      print('🌐 [API] No file attached');
    }

    print('🌐 [API] Sending multipart request...');
    final streamedResponse = await request.send();
    final responseBody = await streamedResponse.stream.bytesToString();

    print('🌐 [API] HTTP status: ${streamedResponse.statusCode}');
    print('🌐 [API] Raw response body: $responseBody');

    Map<String, dynamic> responseData;
    try {
      responseData = json.decode(responseBody);
    } catch (e) {
      print('🌐 [API] ❌ JSON decode failed: $e');
      print('🌐 [API] Body was not valid JSON — likely a PHP error page');
      throw Exception('Server returned non-JSON response (HTTP ${streamedResponse.statusCode}). Check PHP error logs.');
    }

    print('🌐 [API] Parsed responseData: $responseData');

    if (streamedResponse.statusCode >= 200 && streamedResponse.statusCode < 300) {
      return responseData;
    } else {
      throw Exception(responseData['message'] ?? 'Verification submission failed (HTTP ${streamedResponse.statusCode})');
    }
  }

  // Agent APIs
  static Future<Map<String, dynamic>> getAssignedSessions({String status = 'all'}) async {
    return await _makeRequest('GET', '/agent/assigned_sessions.php?status=$status');
  }

  static Future<Map<String, dynamic>> acceptSession(int sessionId) async {
    return await _makeRequest('POST', '/agent/accept_session.php', body: {
      'session_id': sessionId,
    });
  }

  static Future<Map<String, dynamic>> rejectSession(int sessionId) async {
    print('🌐 [API] rejectSession: sessionId=$sessionId');
    try {
      final url = Uri.parse('$baseUrl/agent/reject_session.php');
      final headers = await _getHeaders();
      final body = json.encode({'session_id': sessionId});
      final httpResponse = await http.post(url, headers: headers, body: body);
      print('🌐 [API] rejectSession HTTP ${httpResponse.statusCode}: ${httpResponse.body}');
      return json.decode(httpResponse.body);
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> uploadMilestoneProof(
    int milestoneId,
    String notes, {
    String? imagePath,
    double? latitude,
    double? longitude,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final userData = prefs.getString('user_data');
    String token = '';
    if (userData != null) {
      final user = json.decode(userData);
      token = user['email'] ?? '';
    }

    final uri = Uri.parse('$baseUrl/agent/upload_milestone_proof.php');
    final request = http.MultipartRequest('POST', uri)
      ..headers['Authorization'] = 'Bearer $token'
      ..fields.addAll({
        'milestone_id': milestoneId.toString(),
        'notes': notes,
        if (latitude != null) 'latitude': latitude.toString(),
        if (longitude != null) 'longitude': longitude.toString(),
      });

    if (imagePath != null && File(imagePath).existsSync()) {
      request.files.add(await http.MultipartFile.fromPath('proof_image', imagePath));
    }

    final streamedResponse = await request.send();
    final responseBody = await streamedResponse.stream.bytesToString();
    
    Map<String, dynamic> responseData;
    try {
      responseData = json.decode(responseBody);
    } catch (e) {
      print('🌐 [API] JSON Decode Error: $e');
      print('🌐 [API] Raw Response: $responseBody');
      throw Exception('Server error (Invalid JSON). Raw: ${responseBody.length > 100 ? responseBody.substring(0, 100) + "..." : responseBody}');
    }

    if (streamedResponse.statusCode >= 200 && streamedResponse.statusCode < 300) {
      return responseData;
    } else {
      throw Exception(responseData['message'] ?? 'Upload failed (Status ${streamedResponse.statusCode})');
    }
  }

  static Future<Map<String, dynamic>> markMilestoneComplete(int milestoneId) async {
    return await _makeRequest('POST', '/agent/mark_milestone_complete.php', body: {
      'milestone_id': milestoneId,
    });
  }

  // Admin APIs
  static Future<Map<String, dynamic>> getPendingUsers({String role = 'all', String status = 'pending'}) async {
    return await _makeRequest('GET', '/admin/pending_users.php?role=$role&status=$status');
  }

  static Future<Map<String, dynamic>> approveUser(int userId, String action) async {
    return await _makeRequest('POST', '/admin/approve_user.php', body: {
      'user_id': userId,
      'action': action,
    });
  }

  static Future<Map<String, dynamic>> getAllSessions({
    String status = 'all',
    int page = 1,
    int limit = 20,
  }) async {
    return await _makeRequest(
      'GET',
      '/admin/all_sessions.php?status=$status&page=$page&limit=$limit',
    );
  }

  static Future<Map<String, dynamic>> getDashboardStats() async {
    return await _makeRequest('GET', '/admin/dashboard_stats.php');
  }

  static Future<Map<String, dynamic>> getAIRecommendations(int sessionId) async {
    return await _makeRequest('GET', '/admin/ai_recommendations.php?session_id=$sessionId');
  }

  static Future<Map<String, dynamic>> saveAIRecommendations(
    int sessionId,
    String recommendations,
  ) async {
    return await _makeRequest('POST', '/admin/ai_recommendations.php', body: {
      'session_id': sessionId,
      'recommendations': recommendations,
    });
  }

  // Verification APIs (Admin)
  static Future<Map<String, dynamic>> getPendingVerifications({String status = 'pending'}) async {
    return await _makeRequest('GET', '/admin/get_verifications.php?status=$status');
  }

  static Future<Map<String, dynamic>> reviewVerification(
    int verificationId,
    String action, {
    String? adminRemarks,
  }) async {
    return await _makeRequest('POST', '/admin/review_verification.php', body: {
      'verification_id': verificationId,
      'action': action,
      if (adminRemarks != null) 'admin_remarks': adminRemarks,
    });
  }
}
