import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/user.dart';
import '../../services/api_service.dart';
import 'session_details_screen.dart';

class MySessionsScreen extends StatefulWidget {
  final User user;
  
  const MySessionsScreen({
    super.key,
    required this.user,
  });

  @override
  State<MySessionsScreen> createState() => _MySessionsScreenState();
}

class _MySessionsScreenState extends State<MySessionsScreen> {
  List<dynamic> _sessions = [];
  List<dynamic> _availableAgents = [];
  bool _isLoading = true;
  bool _isAssigningAgent = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      print('🌱 [SESSIONS] Loading sessions...');
      final response = await ApiService.getSessions();
      
      print('🌱 [SESSIONS] API response: $response');
      
      if (response['success']) {
        setState(() {
          _sessions = response['data']['sessions'] ?? [];
          _isLoading = false;
        });
        print('🌱 [SESSIONS] Loaded ${_sessions.length} sessions');
        
        // Print debug info if available
        if (response['debug_info'] != null) {
          print('🌱 [SESSIONS] Debug info: ${response['debug_info']}');
        }
      } else {
        setState(() {
          _error = response['message'] ?? 'Failed to load sessions';
          _isLoading = false;
        });
        print('🌱 [SESSIONS] Error: ${response['message']}');
      }
    } catch (e) {
      print('🌱 [SESSIONS] Exception: $e');
      setState(() {
        _error = 'Error loading sessions: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadAvailableAgents() async {
    try {
      print('🌱 [SESSIONS] Loading available agents...');
      final response = await ApiService.getAvailableAgents();
      
      if (response['success']) {
        setState(() {
          _availableAgents = response['data']['agents'] ?? [];
        });
        print('🌱 [SESSIONS] Loaded ${_availableAgents.length} agents');
      } else {
        print('🌱 [SESSIONS] Failed to load agents: ${response['message']}');
      }
    } catch (e) {
      print('🌱 [SESSIONS] Error loading agents: $e');
    }
  }

  // dialogContext is passed so we correctly pop the dialog route (not the page)
  Future<void> _assignAgent(dynamic sessionId, dynamic agentId, BuildContext dialogContext) async {
    final int sid = int.parse(sessionId.toString());
    final int aid = int.parse(agentId.toString());
    print('🌱 [ASSIGN] Called: sessionId=$sid agentId=$aid');
    try {
      if (mounted) setState(() => _isAssigningAgent = true);

      final response = await ApiService.assignAgent(sid, aid);
      print('🌱 [ASSIGN] Response: $response');

      if (response['success'] == true) {
        if (dialogContext.mounted) Navigator.of(dialogContext).pop();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Agent assigned successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          _loadSessions();
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('❌ ${response['message'] ?? 'Failed to assign agent'}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e, st) {
      print('🌱 [ASSIGN] Exception: $e\n$st');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isAssigningAgent = false);
    }
  }

  void _showAgentAssignmentDialog(int sessionId) {
    List<dynamic>? dialogAgents; // null=loading, []=no agents, [..]=loaded

    showDialog(
      context: context,
      builder: (BuildContext dialogCtx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            if (dialogAgents == null) {
              dialogAgents = []; // prevent re-fetch on rebuild
              ApiService.getAvailableAgents().then((response) {
                print('🌱 [DIALOG] agents response: $response');
                setDialogState(() {
                  if (response['success'] == true) {
                    dialogAgents = response['data']['agents'] ?? [];
                  } else {
                    dialogAgents = [];
                  }
                });
              }).catchError((e) {
                print('🌱 [DIALOG] error: $e');
                setDialogState(() => dialogAgents = []);
              });
            }

            return Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header
                    Row(
                      children: [
                        const Icon(Icons.person_search, color: Color(0xFF4CAF50), size: 28),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text('Select an Agent',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(dialogCtx).pop(),
                        ),
                      ],
                    ),
                    const Divider(),
                    const SizedBox(height: 4),

                    // Body
                    dialogAgents == null
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 32),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        : dialogAgents!.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.symmetric(vertical: 32),
                                child: Center(
                                  child: Text(
                                    'No agents available right now.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: Colors.grey, fontSize: 14),
                                  ),
                                ),
                              )
                            : ConstrainedBox(
                                constraints: const BoxConstraints(maxHeight: 400),
                                child: ListView.separated(
                                  shrinkWrap: true,
                                  itemCount: dialogAgents!.length,
                                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                                  itemBuilder: (ctx, index) {
                                    final agent = dialogAgents![index];
                                    final bool isAvailable =
                                        agent['availability'] == true || agent['availability'] == 1;
                                    return Container(
                                      decoration: BoxDecoration(
                                        border: Border.all(color: Colors.grey.shade200),
                                        borderRadius: BorderRadius.circular(12),
                                        color: isAvailable ? Colors.green.shade50 : Colors.grey.shade50,
                                      ),
                                      padding: const EdgeInsets.all(12),
                                      child: Row(
                                        children: [
                                          // Avatar
                                          CircleAvatar(
                                            radius: 24,
                                            backgroundColor: isAvailable
                                                ? const Color(0xFF4CAF50)
                                                : Colors.grey,
                                            child: Text(
                                              (agent['name'] as String? ?? 'A')[0].toUpperCase(),
                                              style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 18),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          // Info
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  agent['name'] ?? 'Unknown',
                                                  style: const TextStyle(
                                                      fontWeight: FontWeight.bold, fontSize: 15),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  agent['phone'] ?? '',
                                                  style: TextStyle(
                                                      color: Colors.grey[700], fontSize: 13),
                                                ),
                                                const SizedBox(height: 2),
                                                Wrap(
                                                  crossAxisAlignment: WrapCrossAlignment.center,
                                                  spacing: 8,
                                                  runSpacing: 4,
                                                  children: [
                                                    Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        Icon(Icons.star, size: 13, color: Colors.amber[700]),
                                                        const SizedBox(width: 2),
                                                        Text('${agent['rating'] ?? 0}',
                                                            style: const TextStyle(fontSize: 12)),
                                                      ],
                                                    ),
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(
                                                          horizontal: 6, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: isAvailable
                                                            ? Colors.green
                                                            : Colors.grey,
                                                        borderRadius: BorderRadius.circular(8),
                                                      ),
                                                      child: Text(
                                                        isAvailable ? 'Available' : 'Busy',
                                                        style: const TextStyle(
                                                            color: Colors.white, fontSize: 11),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                          // Assign button
                                          const SizedBox(width: 8),
                                          ElevatedButton(
                                            onPressed: isAvailable
                                                ? () {
                                                    print('🌱 [DIALOG] Tapped Assign: agent ${agent['id']}');
                                                    _assignAgent(
                                                      sessionId,
                                                      agent['id'],
                                                      dialogCtx,
                                                    );
                                                  }
                                                : null,
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: const Color(0xFF4CAF50),
                                              foregroundColor: Colors.white,
                                              padding: const EdgeInsets.symmetric(
                                                  horizontal: 12, vertical: 8),
                                              shape: RoundedRectangleBorder(
                                                  borderRadius: BorderRadius.circular(8)),
                                            ),
                                            child: const Text('Assign',
                                                style: TextStyle(fontSize: 13)),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return const Color(0xFFEF6C00); // Orange
      case 'assigned':
        return const Color(0xFF1565C0); // Blue
      case 'ongoing':
        return const Color(0xFF00897B); // Teal
      case 'completed':
        return const Color(0xFF2E7D32); // Green
      case 'cancelled':
        return const Color(0xFFC62828); // Red
      default:
        return Colors.grey;
    }
  }

  String _formatStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending': return 'Pending';
      case 'assigned': return 'Assigned';
      case 'ongoing': return 'Ongoing';
      case 'completed': return 'Completed';
      case 'cancelled': return 'Cancelled';
      default: return status;
    }
  }

  String _formatDate(String? dateString) {
    if (dateString == null || dateString.isEmpty) return 'N/A';
    try {
      final date = DateTime.parse(dateString);
      return DateFormat('dd MMM yyyy').format(date);
    } catch (e) {
      return dateString ?? 'N/A';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F4),
      appBar: AppBar(
        title: Text(
          'My Sessions',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1B4D2E),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadSessions,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2E7D32)))
          : _error != null
              ? _buildErrorWidget()
              : _sessions.isEmpty
                  ? _buildEmptyState()
                  : _buildSessionsList(),
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline_rounded, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          Text(
            'Error loading sessions',
            style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w800, color: const Color(0xFF1B4D2E)),
          ),
          const SizedBox(height: 8),
          Text(
            _error ?? 'Unknown error',
            style: GoogleFonts.poppins(color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _loadSessions,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: const Icon(Icons.agriculture_rounded, size: 64, color: Color(0xFF2E7D32)),
          ),
          const SizedBox(height: 24),
          Text(
            'No Sessions Found',
            style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w800, color: const Color(0xFF1B4D2E)),
          ),
          const SizedBox(height: 8),
          Text(
            'Create your first farming session to get started',
            style: GoogleFonts.poppins(color: Colors.grey[500], fontSize: 14),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Create Session'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionsList() {
    return RefreshIndicator(
      onRefresh: _loadSessions,
      color: const Color(0xFF2E7D32),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        physics: const BouncingScrollPhysics(),
        itemCount: _sessions.length,
        itemBuilder: (context, index) {
          final session = _sessions[index];
          return _buildSessionCard(session);
        },
      ),
    );
  }

  Widget _buildSessionCard(Map<String, dynamic> session) {
    final land = session['land'] as Map? ?? {};
    final agent = session['agent'] as Map?;
    final progress = session['progress'] as Map? ?? {};
    final statusColor = _getStatusColor(session['status']);

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SessionDetailsScreen(
              user: widget.user,
              sessionId: session['id'],
            ),
          ),
        ),
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _formatStatus(session['status']).toUpperCase(),
                      style: GoogleFonts.poppins(
                        color: statusColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  Text(
                    '#${session['id']}',
                    style: GoogleFonts.poppins(
                      color: Colors.grey[400],
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Crop and Land Info
              Text(
                session['crop_type'] ?? 'Unknown Crop',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF1B4D2E),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.landscape_rounded, size: 16, color: Colors.grey[500]),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      land['name'] ?? 'Unknown Field',
                      style: GoogleFonts.poppins(
                        color: Colors.grey[600],
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(Icons.calendar_today_rounded, size: 14, color: Colors.grey[500]),
                  const SizedBox(width: 6),
                  Text(
                    _formatDate(session['created_at']),
                    style: GoogleFonts.poppins(
                      color: Colors.grey[600],
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Progress Bar
              if (agent != null && progress.isNotEmpty) ...[
                Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Progress',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1B4D2E),
                          ),
                        ),
                        Text(
                          '${((progress['completed_milestones'] ?? 0) / (progress['total_milestones'] ?? 1) * 100).toInt()}%',
                          style: GoogleFonts.poppins(
                            color: statusColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (progress['total_milestones'] ?? 0) > 0
                            ? (progress['completed_milestones'] ?? 0) / (progress['total_milestones'] ?? 1)
                            : 0.0,
                        minHeight: 8,
                        backgroundColor: const Color(0xFFF1F8E9),
                        valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${progress['completed_milestones'] ?? 0} of ${progress['total_milestones'] ?? 0} milestones completed',
                        style: GoogleFonts.poppins(
                          color: Colors.grey[500],
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],

              // Separator
              Container(height: 1, color: const Color(0xFFF4F6F4)),
              const SizedBox(height: 16),

              // Agent Info / Action
              if (agent != null) ...[
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFE8F5E9), width: 2),
                      ),
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: const Color(0xFF2E7D32),
                        child: Text(
                          (agent['name'] as String? ?? 'A')[0].toUpperCase(),
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            agent['name'] ?? 'Unknown Agent',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: const Color(0xFF1B4D2E),
                            ),
                          ),
                          Row(
                            children: [
                              Icon(Icons.star_rounded, size: 14, color: Colors.amber[600]),
                              const SizedBox(width: 4),
                              Text(
                                '${agent['rating'] ?? 0} Rating',
                                style: GoogleFonts.poppins(
                                  color: Colors.grey[500],
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey[300]),
                  ],
                ),
              ] else ...[
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3E0),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.person_search_rounded, size: 20, color: Color(0xFFEF6C00)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Assigned soon...',
                        style: GoogleFonts.poppins(
                          color: Colors.grey[500],
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _isAssigningAgent ? null : () => _showAgentAssignmentDialog(session['id']),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2E7D32),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isAssigningAgent
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : Text(
                              'Assign',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
