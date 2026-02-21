import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/api_service.dart';
import '../../models/user.dart';
import '../../theme/app_theme.dart';
import '../auth/login_screen.dart';
import 'add_land_screen.dart';
import 'my_sessions_screen.dart';
import 'chatbot_screen.dart';
import 'session_details_screen.dart';
import 'create_session_screen.dart';

class OwnerDashboard extends StatefulWidget {
  final User user;
  const OwnerDashboard({super.key, required this.user});

  @override
  State<OwnerDashboard> createState() => _OwnerDashboardState();
}

class _OwnerDashboardState extends State<OwnerDashboard> {
  int _selectedIndex = 0;
  List<dynamic> _lands = [];
  List<dynamic> _agents = [];
  List<dynamic> _sessions = [];
  bool _isLoadingLands = false;
  bool _isLoadingAgents = false;
  bool _isLoadingSessions = false;
  Map<String, dynamic>? _userStats;

  @override
  void initState() {
    super.initState();
    _loadLands();
    _loadAgents();
    _loadSessions();
    _loadUserStats();
  }

  Future<void> _loadLands() async {
    setState(() => _isLoadingLands = true);
    try {
      final response = await ApiService.getLands();
      if (response['success'] == true) {
        setState(() => _lands = response['lands'] as List? ?? []);
      }
    } catch (e) {
      debugPrint('Error loading lands: $e');
    } finally {
      setState(() => _isLoadingLands = false);
    }
  }

  Future<void> _loadAgents() async {
    setState(() => _isLoadingAgents = true);
    try {
      final response = await ApiService.getAgentsByLandAddress();
      if (response['success']) {
        setState(() => _agents = response['agents'] ?? []);
      }
    } catch (e) {
      debugPrint('Error loading agents: $e');
    } finally {
      setState(() => _isLoadingAgents = false);
    }
  }

  Future<void> _loadSessions() async {
    setState(() => _isLoadingSessions = true);
    try {
      final response = await ApiService.getSessions();
      if (response['success']) {
        setState(() => _sessions = response['data']['sessions'] ?? []);
      }
    } catch (e) {
      debugPrint('Error loading sessions: $e');
    } finally {
      setState(() => _isLoadingSessions = false);
    }
  }

  bool _hasSessionForLand(dynamic landId) {
    final id = int.tryParse(landId.toString()) ?? 0;
    return _sessions.any((s) => s['land_id'] == id);
  }

  Future<void> _logout() async {
    await ApiService.logout();
    if (mounted) {
      Navigator.pushAndRemoveUntil(context,
          MaterialPageRoute(builder: (_) => const LoginScreen()), (r) => false);
    }
  }

  void _showCreateSessionDialog(Map<String, dynamic> land) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CreateSessionScreen(
          user: widget.user,
          land: land,
          onSessionCreated: () {
            _loadSessions();
          },
        ),
      ),
    );
    if (result != null && result is Map<String, dynamic>) {
      final sessionId = result['session_id'];
      final sessionData = result['data'];
      if (mounted && sessionId != null) {
        _showAgentAssignmentDialog(sessionId, land, sessionData);
      }
    }
  }

  void _showAgentAssignmentDialog(
      int sessionId, Map<String, dynamic> land, Map<String, dynamic> sessionData) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: KrishiColors.surfaceGreen,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.check_circle_rounded,
                  color: KrishiColors.forestGreen),
            ),
            const SizedBox(width: 12),
            Text('Session Created!',
                style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: KrishiColors.forestGreen)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Land: ${land['land_name']}',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
            Text('Crop: ${sessionData['crop_type']}',
                style: GoogleFonts.poppins(color: KrishiColors.bodyText)),
            const SizedBox(height: 12),
            Text('Would you like to assign an agent now?',
                style: GoogleFonts.poppins(fontSize: 13)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => SessionDetailsScreen(
                          user: widget.user, sessionId: sessionId)));
            },
            child: Text('View Session',
                style: GoogleFonts.poppins(color: KrishiColors.bodyText)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _showAvailableAgents(sessionId);
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: KrishiColors.forestGreen),
            child: Text('Assign Agent', style: GoogleFonts.poppins()),
          ),
        ],
      ),
    );
  }

  void _showAvailableAgents(int sessionId) async {
    try {
      final response = await ApiService.getAvailableAgents();
      if (!mounted) return;
      if (response['success']) {
        final agents = response['agents'] as List? ?? [];
        showDialog(
          context: context,
          builder: (BuildContext ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text('Available Agents',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
            content: SizedBox(
              width: double.maxFinite,
              height: 400,
              child: agents.isEmpty
                  ? Center(
                      child: Text('No agents available',
                          style: GoogleFonts.poppins()))
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: agents.length,
                      itemBuilder: (_, i) {
                        final agent = agents[i];
                        final isAvailable =
                            agent['availability'] == true || agent['availability'] == 1;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: KrishiColors.pageBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: KrishiColors.forestGreen,
                              child: Text(
                                (agent['name'] ?? 'A').toString()[0].toUpperCase(),
                                style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700),
                              ),
                            ),
                            title: Text(agent['name'] ?? 'Unknown',
                                style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.w600, fontSize: 14)),
                            subtitle: Row(
                              children: [
                                const Icon(Icons.star_rounded,
                                    size: 13,
                                    color: KrishiColors.goldenWheat),
                                const SizedBox(width: 4),
                                Text('${agent['rating'] ?? 0}',
                                    style: GoogleFonts.poppins(fontSize: 12)),
                                const SizedBox(width: 8),
                                KrishiStatusChip(
                                  label: isAvailable ? 'Available' : 'Busy',
                                  color: isAvailable
                                      ? KrishiColors.statusActive
                                      : KrishiColors.statusPending,
                                ),
                              ],
                            ),
                            trailing: isAvailable
                                ? ElevatedButton(
                                    onPressed: () {
                                      Navigator.of(ctx).pop();
                                      _assignAgentToSession(sessionId, agent['id']);
                                    },
                                    style: ElevatedButton.styleFrom(
                                        backgroundColor: KrishiColors.forestGreen,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 6),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap),
                                    child: Text('Assign',
                                        style: GoogleFonts.poppins(fontSize: 12)),
                                  )
                                : null,
                          ),
                        );
                      },
                    ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text('Cancel', style: GoogleFonts.poppins()),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _assignAgentToSession(int sessionId, dynamic agentId) async {
    try {
      final response = await ApiService.assignAgent(sessionId, agentId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(response['message'] ?? 'Agent assigned'),
          backgroundColor: response['success'] == true
              ? KrishiColors.statusActive
              : Colors.red,
        ));
        if (response['success'] == true) _loadSessions();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  // ─── BUILD ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      _buildHomeTab(),
      _buildProfileTab(),
      MySessionsScreen(user: widget.user),
    ];

    final userName = widget.user.name ?? 'Farmer';
    final initials = userName.isNotEmpty ? userName[0].toUpperCase() : 'O';
    final tabTitles = ['Hello, $userName 👋', 'My Profile', 'My Sessions'];
    final tabSubs = ['Land Owner', 'Manage your details', 'Track your farming'];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F4),
      body: Column(
        children: [
          // ── Premium Gradient Header ─────────────────────────────────────
          Container(
            padding: const EdgeInsets.only(bottom: 24),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1B4D2E), Color(0xFF2E7D32)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(32),
                bottomRight: Radius.circular(32),
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: Row(
                  children: [
                    // Avatar with glass effect
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withOpacity(0.2), width: 2),
                      ),
                      child: CircleAvatar(
                        radius: 26,
                        backgroundColor: Colors.white24,
                        child: Text(
                          initials,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 20,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tabTitles[_selectedIndex],
                            style: GoogleFonts.poppins(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -0.5,
                            ),
                          ),
                          Text(
                            tabSubs[_selectedIndex],
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.white.withOpacity(0.7),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Action button
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.notifications_none_rounded, color: Colors.white),
                        onPressed: () {},
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Page Content ──────────────────────────────────────────────────
          Expanded(child: pages[_selectedIndex]),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 24,
              offset: const Offset(0, -8),
            )
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (i) => setState(() => _selectedIndex = i),
          type: BottomNavigationBarType.fixed,
          selectedItemColor: const Color(0xFF2E7D32),
          unselectedItemColor: Colors.grey[400],
          selectedLabelStyle: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w700),
          unselectedLabelStyle: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w500),
          backgroundColor: Colors.white,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.grass_outlined),
              activeIcon: Icon(Icons.grass_rounded),
              label: 'Sessions',
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'chatbot_fab',
        backgroundColor: const Color(0xFF2E7D32),
        elevation: 4,
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const ChatbotScreen())),
        child: const Icon(Icons.chat_bubble_rounded, color: Colors.white),
      ),
    );
  }

  // ─── HOME TAB ──────────────────────────────────────────────────────────────

  Widget _buildHomeTab() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Stat cards
          Row(
            children: [
              _buildStatCard('My Fields', '${_lands.length}', Icons.landscape_rounded, const Color(0xFF2E7D32)),
              const SizedBox(width: 12),
              _buildStatCard('Sessions', '${_sessions.length}', Icons.grass_rounded, const Color(0xFF1B4D2E)),
              const SizedBox(width: 12),
              _buildStatCard('Nearby', '${_agents.length}', Icons.person_pin_rounded, const Color(0xFF2E7D32)),
            ],
          ),
          const SizedBox(height: 32),

          // Quick actions
          Text(
            'Quick Actions',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1B4D2E),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildQuickAction(
                icon: Icons.add_location_alt_rounded,
                label: 'Add Land',
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(
                        builder: (_) => AddLandScreen(user: widget.user)))
                    .then((_) => _loadLands()),
              ),
              const SizedBox(width: 12),
              _buildQuickAction(
                icon: Icons.playlist_add_rounded,
                label: 'New Session',
                onTap: () {
                  if (_lands.isNotEmpty) {
                    _showCreateSessionDialog(_lands.first);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Please add a land first')));
                  }
                },
              ),
              const SizedBox(width: 12),
              _buildQuickAction(
                icon: Icons.history_rounded,
                label: 'Logs',
                onTap: () => setState(() => _selectedIndex = 2),
              ),
            ],
          ),
          const SizedBox(height: 32),

          // My Lands section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'My Fields',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1B4D2E),
                    ),
                  ),
                  Text(
                    '${_lands.length} registered',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(
                        builder: (_) => AddLandScreen(user: widget.user)))
                    .then((_) => _loadLands()),
                child: Text(
                  'Add New',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF2E7D32),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          _isLoadingLands
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF2E7D32)))
              : _lands.isEmpty
                  ? _buildEmptyState(Icons.landscape_outlined, 'No fields added',
                      'Tap "Add Land" to register your first field')
                  : Column(
                      children: _lands.map((land) => _buildLandCard(land)).toList()),

          const SizedBox(height: 32),

          // Nearby agents section
          Text(
            'Nearby Agents',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1B4D2E),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Professional agents matched to your area',
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.grey[500],
            ),
          ),
          const SizedBox(height: 16),

          _isLoadingAgents
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF2E7D32)))
              : _agents.isEmpty
                  ? _buildEmptyState(Icons.people_outline_rounded, 'No agents nearby',
                      'Agents in your area will appear here')
                  : SizedBox(
                      height: 160,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: _agents.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 16),
                        itemBuilder: (_, i) => _buildAgentChip(_agents[i]),
                      ),
                    ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF1B4D2E),
              ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 10,
                color: Colors.grey[500],
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAction({required IconData icon, required String label, required VoidCallback onTap}) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey[100]!),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Icon(icon, color: const Color(0xFF2E7D32), size: 24),
              const SizedBox(height: 8),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1B4D2E),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLandCard(Map<String, dynamic> land) {
    final bool hasSession = _hasSessionForLand(land['id']);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Land Icon/Image Placeholder
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.landscape_rounded, color: Color(0xFF2E7D32), size: 30),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    land['land_name'] ?? 'Unnamed Field',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1B4D2E),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${land['area'] ?? land['land_size'] ?? '?'} acres • ${land['soil_type'] ?? 'Unknown'}',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.location_on_rounded, size: 12, color: Colors.grey[400]),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          land['address'] ?? 'No address',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: Colors.grey[400],
                            fontWeight: FontWeight.w400,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: hasSession ? const Color(0xFFE3F2FD) : const Color(0xFFF1F8E9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    hasSession ? 'ACTIVE' : 'IDLE',
                    style: GoogleFonts.poppins(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: hasSession ? const Color(0xFF1565C0) : const Color(0xFF2E7D32),
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      if (hasSession) {
                        final session = _sessions.firstWhere(
                            (s) => s['land_id'] == (int.tryParse(land['id'].toString()) ?? 0));
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => SessionDetailsScreen(
                                    user: widget.user,
                                    sessionId: session['id'])));
                      } else {
                        _showCreateSessionDialog(land);
                      }
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: hasSession ? const Color(0xFF1565C0) : const Color(0xFF2E7D32),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: (hasSession ? const Color(0xFF1565C0) : const Color(0xFF2E7D32)).withOpacity(0.2),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        hasSession ? 'View' : 'Start',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAgentChip(Map<String, dynamic> agent) {
    final name = agent['name'] ?? 'Agent';
    final initials = name.isNotEmpty ? name[0].toUpperCase() : 'A';
    final isAvailable = agent['status']?.toString().toLowerCase() == 'available' || 
                        agent['is_available'] == 1 || agent['is_available'] == true;

    return Container(
      width: 140,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Professional Avatar
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFF1F8E9), width: 2),
            ),
            child: CircleAvatar(
              radius: 24,
              backgroundColor: const Color(0xFFE8F5E9),
              child: Text(
                initials,
                style: GoogleFonts.poppins(
                  color: const Color(0xFF2E7D32),
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            name,
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1B4D2E),
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            agent['specialty'] ?? 'Field Agent',
            style: GoogleFonts.poppins(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: Colors.grey[500],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: isAvailable ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              isAvailable ? 'Available' : 'Busy',
              style: GoogleFonts.poppins(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: isAvailable ? const Color(0xFF2E7D32) : const Color(0xFFEF6C00),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _loadUserStats() async {
    try {
      final landsResponse = await ApiService.getLands();
      int totalLands = 0;
      if (landsResponse['success'] == true) {
        final lands = landsResponse['lands'] as List? ?? [];
        totalLands = lands.length;
      }
      setState(() {
        _userStats = {
          'total_lands': totalLands,
          'active_sessions': _sessions.where((s) => s['status'] == 'ongoing').length,
          'completed_sessions': _sessions.where((s) => s['status'] == 'completed').length,
          'total_investment': 0, // Mock for now
          'total_profit': 0, // Mock for now
          'member_since': '2023-01-15',
          'last_login': '2024-02-21 08:30 AM',
        };
      });
    } catch (e) {
      debugPrint('Error loading user stats: $e');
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
                        widget.user.name.isNotEmpty ? widget.user.name[0].toUpperCase() : 'O',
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
                    'Land Owner',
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
                      _buildProfileStatItem('Fields', '${_userStats?['total_lands'] ?? 0}', Icons.landscape_rounded, Colors.blue),
                      Container(width: 1, height: 40, color: Colors.grey[100]),
                      _buildProfileStatItem('Active', '${_userStats?['active_sessions'] ?? 0}', Icons.sync_rounded, Colors.orange),
                      Container(width: 1, height: 40, color: Colors.grey[100]),
                      _buildProfileStatItem('Completed', '${_userStats?['completed_sessions'] ?? 0}', Icons.check_circle_rounded, Colors.green),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            
            // Contact Information
            _buildProfileSubTitle('Contact Details'),
            const SizedBox(height: 12),
            _buildProfileInfoTile(Icons.email_outlined, 'Email Address', widget.user.email),
            const SizedBox(height: 12),
            _buildProfileInfoTile(Icons.phone_outlined, 'Phone Number', widget.user.phone),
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

  Widget _buildProfileSubTitle(String title) {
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

  Widget _buildProfileInfoTile(IconData icon, String label, String value) {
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

  Widget _buildProfileStatItem(String label, String value, IconData icon, Color color) {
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

  Widget _buildEmptyState(IconData icon, String title, String subtitle) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 40),
          Icon(icon, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[400],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              subtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: Colors.grey[400],
              ),
            ),
          ),
        ],
      ),
    );
  }
}