import 'package:flutter/material.dart';
import '../../models/room_model.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/database_helper.dart';
import 'payment_screen.dart';
import 'payment_history_screen.dart';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  final _authService = AuthService();
  final _dbHelper = DatabaseHelper();
  RoomModel? _bookedRoom;
  double _totalPaid = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStudentData();
  }

  void _loadStudentData() async {
    final user = _authService.currentUser;
    if (user != null) {
      final room = await _dbHelper.getStudentRoom(user.uid);
      
      // Calculate total paid
      final payments = await _dbHelper.getStudentPayments(user.uid);
      double paid = 0;
      for (var p in payments) {
        final status = p['status']?.toString().toLowerCase();
        if (status == 'completed' || status == 'paid' || status == 'pending') {
          paid += (p['amount'] as num).toDouble();
        }
      }

      if (mounted) {
        setState(() {
          _bookedRoom = room;
          _totalPaid = paid;
          _isLoading = false;
        });
      }
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _logout() async {
    await _authService.signOut();
    if (mounted) Navigator.pushReplacementNamed(context, '/login');
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;
    if (user == null) {
      return Scaffold(
        backgroundColor: const Color(0xFF121420),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text("Session expired or not logged in",
                  style: TextStyle(color: Colors.white70)),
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
        title: const Text('Student Dashboard',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        backgroundColor: const Color(0xFF1A1D2E),
        elevation: 0,
        actions: [
          IconButton(onPressed: _logout, icon: const Icon(Icons.logout)),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20.0),
              children: [
                _buildWelcomeCard(user),
                const SizedBox(height: 20),
                if (_bookedRoom != null)
                  _buildRoomCard(_bookedRoom!)
                else
                  _buildNoRoomCard(context),
                const SizedBox(height: 24),
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 12),
                  child: Text('Quick Actions',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                ),
                _buildActionTile(
                  icon: Icons.person,
                  color: Colors.blueAccent,
                  title: 'My Profile',
                  subtitle: 'View & edit your personal details',
                  onTap: () {
                    Navigator.pushNamed(context, '/student_profile')
                        .then((_) => _loadStudentData());
                  },
                ),
                const SizedBox(height: 10),
                _buildActionTile(
                  icon: Icons.report_problem,
                  color: Colors.orangeAccent,
                  title: 'My Complaints',
                  subtitle: 'View or submit complaints',
                  onTap: () =>
                      Navigator.pushNamed(context, '/complaint_screen'),
                ),
                const SizedBox(height: 10),
                if (_bookedRoom != null)
                  _buildActionTile(
                    icon: Icons.payment,
                    color: Colors.greenAccent,
                    title: 'Make Payment',
                    subtitle: 'Rent: ₹${_bookedRoom!.totalRent.toStringAsFixed(0)}',
                  onTap: () {
                    final balance = _bookedRoom!.totalRent - _totalPaid;
                    if (balance <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Your fees are already paid for this month!')));
                      return;
                    }

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            PaymentScreen(
                              room: _bookedRoom!,
                              pendingAmount: balance,
                            ),
                      ),
                    ).then((_) => _loadStudentData());
                  },
                  ),
                if (_bookedRoom != null) const SizedBox(height: 10),
                _buildActionTile(
                  icon: Icons.history,
                  color: Colors.green,
                  title: 'Payment History',
                  subtitle: 'View your previous rent payments',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const PaymentHistoryScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                _buildActionTile(
                  icon: Icons.restaurant_menu,
                  color: Colors.amber,
                  title: 'Meal Menu & Suggestions',
                  subtitle: 'View weekly menu & give feedback',
                  onTap: () => Navigator.pushNamed(context, '/meal_menu'),
                ),
                if (_bookedRoom != null) ...[
                  const SizedBox(height: 10),
                  _buildActionTile(
                    icon: Icons.swap_horiz,
                    color: Colors.purpleAccent,
                    title: 'Change Room',
                    subtitle: 'Switch to a different room',
                    onTap: () {
                      Navigator.pushNamed(context, '/room_selection')
                          .then((_) => _loadStudentData());
                    },
                  ),
                ],
                const SizedBox(height: 20),
              ],
            ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      color: const Color(0xFF1E2233),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        title: Text(title,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
                fontSize: 15)),
        subtitle: Text(subtitle,
            style: const TextStyle(color: Colors.white54, fontSize: 12)),
        trailing:
            const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.white38),
        onTap: onTap,
      ),
    );
  }

  Widget _buildWelcomeCard(UserModel user) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6C63FF), Color(0xFF3F3D9E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6C63FF).withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Welcome back,',
                    style: TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(height: 4),
                Text(user.name ?? 'Student',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(user.email ?? '',
                    style:
                        const TextStyle(color: Colors.white60, fontSize: 12)),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              Navigator.pushNamed(context, '/student_profile')
                  .then((_) => _loadStudentData());
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.person, color: Colors.white, size: 28),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoomCard(RoomModel room) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2233),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: Colors.greenAccent.withValues(alpha: 0.3), width: 1),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.greenAccent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.bedroom_parent,
                size: 36, color: Colors.greenAccent),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Room ${room.roomNumber}',
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
                const SizedBox(height: 4),
                const SizedBox(height: 4),
                Text(
                    '${room.type} • Floor ${room.floor} • ${room.occupantIds.length}/${room.capacity} occupants',
                    style:
                        const TextStyle(color: Colors.white54, fontSize: 13)),
                const SizedBox(height: 12),
                _buildFeeRow('Monthly Rent', room.totalRent, isBold: true),
                _buildFeeRow('Paid Amount', _totalPaid, isBold: true, color: Colors.blueAccent),
                _buildFeeRow('Pending Balance', (room.totalRent - _totalPaid).clamp(0, 999999), isBold: true, color: Colors.orangeAccent),
                const Divider(color: Colors.white10, height: 20),
                _buildFeeRow('Base Rent', room.baseRent),
                _buildFeeRow('Maintenance', room.maintenanceFee),
                _buildFeeRow('Electricity', room.electricityFee),
                _buildFeeRow('Food Fee', room.foodFee),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeeRow(String label, double amount, {bool isBold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, 
              style: TextStyle(
                  color: isBold ? Colors.white70 : Colors.white38, 
                  fontSize: isBold ? 13 : 11,
                  fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
          Text('₹${amount.toStringAsFixed(0)}',
              style: TextStyle(
                  color: color ?? (isBold ? Colors.white : Colors.white70), 
                  fontSize: isBold ? 13 : 11,
                  fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }

  Widget _buildNoRoomCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2233),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: Colors.orangeAccent.withValues(alpha: 0.3), width: 1),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.orangeAccent.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.notification_important,
                size: 36, color: Colors.orangeAccent),
          ),
          const SizedBox(height: 16),
          const Text('No Room Allocated',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.orangeAccent)),
          const SizedBox(height: 8),
          const Text('You haven\'t been assigned a room yet',
              style: TextStyle(color: Colors.white54, fontSize: 13)),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.pushNamed(context, '/room_selection')
                    .then((_) => _loadStudentData());
              },
              icon: const Icon(Icons.search),
              label: const Text('Browse Available Rooms',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6C63FF),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
