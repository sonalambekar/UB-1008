import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/api_service.dart';
import '../../models/user.dart';
import '../../theme/app_theme.dart';
import '../auth/login_screen.dart';
import '../shared/agreement_screen.dart';
import '../shared/final_report_screen.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import '../../widgets/milestone_progress_tracker.dart';

class AgentDashboard extends StatefulWidget {
  final User user;
  
  const AgentDashboard({
    super.key,
    required this.user,
  });

  @override
  State<AgentDashboard> createState() => _AgentDashboardState();
}

class _AgentDashboardState extends State<AgentDashboard> {
  int _selectedIndex = 0;
  Map<String, dynamic>? _dashboardStats;
  List<dynamic> _sessions = [];
  bool _isLoadingSessions = false;

  @override
  void initState() {
    super.initState();
    _loadDashboardStats();
    _checkLocationPermissions();
  }

  Future<void> _checkLocationPermissions() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      print('📍 [GPS] Location services are disabled.');
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        print('📍 [GPS] Location permissions are denied');
        return;
      }
    }
    
    if (permission == LocationPermission.deniedForever) {
      print('📍 [GPS] Location permissions are permanently denied.');
      return;
    }
    print('📍 [GPS] Location permissions granted.');
  }

  Future<void> _loadDashboardStats() async {
    setState(() => _isLoadingSessions = true);
    try {
      final response = await ApiService.getAssignedSessions();
      print('💼 [AGENT] getAssignedSessions: $response');
      if (response['success'] == true) {
        final sessions = (response['data']['sessions'] as List<dynamic>?) ?? [];
        if (mounted) {
          setState(() {
            _sessions = sessions;
            _dashboardStats = {
              'total_sessions': sessions.length,
              'active_sessions': sessions.where((s) => s['status'] == 'ongoing').length,
              'completed_sessions': sessions.where((s) => s['status'] == 'completed').length,
              'pending_sessions': sessions.where((s) => s['status'] == 'assigned').length,
              'total_earnings': 125000,
            };
          });
        }
      }
    } catch (e) {
      print('Error loading dashboard stats: $e');
    } finally {
      if (mounted) setState(() => _isLoadingSessions = false);
    }
  }

  Future<void> _logout() async {
    await ApiService.logout();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      _buildHomeTab(),
      _buildSessionsTab(),
      _buildProfileTab(),
    ];

    final userName = widget.user.name;
    final initials = userName.isNotEmpty ? userName[0].toUpperCase() : 'A';
    final tabTitles = ['Hello, $userName', 'My Sessions', 'My Profile'];
    final tabSubs = ['Agriculture Agent', 'Assigned sessions', 'Manage your account'];

    return Scaffold(
      backgroundColor: KrishiColors.pageBg,
      body: pages[_selectedIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 16,
                offset: const Offset(0, -4))
          ],
          borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20), topRight: Radius.circular(20)),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20), topRight: Radius.circular(20)),
          child: BottomNavigationBar(
            currentIndex: _selectedIndex,
            onTap: (i) => setState(() => _selectedIndex = i),
            type: BottomNavigationBarType.fixed,
            selectedItemColor: KrishiColors.forestGreen,
            unselectedItemColor: KrishiColors.hintText,
            selectedLabelStyle:
                GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600),
            unselectedLabelStyle: GoogleFonts.poppins(fontSize: 11),
            backgroundColor: Colors.white,
            elevation: 0,
            items: const [
              BottomNavigationBarItem(
                  icon: Icon(Icons.home_outlined),
                  activeIcon: Icon(Icons.home_rounded),
                  label: 'Home'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.grass_outlined),
                  activeIcon: Icon(Icons.grass_rounded),
                  label: 'Sessions'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.person_outline_rounded),
                  activeIcon: Icon(Icons.person_rounded),
                  label: 'Profile'),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildHomeTab() {
    final total  = _dashboardStats?['total_sessions']   ?? 0;
    final active = _dashboardStats?['active_sessions']  ?? 0;
    final done   = _dashboardStats?['completed_sessions'] ?? 0;
    final pending= _dashboardStats?['pending_sessions'] ?? 0;
    final userName = widget.user.name;
    final now = DateTime.now();
    final hour = now.hour;
    final greeting = hour < 12 ? 'Good Morning' : hour < 17 ? 'Good Afternoon' : 'Good Evening';
    final dayNames = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
    final monthNames = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    final dateStr = '${dayNames[now.weekday-1]}, ${now.day} ${monthNames[now.month-1]} ${now.year}';

    return Container(
      color: const Color(0xFFF4F6F4),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Consolidated Premium Green Header ────────────────────────────
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1B4D2E), Color(0xFF2E7D32)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(36),
                  bottomRight: Radius.circular(36),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // User Info Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Hello, $greeting',
                                  style: GoogleFonts.poppins(
                                      color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
                              Text(userName,
                                  style: GoogleFonts.poppins(
                                      color: Colors.white,
                                      fontSize: 24,
                                      fontWeight: FontWeight.w700)),
                              Row(
                                children: [
                                  Text(dateStr,
                                      style: GoogleFonts.poppins(
                                          color: Colors.white54, fontSize: 11)),
                                  const SizedBox(width: 8),
                                  const Icon(Icons.star_rounded, size: 12, color: KrishiColors.goldenWheat),
                                  const SizedBox(width: 2),
                                  Text(widget.user.rating.toStringAsFixed(1),
                                      style: GoogleFonts.poppins(
                                          color: KrishiColors.goldenWheat, fontSize: 11, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ],
                          ),
                          // Premium Profile avatar
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white24, width: 1),
                            ),
                            child: CircleAvatar(
                              radius: 26,
                              backgroundColor: Colors.white.withOpacity(0.15),
                              child: Text(userName.isNotEmpty ? userName[0].toUpperCase() : 'A',
                                  style: GoogleFonts.poppins(
                                      color: Colors.white, fontWeight: FontWeight.w700, fontSize: 20)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Search Bar - Professional
                      Container(
                        height: 48,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.search_rounded, color: Colors.white60, size: 20),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text('Search fields, sessions...',
                                  style: GoogleFonts.poppins(color: Colors.white38, fontSize: 13)),
                            ),
                            const Icon(Icons.mic_none_rounded, color: Colors.white60, size: 20),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // ── Overview Card (weather-style) ───────────────────────
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1B4D2E), Color(0xFF2E7D32)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF2E7D32).withOpacity(0.4),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                 Text('Agriculture Agent  •  Dashboard',
                                    style: GoogleFonts.poppins(
                                        color: Colors.white60, fontSize: 11, fontWeight: FontWeight.w500)),
                                const SizedBox(height: 4),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text('$total',
                                        style: GoogleFonts.poppins(
                                            color: Colors.white,
                                            fontSize: 44,
                                            fontWeight: FontWeight.w800,
                                            height: 1)),
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 6, left: 4),
                                      child: Text('Sessions',
                                          style: GoogleFonts.poppins(
                                              color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w500)),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            // Watermark Icon circle
                            Container(
                              width: 76,
                              height: 76,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Icon(Icons.eco_rounded,
                                  color: Colors.white, size: 38),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          height: 1,
                          color: Colors.white.withOpacity(0.15),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            _refStatPill(Icons.play_arrow_rounded,
                                '$active', 'Active',   Colors.greenAccent),
                            const SizedBox(width: 16),
                            _refStatPill(Icons.check_rounded,
                                '$done',  'Done',     Colors.amber),
                            const SizedBox(width: 16),
                            _refStatPill(Icons.hourglass_top_rounded,
                                '$pending','Pending',  Colors.lightBlue),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Quick Actions (like "Invest by Category") ───────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Quick Actions',
                          style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF1A2E1A))),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _refCategoryAction(
                        icon: Icons.grass_rounded,
                        label: 'Sessions',
                        iconBg: const Color(0xFFE8F5E9),
                        iconColor: const Color(0xFF2E7D32),
                        onTap: () => setState(() => _selectedIndex = 1),
                      ),
                      _refCategoryAction(
                        icon: Icons.toggle_on_rounded,
                        label: 'Available',
                        iconBg: const Color(0xFFFFF8E1),
                        iconColor: const Color(0xFFF9A825),
                        onTap: () {},
                      ),
                      _refCategoryAction(
                        icon: Icons.bar_chart_rounded,
                        label: 'Reports',
                        iconBg: const Color(0xFFE8EAF6),
                        iconColor: const Color(0xFF3949AB),
                        onTap: () {},
                      ),
                      _refCategoryAction(
                        icon: Icons.person_rounded,
                        label: 'Profile',
                        iconBg: const Color(0xFFFCE4EC),
                        iconColor: const Color(0xFFE91E63),
                        onTap: () => setState(() => _selectedIndex = 2),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // ── Assigned Sessions ────────────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Assigned Sessions',
                          style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF1A2E1A))),
                      GestureDetector(
                        onTap: () => setState(() => _selectedIndex = 1),
                        child: Text('View all',
                            style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: const Color(0xFF2E7D32),
                                fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  _isLoadingSessions
                      ? const Center(
                          child: CircularProgressIndicator(
                              color: Color(0xFF2E7D32)))
                      : _sessions.isEmpty
                          ? _buildRefEmptyState()
                          : Column(
                              children: _sessions
                                  .take(4)
                                  .map((s) => _buildRefSessionCard(s))
                                  .toList(),
                            ),

                  const SizedBox(height: 100),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _refStatPill(IconData icon, String value, String label, Color color) {
    return Row(
      children: [
        Icon(icon, color: color, size: 16),
        const SizedBox(width: 4),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value,
                style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    height: 1.1)),
            Text(label,
                style: GoogleFonts.poppins(
                    color: Colors.white60, fontSize: 10)),
          ],
        ),
      ],
    );
  }

  Widget _refCategoryAction({
    required IconData icon,
    required String label,
    required Color iconBg,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: iconColor.withOpacity(0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: iconColor, size: 28),
          ),
          const SizedBox(height: 10),
          Text(label,
              style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1B4D2E))),
        ],
      ),
    );
  }

  Widget _buildRefSessionCard(Map<String, dynamic> session) {
    final status = session['status']?.toString() ?? 'unknown';
    final crop   = session['crop_type'] ?? 'Farming Session';
    final landId = session['land_id'] ?? '-';
    final date   = session['start_date'] ?? 'TBD';

    final Color accentColor;
    final IconData statusIcon;
    switch (status) {
      case 'ongoing':
        accentColor = const Color(0xFF2E7D32);
        statusIcon  = Icons.play_arrow_rounded;
        break;
      case 'completed':
        accentColor = const Color(0xFFF9A825);
        statusIcon  = Icons.check_circle_rounded;
        break;
      case 'assigned':
        accentColor = const Color(0xFF1565C0);
        statusIcon  = Icons.assignment_rounded;
        break;
      default:
        accentColor = Colors.grey;
        statusIcon  = Icons.hourglass_empty_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Row(
            children: [
              // Colored left accent bar - rounded
              Container(
                width: 6,
                height: 84,
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(24),
                    bottomLeft: Radius.circular(24),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              // Icon block
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(statusIcon, color: accentColor, size: 26),
              ),
              const SizedBox(width: 16),
              // Main content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(crop,
                        style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1B4D2E))),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on_rounded, size: 12, color: Color(0xFF7A8A7A)),
                        const SizedBox(width: 4),
                        Text('Field #$landId',
                            style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: const Color(0xFF7A8A7A),
                                fontWeight: FontWeight.w500)),
                        const SizedBox(width: 12),
                        const Icon(Icons.access_time_rounded, size: 12, color: Color(0xFF7A8A7A)),
                        const SizedBox(width: 4),
                        Text(date,
                            style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: const Color(0xFF7A8A7A),
                                fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ],
                ),
              ),
              // Status Badge
              Container(
                margin: const EdgeInsets.only(right: 16),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: GoogleFonts.poppins(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                      letterSpacing: 0.8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRefEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(36),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.grass_rounded,
                color: Color(0xFF2E7D32), size: 36),
          ),
          const SizedBox(height: 16),
          Text('No sessions yet',
              style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: const Color(0xFF1A2E1A))),
          const SizedBox(height: 6),
          Text('Assigned sessions will appear here',
              style: GoogleFonts.poppins(
                  fontSize: 12, color: const Color(0xFF7A8A7A)),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }







  Widget _buildSessionsTab() {
    if (_isLoadingSessions) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_sessions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.05),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.grass_rounded, size: 48, color: Colors.green.withOpacity(0.3)),
              ),
              const SizedBox(height: 24),
              Text('No sessions assigned yet',
                  style: GoogleFonts.poppins(fontSize: 18, color: const Color(0xFF1B4D2E), fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text('Check back later for new assignments or refresh to update.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[600])),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: _loadDashboardStats,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Refresh Dashboard'),
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadDashboardStats,
      color: const Color(0xFF4CAF50),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _sessions.length,
        itemBuilder: (context, index) {
          final session = _sessions[index];
          return _buildSessionCard(session);
        },
      ),
    );
  }

  Widget _buildSessionCard(Map<String, dynamic> session) {
    final status = (session['status'] as String? ?? 'unknown').toLowerCase();
    final land = (session['land'] as Map<String, dynamic>?) ?? {};
    final owner = (session['owner'] as Map<String, dynamic>?) ?? {};
    final milestones = (session['milestone_stats'] as Map<String, dynamic>?) ?? {};
    final sessionId = (session['id'] as int?) ?? 0;

    Color statusColor = Colors.grey;
    IconData statusIcon = Icons.help_outline;

    if (status == 'assigned') {
      statusColor = Colors.orange;
      statusIcon = Icons.assignment_ind_rounded;
    } else if (status == 'ongoing') {
      statusColor = Colors.blue;
      statusIcon = Icons.sync_rounded;
    } else if (status == 'completed') {
      statusColor = Colors.green;
      statusIcon = Icons.check_circle_rounded;
    } else if (status == 'rejected') {
      statusColor = Colors.red;
      statusIcon = Icons.cancel_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Header with Accent
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.05),
                border: Border(left: BorderSide(color: statusColor, width: 6)),
              ),
              child: Row(
                children: [
                  Icon(statusIcon, color: statusColor, size: 20),
                  const SizedBox(width: 10),
                  Text(
                    status.toUpperCase(),
                    style: GoogleFonts.poppins(
                        fontSize: 11, fontWeight: FontWeight.w800, color: statusColor, letterSpacing: 1),
                  ),
                  const Spacer(),
                  if (session['is_urgent'] == true)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.priority_high_rounded, size: 12, color: Colors.red),
                          const SizedBox(width: 4),
                          Text('URGENT',
                              style: GoogleFonts.poppins(
                                  fontSize: 10, color: Colors.red, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Crop & Land Title
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            session['crop_type'] ?? 'Unknown Crop',
                            style: GoogleFonts.poppins(
                                fontSize: 18, fontWeight: FontWeight.w800, color: const Color(0xFF1B4D2E)),
                          ),
                          Text(
                            land['name'] ?? 'No land info',
                            style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[600]),
                          ),
                        ],
                      ),
                      // Budget Badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          session['budget_min'] != null
                              ? '₹${session['budget_min']} - ₹${session['budget_max']}'
                              : '₹${session['budget'] ?? 0}',
                          style: GoogleFonts.poppins(
                              fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF2E7D32)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  
                  // Details Grid/Rows
                  _buildRefDetailRow(Icons.location_on_rounded, land['address'] ?? 'No address', Colors.red[400]!),
                  const SizedBox(height: 10),
                  _buildRefDetailRow(Icons.landscape_rounded, '${land['size'] ?? 0} ha  •  ${land['soil_type'] ?? 'N/A'} soil', Colors.brown[400]!),
                  const SizedBox(height: 10),
                  _buildRefDetailRow(Icons.person_rounded, 'Owner: ${owner['name'] ?? 'N/A'} • ${owner['phone'] ?? ''}', Colors.blue[600]!),
                  const SizedBox(height: 10),
                  _buildRefDetailRow(Icons.calendar_today_rounded, 
                      'Start: ${session['preferred_start_date'] ?? 'Flexible'} • Deadline: ${session['harvest_deadline'] ?? 'TBD'}', 
                      const Color(0xFF5E35B1)),

                  // Special Instructions if any
                  if ((session['special_instructions'] as String?)?.isNotEmpty == true) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.amber.withOpacity(0.2)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline_rounded, size: 16, color: Colors.amber),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              session['special_instructions'],
                              style: GoogleFonts.poppins(fontSize: 12, color: Colors.black87),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Milestone Progress Tracking
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Milestone Progress',
                          style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF1B4D2E))),
                      if ((milestones['pending'] ?? 0) + (milestones['active'] ?? 0) + (milestones['completed'] ?? 0) > 0)
                        Text(
                          '${milestones['completed'] ?? 0}/${(milestones['pending'] ?? 0) + (milestones['active'] ?? 0) + (milestones['completed'] ?? 0)} done',
                          style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600]),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  
                  if (session['milestones'] != null && (session['milestones'] as List).isNotEmpty)
                    MilestoneProgressTracker(
                      milestones: session['milestones'] as List,
                      onMilestoneTap: (idx) {
                        final ms = (session['milestones'] as List)[idx];
                        if (ms['status'] == 'pending') {
                          _showPlanMilestoneDialog(ms);
                        } else if (ms['status'] == 'in_progress') {
                          _showCompleteMilestoneDialog(ms);
                        }
                      },
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          _refStatChip('Pending', milestones['pending'] ?? 0, Colors.orange),
                          const SizedBox(width: 8),
                          _refStatChip('Active', milestones['active'] ?? 0, Colors.blue),
                          const SizedBox(width: 8),
                          _refStatChip('Done', milestones['completed'] ?? 0, Colors.green),
                        ],
                      ),
                    ),

                  // Actions
                  const SizedBox(height: 24),
                  if (status == 'ongoing' || status == 'completed')
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => FinalReportScreen(session: session)),
                          );
                        },
                        icon: const Icon(Icons.analytics_rounded, size: 18),
                        label: const Text('View Detailed Report'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue[600],
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                      ),
                    ),

                  if (status == 'assigned')
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _confirmRejectSession(sessionId),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                              side: const BorderSide(color: Colors.red),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text('Reject'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: () => _acceptSession(sessionId),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2E7D32),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 2,
                            ),
                            child: const Text('Accept & Start'),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRefDetailRow(IconData icon, String text, Color color) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text,
              style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[700], fontWeight: FontWeight.w500)),
        ),
      ],
    );
  }

  Widget _refStatChip(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text('$count $label',
          style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
    );
  }

  Future<void> _acceptSession(int sessionId) async {
    try {
      final response = await ApiService.acceptSession(sessionId);
      if (response['success'] == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('\u2705 Session accepted! Generating agreement...'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );

          // Find the session from the list and enrich with agent info
          final sessionData = _sessions.firstWhere(
            (s) => s['id'] == sessionId,
            orElse: () => <String, dynamic>{},
          ) as Map<String, dynamic>;

          final enriched = Map<String, dynamic>.from(sessionData);
          // Add agent info from logged-in user
          enriched['agent'] ??= {
            'name': widget.user.name,
            'phone': widget.user.phone,
            'email': widget.user.email,
            'rating': widget.user.rating,
          };
          // Ensure milestones key exists (may be empty from sessions list)
          enriched['milestones'] ??= [];

          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AgreementScreen(session: enriched),
            ),
          );

          _loadDashboardStats();
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('\u274c ${response['message'] ?? 'Failed to accept session'}'), backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    }
  }

  void _confirmRejectSession(int sessionId) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Reject Session'),
        content: const Text('Are you sure you want to reject this session? It will be returned to the owner so they can find another agent.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogCtx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(dialogCtx).pop();
              await _rejectSession(sessionId);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }

  Future<void> _rejectSession(int sessionId) async {
    try {
      final response = await ApiService.rejectSession(sessionId);
      if (response['success'] == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Session rejected. Returned to owner for re-assignment.'),
              backgroundColor: Colors.orange,
            ),
          );
          _loadDashboardStats();
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('\u274c ${response['message'] ?? 'Failed to reject'}'), backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    }
  }

  void _showPlanMilestoneDialog(Map<String, dynamic> milestone) {
    final taskController = TextEditingController();
    final costController = TextEditingController();
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.edit_calendar, color: Colors.blue),
                    const SizedBox(width: 10),
                    Text(
                      'Plan: ${milestone['title']}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('What tasks will you perform?', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                TextField(
                  controller: taskController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'e.g., Plowing land, adding 2 bags of fertilizer...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 20),
                const Text('Estimated Cost (₹)', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                TextField(
                  controller: costController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    hintText: 'e.g., 5000',
                    border: OutlineInputBorder(),
                    prefixText: '₹ ',
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isSubmitting
                        ? null
                        : () async {
                            if (taskController.text.trim().isEmpty || costController.text.trim().isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Please fill all fields')),
                              );
                              return;
                            }
                            
                            final cost = double.tryParse(costController.text.trim());
                            if (cost == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Invalid cost value')),
                              );
                              return;
                            }

                            setModalState(() => isSubmitting = true);
                            
                            try {
                              final response = await ApiService.startMilestone(
                                milestone['id'],
                                taskController.text.trim(),
                                cost,
                              );

                              if (response['success']) {
                                if (mounted) {
                                  Navigator.pop(context);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('✅ Milestone is now ONGOING!'),
                                      backgroundColor: Colors.blue,
                                    ),
                                  );
                                  _loadDashboardStats();
                                }
                              }
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Error: $e')),
                              );
                            } finally {
                              setModalState(() => isSubmitting = false);
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: isSubmitting
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text('START MILESTONE (ONGOING)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showCompleteMilestoneDialog(Map<String, dynamic> milestone) {
    final notesController = TextEditingController();
    XFile? proofImage;
    Position? capturedLocation;
    bool isSubmitting = false;
    bool isLocating = false;
    bool gpsInitiated = false;

    // save a reference to the parent messager before showing the bottom sheet
    final parentScaffold = ScaffoldMessenger.of(context);

    void showMsg(String msg, {Color bg = Colors.red}) {
      parentScaffold.showSnackBar(SnackBar(content: Text(msg), backgroundColor: bg));
    }

    String? errorMessage;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setModalState) {
          // Auto-start GPS capture once when dialog first builds
          if (!gpsInitiated && !isLocating && capturedLocation == null) {
            gpsInitiated = true;
            Future.delayed(Duration.zero, () async {
              setModalState(() => isLocating = true);
              try {
                final pos = await _determinePosition();
                setModalState(() {
                  capturedLocation = pos;
                  isLocating = false;
                });
              } catch (e) {
                setModalState(() {
                  isLocating = false;
                  errorMessage = 'GPS Error: $e';
                });
              }
            });
          }

          Future<void> captureGps() async {
            setModalState(() {
              isLocating = true;
              errorMessage = null;
            });
            try {
              final pos = await _determinePosition();
              setModalState(() {
                capturedLocation = pos;
                isLocating = false;
              });
            } catch (e) {
              setModalState(() {
                isLocating = false;
                errorMessage = 'GPS: ${e.toString()}';
              });
              String errorMsg = e.toString();
              if (errorMsg.contains('denied')) {
                errorMsg = 'Permission denied. Tap SETTINGS to fix it.';
              }
              parentScaffold.showSnackBar(SnackBar(
                content: Text('GPS: $errorMsg'),
                action: errorMsg.contains('SETTINGS')
                    ? SnackBarAction(label: 'SETTINGS', onPressed: () => Geolocator.openAppSettings())
                    : null,
              ));
            }
          }

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
              left: 20,
              right: 20,
              top: 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    children: [
                      const Icon(Icons.verified, color: Colors.green),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Complete: ${milestone['title']}',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  if (milestone['description'] != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue.withOpacity(0.1)),
                      ),
                      child: Text(
                        milestone['description'],
                        style: const TextStyle(fontSize: 13, color: Colors.black87),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),

                  // Step 1: Photo
                  const Text('Step 1: Capture Proof of Work (Photo)',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: isLocating || isSubmitting ? null : () async {
                      final picker = ImagePicker();
                      final img = await picker.pickImage(source: ImageSource.camera, imageQuality: 70);
                      if (img != null) {
                        setModalState(() => proofImage = img);
                        // Refresh GPS silently in background if not already locating
                        if (!isLocating) {
                          try {
                            _determinePosition().then((pos) {
                              if (sheetContext.mounted) {
                                setModalState(() => capturedLocation = pos);
                              }
                            });
                          } catch (_) {}
                        }
                      }
                    },
                    child: Container(
                      height: 150,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: proofImage != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(File(proofImage!.path), fit: BoxFit.cover),
                            )
                          : const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.camera_alt, size: 40, color: Colors.grey),
                                SizedBox(height: 8),
                                Text('Tap to take a photo', style: TextStyle(color: Colors.grey)),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Step 2: Notes
                  const Text('Step 2: Detailed Work Description',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: notesController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      hintText: 'Provide a detailed description of what you did...',
                      border: OutlineInputBorder(),
                      fillColor: Colors.white,
                      filled: true,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Geo-tag status + retry
                  GestureDetector(
                    onTap: (isLocating || capturedLocation != null || isSubmitting) ? null : captureGps,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: capturedLocation != null
                            ? Colors.green.withOpacity(0.05)
                            : isLocating
                                ? Colors.orange.withOpacity(0.05)
                                : Colors.red.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: capturedLocation != null
                              ? Colors.green.withOpacity(0.3)
                              : isLocating
                                  ? Colors.orange.withOpacity(0.3)
                                  : Colors.red.withOpacity(0.4),
                        ),
                      ),
                      child: Row(
                        children: [
                          isLocating
                              ? const SizedBox(
                                  width: 16, height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.orange))
                              : Icon(
                                  capturedLocation != null ? Icons.location_on : Icons.location_off,
                                  size: 18,
                                  color: capturedLocation != null ? Colors.green : Colors.red,
                                ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  capturedLocation != null
                                      ? '✅ Geo-tag Verified'
                                      : isLocating
                                          ? '📡 Getting your location...'
                                          : '❌ Location not captured',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: capturedLocation != null
                                        ? Colors.green[700]
                                        : isLocating
                                            ? Colors.orange[700]
                                            : Colors.red[700],
                                  ),
                                ),
                                if (capturedLocation != null)
                                  Text(
                                    '${capturedLocation!.latitude.toStringAsFixed(5)}, ${capturedLocation!.longitude.toStringAsFixed(5)}',
                                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                                  ),
                                if (!isLocating && capturedLocation == null)
                                  const Text(
                                    'Tap here to retry',
                                    style: TextStyle(fontSize: 12, color: Colors.blue, decoration: TextDecoration.underline),
                                  ),
                              ],
                            ),
                          ),
                          if (!isLocating && capturedLocation == null)
                            const Icon(Icons.refresh, color: Colors.blue, size: 20),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  if (errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        errorMessage!,
                        style: const TextStyle(color: Colors.red, fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                    ),

                  const SizedBox(height: 12),

                  // Submit button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isSubmitting || isLocating
                          ? null
                          : () async {
                              if (proofImage == null) {
                                setModalState(() => errorMessage = '⚠️ Please take a photo first');
                                return;
                              }
                              if (notesController.text.trim().length < 10) {
                                setModalState(() => errorMessage = '⚠️ Description too short (min 10 chars)');
                                return;
                              }
                              
                              setModalState(() {
                                isSubmitting = true;
                                errorMessage = null;
                              });

                              try {
                                Position? position = capturedLocation;
                                if (position == null) {
                                  setModalState(() => errorMessage = '📡 Getting final location...');
                                  position = await _determinePosition();
                                  setModalState(() => capturedLocation = position);
                                }

                                final response = await ApiService.uploadMilestoneProof(
                                  milestone['id'],
                                  notesController.text.trim(),
                                  imagePath: proofImage!.path,
                                  latitude: position.latitude,
                                  longitude: position.longitude,
                                );

                                if (response['success'] == true) {
                                  await ApiService.markMilestoneComplete(milestone['id']);
                                  if (mounted) {
                                    Navigator.pop(sheetContext);
                                    showMsg('✅ Work submitted with Geo-tag!', bg: Colors.green);
                                    _loadDashboardStats();
                                  }
                                } else {
                                  setModalState(() => errorMessage = '❌ ${response['message'] ?? 'Failed to submit'}');
                                }
                              } catch (e) {
                                setModalState(() => errorMessage = '❌ Error: $e');
                              } finally {
                                if (mounted) setModalState(() => isSubmitting = false);
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4CAF50),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        disabledBackgroundColor: Colors.grey[300],
                      ),
                      child: isSubmitting
                          ? const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
                                SizedBox(width: 12),
                                Text('SUBMITTING...', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                              ],
                            )
                          : isLocating
                              ? const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
                                    SizedBox(width: 12),
                                    Text('LOCATING GPS...', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                                  ],
                                )
                              : const Text('SUBMIT VERIFIED PROOF',
                                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          );
        },
      ),
    );
  }


   Future<Position> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw 'Location services are disabled.';
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw 'Location permissions are denied';
      }
    }
    
    if (permission == LocationPermission.deniedForever) {
      throw 'Location permissions are permanently denied.';
    } 

    // Try to get a fresh position with fallback
    try {
      // On Android, forceLocationManager: true can often find a fix when GPS is slow
      return await Geolocator.getCurrentPosition(
        locationSettings: AndroidSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: const Duration(seconds: 15),
          forceLocationManager: true,
        ),
      );
    } catch (e) {
      print('📍 [GPS] Fresh position failed, trying last known... $e');
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) {
        print('📍 [GPS] Using last known position as fallback');
        return lastKnown;
      }
      rethrow;
    }
  }


  Widget _buildProfileTab() {
    return Container(
      color: const Color(0xFFF4F6F4),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          children: [
            // Profile Header Card
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Premium Avatar Treatment
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFE8F5E9), width: 4),
                    ),
                    child: CircleAvatar(
                      radius: 54,
                      backgroundColor: const Color(0xFF2E7D32),
                      child: Text(
                        widget.user.name.isNotEmpty ? widget.user.name[0].toUpperCase() : 'A',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 48,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    widget.user.name,
                    style: GoogleFonts.poppins(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1B4D2E),
                    ),
                  ),
                  Text(
                    'Agriculture Agent',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey[500],
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 32),
                  
                  // Profile Detail Grid
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildProfileItem('Rating', widget.user.rating.toStringAsFixed(1), Icons.star_rounded, Colors.amber),
                      Container(width: 1, height: 40, color: Colors.grey[100]),
                      _buildProfileItem('Status', widget.user.status.toUpperCase(), Icons.verified_user_rounded, Colors.blue),
                      Container(width: 1, height: 40, color: Colors.grey[100]),
                      _buildProfileItem('Availability', widget.user.availability ? 'Active' : 'Offline', Icons.sensors_rounded, Colors.green),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            
            // Contact Information
            _buildProfileSectionTitle('Contact Details'),
            const SizedBox(height: 12),
            _buildInfoTile(Icons.email_outlined, 'Email Address', widget.user.email),
            const SizedBox(height: 12),
            _buildInfoTile(Icons.phone_outlined, 'Phone Number', widget.user.phone),
            const SizedBox(height: 32),
            
            // Account Actions
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _logout,
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Log Out'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFEBEE),
                  foregroundColor: const Color(0xFFD32F2F),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileSectionTitle(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF1B4D2E),
        ),
      ),
    );
  }

  Widget _buildInfoTile(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F6F4),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: const Color(0xFF2E7D32), size: 20),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[500], fontWeight: FontWeight.w500)),
              Text(value, style: GoogleFonts.poppins(fontSize: 14, color: const Color(0xFF1B4D2E), fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProfileItem(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF1B4D2E),
          ),
        ),
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: Colors.grey[500],
          ),
        ),
      ],
    );
  }

}
