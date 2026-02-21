import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../../models/user.dart';
import '../shared/agreement_screen.dart';
import '../shared/final_report_screen.dart';
import '../../widgets/milestone_progress_tracker.dart';

class SessionDetailsScreen extends StatefulWidget {
  final User user;
  final int sessionId;
  
  const SessionDetailsScreen({
    super.key,
    required this.user,
    required this.sessionId,
  });

  @override
  State<SessionDetailsScreen> createState() => _SessionDetailsScreenState();
}

class _SessionDetailsScreenState extends State<SessionDetailsScreen> {
  Map<String, dynamic>? _sessionData;
  List<dynamic> _milestoneLogs = [];
  bool _isLoading = true;
  bool _isLoadingLogs = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSessionDetails();
  }

  Future<void> _loadSessionDetails() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final response = await ApiService.getSessionDetails(widget.sessionId);
      
      if (response['success']) {
        setState(() {
          _sessionData = response['data'];
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = response['message'] ?? 'Failed to load session details';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Error loading session details: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMilestoneLogs(int milestoneId) async {
    try {
      setState(() {
        _isLoadingLogs = true;
      });

      final response = await ApiService.getMilestoneLogs(milestoneId);
      
      if (response['success']) {
        setState(() {
          _milestoneLogs = response['logs'] ?? [];
          _isLoadingLogs = false;
        });
      } else {
        setState(() {
          _isLoadingLogs = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(response['message'] ?? 'Failed to load logs')),
        );
      }
    } catch (e) {
      setState(() {
        _isLoadingLogs = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading logs: $e')),
      );
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'in_progress':
        return Colors.blue;
      case 'completed':
        return Colors.green;
      case 'approved':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  String _formatStatus(String status) {
    switch (status) {
      case 'pending':
        return 'Pending';
      case 'in_progress':
        return 'In Progress';
      case 'completed':
        return 'Completed';
      case 'approved':
        return 'Approved';
      default:
        return status;
    }
  }

  String _formatDate(String? dateString) {
    if (dateString == null || dateString.isEmpty) return 'N/A';
    try {
      final date = DateTime.parse(dateString);
      return DateFormat('dd MMM yyyy, hh:mm a').format(date);
    } catch (e) {
      return dateString;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_sessionData?['crop_type'] ?? 'Session Details'),
        backgroundColor: const Color(0xFF4CAF50),
        foregroundColor: Colors.white,
        actions: [
          if (_sessionData != null &&
              (_sessionData!['status'] == 'ongoing' || _sessionData!['status'] == 'completed'))
            IconButton(
              tooltip: 'View Agreement',
              icon: const Icon(Icons.description_rounded),
              onPressed: () {
                // Enrich session data with owner info from logged-in user
                final enriched = Map<String, dynamic>.from(_sessionData!);
                enriched['owner'] ??= {
                  'name': widget.user.name,
                  'phone': widget.user.phone,
                  'email': widget.user.email,
                };
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AgreementScreen(session: enriched),
                  ),
                );
              },
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadSessionDetails,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildErrorWidget()
              : _sessionData == null
                  ? const Center(child: Text('No session data found'))
                  : _buildSessionContent(),
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          Text(
            'Error loading session',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            _error ?? 'Unknown error',
            style: const TextStyle(color: Colors.grey),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadSessionDetails,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionContent() {
    final session = _sessionData!;
    final milestones = session['milestones'] as List? ?? [];
    final land = session['land'] as Map? ?? {};
    final agent = session['agent'] as Map?;
    final progress = session['progress'] as Map? ?? {};

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Session Header Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: _getStatusColor(session['status']),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _formatStatus(session['status']),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Session #${session['id']}',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    session['crop_type'] ?? 'Unknown Crop',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Started: ${_formatDate(session['created_at'])}',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Land Information
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '📍 Land Information',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow('Land Name', land['name'] ?? 'N/A'),
                  _buildInfoRow('Size', '${land['size'] ?? 0} hectares'),
                  _buildInfoRow('Soil Type', land['soil_type'] ?? 'N/A'),
                  _buildInfoRow('Address', land['address'] ?? 'N/A'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Agent Information (if assigned)
          if (agent != null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '👤 Assigned Agent',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow('Name', agent['name'] ?? 'N/A'),
                    _buildInfoRow('Phone', agent['phone'] ?? 'N/A'),
                    _buildInfoRow('Rating', '${agent['rating'] ?? 0} ⭐'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Financial Information
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '💰 Financial Information',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow('Budget', '₹${session['budget']?.toStringAsFixed(2) ?? '0'}'),
                  _buildInfoRow('Expected Yield', '${session['expected_yield'] ?? 0} tons'),
                  _buildInfoRow('Expected Profit', '₹${session['expected_profit']?.toStringAsFixed(2) ?? '0'}'),
                  _buildInfoRow('Duration', '${session['duration_days'] ?? 0} days'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Progress Overview
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '📊 Progress Overview',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (milestones.isNotEmpty)
                    MilestoneProgressTracker(
                      milestones: milestones,
                      onMilestoneTap: (index) {
                        // Optional: scroll to milestone
                      },
                    ),
                  if (progress.isNotEmpty) ...[
                    _buildProgressBar(
                      'Overall Completion',
                      milestones.isEmpty ? 0.0 : (progress['completed_milestones'] ?? 0) / milestones.length,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Milestones Section
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '🎯 Milestones & Progress',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_sessionData != null && (_sessionData!['status'] == 'ongoing' || _sessionData!['status'] == 'completed')) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => FinalReportScreen(session: _sessionData!),
                            ),
                          );
                        },
                        icon: const Icon(Icons.description_outlined),
                        label: const Text('View Result Summary Report'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue[700],
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  milestones.isEmpty
                      ? const Text('No milestones found')
                      : ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: milestones.length,
                          itemBuilder: (context, index) {
                            final milestone = milestones[index];
                            return _buildMilestoneCard(milestone);
                          },
                        ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey[600],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar(String label, double progress) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: progress,
          backgroundColor: Colors.grey[300],
          valueColor: AlwaysStoppedAnimation<Color>(
            progress >= 1.0 ? Colors.green : const Color(0xFF4CAF50),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${(progress * 100).toInt()}% Complete',
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildMilestoneCard(Map<String, dynamic> milestone) {
    final status = milestone['status'] as String? ?? 'pending';
    final isCompleted = status == 'completed' || status == 'approved';
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isCompleted ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: _getStatusColor(status),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    milestone['title'] ?? 'Milestone',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getStatusColor(status),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _formatStatus(status),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              milestone['description'] ?? 'No description',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
            if (milestone['agent_planned_description'] != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.withOpacity(0.1)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.assignment, size: 14, color: Colors.blue),
                        SizedBox(width: 6),
                        Text(
                          'Agent Planned Tasks:',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blue),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      milestone['agent_planned_description'],
                      style: const TextStyle(fontSize: 13, color: Colors.black87),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.currency_rupee, size: 14, color: Colors.blue),
                        const SizedBox(width: 4),
                        Text(
                          'Estimated Cost: ₹${milestone['agent_planned_cost']?.toStringAsFixed(2) ?? '0'}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.blue),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Owner Budget: ₹${milestone['payment_amount']?.toStringAsFixed(2) ?? '0'}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF4CAF50),
                    ),
                  ),
                ),
                if (milestone['log_count'] > 0)
                  TextButton.icon(
                    onPressed: () => _showMilestoneLogs(milestone['id']),
                    icon: const Icon(Icons.visibility, size: 16),
                    label: Text('View ${milestone['log_count']} Proofs'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF4CAF50),
                    ),
                  ),
              ],
            ),
            if (milestone['completed_at'] != null) ...[
              const SizedBox(height: 8),
              Text(
                'Completed: ${_formatDate(milestone['completed_at'])}',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                ),
              ),
            ],

            // Action Buttons for Owners
            if (status == 'completed') ...[
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showRejectDialog(milestone['id']),
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('Reject'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: () => _approveMilestone(milestone['id']),
                      icon: const Icon(Icons.payment, size: 18),
                      label: const Text('Approve & Pay'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4CAF50),
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],

            if (milestone['owner_remarks'] != null && status == 'in_progress') ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.05),
                  border: Border.all(color: Colors.red.withOpacity(0.2)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.feedback, size: 14, color: Colors.red),
                        SizedBox(width: 6),
                        Text(
                          'Your Remarks:',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.red),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      milestone['owner_remarks'],
                      style: const TextStyle(fontSize: 13, color: Colors.black87),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _approveMilestone(int milestoneId) async {
    try {
      final response = await ApiService.approveMilestone(milestoneId);
      if (response['success']) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Milestone approved & payment processed!')),
        );
        _loadSessionDetails();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  void _showRejectDialog(int milestoneId) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Milestone'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Enter reason for rejection...',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please provide remarks')),
                );
                return;
              }
              Navigator.pop(context);
              _rejectMilestone(milestoneId, controller.text.trim());
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }

  Future<void> _rejectMilestone(int milestoneId, String remarks) async {
    try {
      final response = await ApiService.rejectMilestone(milestoneId, remarks);
      if (response['success']) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Milestone rejected. Agent notified.')),
        );
        _loadSessionDetails();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  void _showMilestoneLogs(int milestoneId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        builder: (context, scrollController) => Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Text(
                '📸 Agent Proof of Work',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: _isLoadingLogs
                    ? const Center(child: CircularProgressIndicator())
                    : _milestoneLogs.isEmpty
                        ? const Center(child: Text('No proof of work uploaded yet'))
                        : ListView.builder(
                            controller: scrollController,
                            itemCount: _milestoneLogs.length,
                            itemBuilder: (context, index) {
                              final log = _milestoneLogs[index];
                              return _buildLogCard(log);
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
    
    _loadMilestoneLogs(milestoneId);
  }

  Widget _buildLogCard(Map<String, dynamic> log) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color(0xFF4CAF50),
                  child: const Icon(
                    Icons.person,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        log['agent_name'] ?? 'Unknown Agent',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _formatDate(log['timestamp']),
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (log['notes'] != null && log['notes'].isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                log['notes'],
                style: const TextStyle(fontSize: 14),
              ),
            ],
            if (log['proof_image'] != null && log['proof_image'].isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                height: 200,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    'http://10.144.57.86:90/agri_api/${log['proof_image']}',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: Colors.grey[200],
                        child: const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.broken_image, size: 48, color: Colors.grey),
                              Text('Image not available'),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
            if (log['latitude'] != null && log['longitude'] != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.location_on, size: 14, color: Colors.red),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Geo-tag: ${log['latitude'].toStringAsFixed(6)}, ${log['longitude'].toStringAsFixed(6)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[700],
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
