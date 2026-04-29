import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../services/database_helper.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final _dbHelper = DatabaseHelper();
  Map<String, int> _stats = {'rooms': 0, 'pendingComplaints': 0};

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  void _loadStats() async {
    final stats = await _dbHelper.getAdminStats();
    if (mounted) setState(() => _stats = stats);
  }

  void _logout() async {
    await AuthService().signOut();
    if (mounted) Navigator.pushReplacementNamed(context, '/login');
  }

  void _showResetDialog() {
    final TextEditingController confirmController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1D2E),
        title: const Text('RESET SYSTEM', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This will permanently delete all students, rooms, payments, complaints, and attendance records.',
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 16),
            const Text(
              'Type "RESET" to confirm:',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: confirmController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.black26,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              if (confirmController.text == 'RESET') {
                Navigator.pop(context);
                setState(() => _stats = {'rooms': 0, 'pendingComplaints': 0});
                await _dbHelper.resetSystemData();
                _loadStats();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('System Reset Complete'))
                  );
                }
              }
            },
            child: const Text('RESET EVERYTHING', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (AuthService().currentUser == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text("Session expired or not logged in"),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () =>
                    Navigator.pushReplacementNamed(context, '/login'),
                child: const Text("Go to Login"),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF121420),
      appBar: AppBar(
        title: const Text('Admin Dashboard',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        backgroundColor: const Color(0xFF1A1D2E),
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _showResetDialog,
            icon: const Icon(Icons.settings_backup_restore, color: Colors.redAccent),
            tooltip: 'Reset System',
          ),
          IconButton(onPressed: _logout, icon: const Icon(Icons.logout)),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _loadStats(),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildWelcomeCard(),
              const SizedBox(height: 24),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: 1.1,
                  children: [
                    _buildDashboardItem(
                        context, 'Dashboard', Icons.dashboard, Colors.indigo,
                        route: '/dashboard_overview', image: 'assets/images/dashboard_ill.png'),
                    _buildDashboardItem(
                        context, 'Rooms', Icons.bedroom_parent, Colors.green,
                        route: '/manage_rooms', image: 'assets/images/rooms_ill.png'),
                    _buildDashboardItem(
                        context, 'Student', Icons.school, Colors.purple,
                        route: '/student_management', image: 'assets/images/student_ill.png'),
                    _buildDashboardItem(
                        context, 'Payment', Icons.monetization_on, Colors.teal,
                        route: '/payment_management', image: 'assets/images/payment_ill.png'),
                    _buildDashboardItem(
                        context, 'Attendance', Icons.calendar_today, Colors.red,
                        route: '/attendance_management', image: 'assets/images/attendance_ill.png'),
                    _buildDashboardItem(
                        context, 'Reports', Icons.bar_chart, Colors.indigo,
                        route: '/reports', image: 'assets/images/reports_ill.png'),
                    _buildDashboardItem(
                        context, 'Menu', Icons.restaurant_menu, Colors.orange,
                        route: '/menu_management', image: 'assets/images/hostel_logo.png'),
                    _buildDashboardItem(
                        context, 'Room Requests', Icons.move_to_inbox, Colors.cyan,
                        route: '/room_requests', image: 'assets/images/room_request_ill.png'),
                    _buildDashboardItem(
                        context, 'Old Record', Icons.history, Colors.blueGrey,
                        route: '/old_student_records', image: 'assets/images/reports_ill.png'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDashboardItem(
      BuildContext context, String title, IconData icon, Color color,
      {String? route, bool isStats = false, String? image}) {
    return DashboardItemCard(
      title: title,
      icon: icon,
      color: color,
      route: route,
      isStats: isStats,
      stats: _stats,
      image: image,
      onStatsTap: () {
        _loadStats();
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Dashboard updated")));
      },
    );
  }

  Widget _buildWelcomeCard() {
    final user = AuthService().currentUser;
    return Card(
      color: const Color(0xFF2A2D3E),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Welcome Admin,',
                style: TextStyle(color: Colors.white70, fontSize: 16)),
            Text(user?.name ?? user?.email ?? 'Admin',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

class DashboardItemCard extends StatefulWidget {
  final String title;
  final IconData icon;
  final Color color;
  final String? route;
  final bool isStats;
  final Map<String, int> stats;
  final VoidCallback? onStatsTap;
  final String? image;

  const DashboardItemCard({
    Key? key,
    required this.title,
    required this.icon,
    required this.color,
    this.route,
    this.isStats = false,
    required this.stats,
    this.onStatsTap,
    this.image,
  }) : super(key: key);

  @override
  State<DashboardItemCard> createState() => _DashboardItemCardState();
}

class _DashboardItemCardState extends State<DashboardItemCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: Card(
        color: widget.color.withValues(alpha: 0.1),
        elevation: _isHovered ? 6 : 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: InkWell(
          onTap: () {
            if (widget.isStats) {
              if (widget.onStatsTap != null) widget.onStatsTap!();
            } else if (widget.route != null) {
              Navigator.pushNamed(context, widget.route!);
            }
          },
          borderRadius: BorderRadius.circular(16),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              children: [
                // Subtle Gradient Background
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        widget.color.withValues(alpha: 0.15),
                        widget.color.withValues(alpha: 0.05),
                      ],
                    ),
                  ),
                ),
                // Illustration centered responsively
                if (widget.image != null)
                  Positioned.fill(
                    child: Center(
                      child: Opacity(
                        opacity: 0.7, // Increased visibility as requested
                        child: Image.asset(
                          widget.image!,
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ),
                // Centered Content
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedScale(
                        scale: _isHovered ? 1.15 : 1.0,
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutBack,
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: widget.color.withValues(alpha: 0.2),
                                blurRadius: 10,
                                spreadRadius: 1,
                              )
                            ],
                          ),
                          child: Icon(widget.icon, size: 30, color: widget.color),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          widget.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 0.5,
                            shadows: [
                              Shadow(color: Colors.black, blurRadius: 8, offset: Offset(0, 2))
                            ],
                          ),
                        ),
                      ),
                      if (widget.isStats) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${widget.stats['rooms']} Rooms',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ]
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeCard() {
    final user = AuthService().currentUser;
    return Card(
      color: const Color(0xFF2A2D3E),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Welcome Admin,',
                style: TextStyle(color: Colors.white70, fontSize: 16)),
            Text(user?.name ?? user?.email ?? 'Admin',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
