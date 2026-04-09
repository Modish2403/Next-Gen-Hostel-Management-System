import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../services/database_helper.dart';

class DashboardOverview extends StatefulWidget {
  const DashboardOverview({super.key});

  @override
  State<DashboardOverview> createState() => _DashboardOverviewState();
}

class _DashboardOverviewState extends State<DashboardOverview> {
  final _dbHelper = DatabaseHelper();
  Map<String, dynamic> _stats = {
    'totalStudents': '0',
    'totalRooms': '0',
    'occupiedRooms': '0',
    'availableRooms': '0',
    'fullRooms': '0',
    'totalRevenue': '0',
    'monthRevenue': '0',
    'todayRevenue': '0',
    'presentToday': '0',
    'absentToday': '0',
  };
  bool _isLoading = true;

  final List<Map<String, dynamic>> _availableRoomsData = [];
  final List<Map<String, String>> _studentsList = [];

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  void _loadStats() async {
    try {
      final stats = await _dbHelper.getOverviewStats();
      final allRooms = await _dbHelper.getAllRooms();
      
      // Collect all unique occupant IDs across all rooms
      final allOccupantIds = allRooms.expand((r) => r.occupantIds).toSet().toList();
      // Fetch user details for all occupants + current students list
      final studentUsers = await _dbHelper.getUsersByRole('student');
      final occupantUsers = await _dbHelper.getUsersByIds(allOccupantIds);
      
      // Combine to ensure we have details for everyone
      final Map<String, Map<String, dynamic>> usersMap = {};
      for (var u in studentUsers) usersMap[u['uid']] = u;
      for (var u in occupantUsers) usersMap[u['uid']] = u;

      if (mounted) {
        setState(() {
          if (stats.isNotEmpty) {
            for (final entry in stats.entries) {
              _stats[entry.key] = entry.value.toString();
            }
          }
          
          // Populate detailed lists for bottom sheets
          _availableRoomsData.clear();
          for (var r in allRooms) {
            if (r.occupantIds.length < r.capacity) {
              // Resolve names for this room
              final names = r.occupantIds.map((id) => usersMap[id]?['name'] ?? 'Member').toList();
              
              _availableRoomsData.add({
                'room': r.roomNumber,
                'floor': '${r.floor}${_getFloorSuffix(r.floor)} Floor',
                'id': r.id,
                'type': r.type,
                'occupants': names,
                'capacity': r.capacity,
                'current': r.occupantIds.length,
              });
            }
          }

          _studentsList.clear();
          // Use the combined users map to build the display list
          usersMap.forEach((uid, s) {
            _studentsList.add({
              'uid': uid,
              'name': s['name'] ?? 'Member',
              'room': 'N/A',
              'location': s['state'] != null ? '${s['district']}, ${s['state']}' : 'N/A',
              'address': s['address'] ?? 'N/A',
              'contact': s['contact'] ?? 'N/A',
              'status': 'Active',
              'joinDate': _formatDate(s['createdAt']),
            });
          });

          // Map students to their rooms for detailed view
          for (var room in allRooms) {
            for (var occupantId in room.occupantIds) {
              final studentIdx = _studentsList.indexWhere((s) => s['uid'] == occupantId);
              if (studentIdx != -1) {
                _studentsList[studentIdx]['room'] = room.roomNumber;
              }
            }
          }

          // Force consistency between card count and list count
          final realOccupiedCount = _studentsList.where((s) {
            final roomVal = s['room'];
            return roomVal != null && roomVal != 'N/A' && roomVal.isNotEmpty;
          }).length;
          _stats['occupiedRooms'] = realOccupiedCount.toString();

          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error loading stats: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _getFloorSuffix(int floor) {
    if (floor >= 11 && floor <= 13) return 'th';
    switch (floor % 10) {
      case 1: return 'st';
      case 2: return 'nd';
      case 3: return 'rd';
      default: return 'th';
    }
  }

  String _formatDate(dynamic date) {
    if (date == null) return 'N/A';
    try {
      final dt = DateTime.tryParse(date.toString());
      if (dt == null) return 'N/A';
      return '${dt.day} ${_getMonthName(dt.month)} ${dt.year}';
    } catch (_) {
      return 'N/A';
    }
  }

  String _getMonthName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final crossAxisCount = screenWidth > 900 ? 4 : (screenWidth > 600 ? 3 : 2);

    return Scaffold(
      backgroundColor: const Color(0xFF121420),
      appBar: AppBar(
        title: const Text('Dashboard Overview',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        backgroundColor: const Color(0xFF1A1D2E),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.blueAccent))
          : RefreshIndicator(
              onRefresh: () async => _loadStats(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Occupancy Overview ──
                      _buildSectionHeader('Occupancy Overview', Icons.apartment),
                      const SizedBox(height: 14),
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.25,
                        children: [
                          _buildGradientStatCard(
                            'Total Students', _stats['totalStudents']!,
                            Icons.school,
                            const Color(0xFF667EEA), const Color(0xFF764BA2),
                            onTap: () => _showStudentDetailsSheet(context),
                          ),
                          _buildGradientStatCard(
                            'Total Rooms', _stats['totalRooms']!,
                            Icons.meeting_room,
                            const Color(0xFF11998E), const Color(0xFF38EF7D),
                            onTap: () => Navigator.pushNamed(context, '/manage_rooms'),
                          ),
                          _buildGradientStatCard(
                            'Occupied', _stats['occupiedRooms']!,
                            Icons.person,
                            const Color(0xFFFC5C7D), const Color(0xFF6A82FB),
                            onTap: () => _showOccupiedStudentsSheet(context),
                          ),
                          _buildGradientStatCard(
                            'Available', _stats['availableRooms']!,
                            Icons.check_circle_outline,
                            const Color(0xFF00C9FF), const Color(0xFF92FE9D),
                            onTap: () => _showAvailableRoomsSheet(context),
                          ),
                        ],
                      ),

                      const SizedBox(height: 28),

                      // ── Financial Summary ──
                      _buildSectionHeader('Financial Summary', Icons.account_balance_wallet),
                      const SizedBox(height: 14),
                      if (screenWidth < 700)
                        Column(
                          children: [
                            SizedBox(
                              height: 160,
                              child: PieChart(
                                _buildFinancialPieChartData(),
                              ),
                            ),
                            const SizedBox(height: 16),
                            GridView.count(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 1.25,
                              children: _buildFinancialGridCards(smallFont: false),
                            ),
                          ],
                        )
                      else
                        Row(
                          children: [
                            Expanded(
                              flex: 5,
                              child: SizedBox(
                                height: 160,
                                child: PieChart(
                                  _buildFinancialPieChartData(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 7,
                              child: GridView.count(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                crossAxisCount: 2,
                                crossAxisSpacing: 8,
                                mainAxisSpacing: 8,
                                childAspectRatio: 1.5,
                                children: _buildFinancialGridCards(smallFont: true),
                              ),
                            ),
                          ],
                        ),
                      const SizedBox(height: 28),

                      // ── Attendance Today ──
                      _buildSectionHeader('Attendance Today', Icons.fact_check),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _buildAttendanceCard(
                              'Present', _stats['presentToday']!,
                              Icons.how_to_reg, Colors.greenAccent, Colors.green,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildAttendanceCard(
                              'Absent', _stats['absentToday']!,
                              Icons.person_off, Colors.redAccent, Colors.red,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildAttendanceCard(
                              'Full Rooms', _stats['fullRooms']!,
                              Icons.do_not_disturb_on, Colors.orangeAccent, Colors.orange,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 28),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  // ── Section Header ──
  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.blueAccent.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: Colors.blueAccent),
        ),
        const SizedBox(width: 10),
        Text(title,
            style: const TextStyle(
              color: Colors.white, fontSize: 18,
              fontWeight: FontWeight.bold, letterSpacing: 0.3,
            )),
      ],
    );
  }

  // Helper for Financial Summary Row/Column Toggle
  PieChartData _buildFinancialPieChartData() {
    return PieChartData(
      sectionsSpace: 2,
      centerSpaceRadius: 25,
      sections: [
        PieChartSectionData(
          color: const Color(0xFFF2C94C),
          value: double.tryParse(_stats['totalRevenue']!.replaceAll(',', '')) ?? 0,
          title: 'Total',
          radius: 40,
          titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black87),
        ),
        PieChartSectionData(
          color: const Color(0xFF2F80ED),
          value: double.tryParse(_stats['monthRevenue']!.replaceAll(',', '')) ?? 0,
          title: 'Month',
          radius: 40,
          titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        PieChartSectionData(
          color: const Color(0xFF219653),
          value: double.tryParse(_stats['todayRevenue']!.replaceAll(',', '')) ?? 0,
          title: 'Today',
          radius: 40,
          titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
        ),
      ],
    );
  }

  List<Widget> _buildFinancialGridCards({required bool smallFont}) {
    return [
      _buildGradientStatCard(
        'Total Rev', '₹${_stats['totalRevenue']}',
        Icons.monetization_on,
        const Color(0xFFF2994A), const Color(0xFFF2C94C),
        smallFont: smallFont,
      ),
      _buildGradientStatCard(
        'This Month', '₹${_stats['monthRevenue']}',
        Icons.calendar_month,
        const Color(0xFF56CCF2), const Color(0xFF2F80ED),
        smallFont: smallFont,
      ),
      _buildGradientStatCard(
        "Today", '₹${_stats['todayRevenue']}',
        Icons.today,
        const Color(0xFF6FCF97), const Color(0xFF219653),
        smallFont: smallFont,
      ),
    ];
  }

  // ── Gradient Stat Card ──
  Widget _buildGradientStatCard(
    String title, String value, IconData icon,
    Color gradientStart, Color gradientEnd, {VoidCallback? onTap, bool smallFont = false}
  ) {
    return MouseRegion(
      cursor: onTap != null ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [gradientStart, gradientEnd],
            ),
            boxShadow: [
              BoxShadow(
                color: gradientStart.withValues(alpha: 0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.all(smallFont ? 10 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(icon, size: smallFont ? 20 : 28, color: Colors.white.withValues(alpha: 0.9)),
                    if (onTap != null)
                      Icon(Icons.arrow_forward_ios, size: 14, color: Colors.white.withValues(alpha: 0.6)),
                  ],
                ),
                const Spacer(),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value,
                      style: TextStyle(
                        color: Colors.white, fontSize: smallFont ? 18 : 26,
                        fontWeight: FontWeight.w900, height: 1.1,
                      )),
                ),
                const SizedBox(height: 4),
                Text(title,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8), fontSize: smallFont ? 10 : 12,
                      fontWeight: FontWeight.w600,
                    )),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Attendance Card ──
  Widget _buildAttendanceCard(
    String title, String value, IconData icon, Color accentColor, Color bgColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2235),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: bgColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: bgColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: accentColor, size: 24),
          ),
          const SizedBox(height: 10),
          Text(value,
              style: TextStyle(
                color: accentColor, fontSize: 26,
                fontWeight: FontWeight.w900,
              )),
          const SizedBox(height: 4),
          Text(title,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6), fontSize: 12,
                fontWeight: FontWeight.w600,
              )),
        ],
      ),
    );
  }

  // ── Student Details Bottom Sheet ──
  void _showStudentDetailsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF121420),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        height: MediaQuery.of(context).size.height * 0.8,
        child: Column(
          children: [
            // Drag handle
            Container(
              width: 40, height: 4, margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.white24, borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.blueAccent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.group, size: 18, color: Colors.blueAccent),
                    ),
                    const SizedBox(width: 10),
                    const Text('Student Directory',
                        style: TextStyle(
                          color: Colors.white, fontSize: 18,
                          fontWeight: FontWeight.bold,
                        )),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blueAccent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('${_studentsList.length} students',
                      style: const TextStyle(color: Colors.blueAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Student List
            Expanded(
              child: ListView.separated(
                itemCount: _studentsList.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, index) {
                  final s = _studentsList[index];
                  return _buildStudentCard(s);
                },
              ),
            ),
            // View All button
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.pushNamed(context, '/student_management');
                  },
                  icon: const Icon(Icons.arrow_forward, size: 18),
                  label: const Text('View All Students'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Student Card ──
  Widget _buildStudentCard(Map<String, String> student) {
    final isActive = student['status']?.toLowerCase() == 'active';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2235),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Name row + Status + Room
          Row(
            children: [
              // Avatar
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isActive
                        ? [const Color(0xFF667EEA), const Color(0xFF764BA2)]
                        : [Colors.grey, Colors.blueGrey],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    student['name']![0],
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Name + Join Date
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(student['name']!,
                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                    Text('Joined ${student['joinDate']}',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 11)),
                  ],
                ),
              ),
              // Room badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.blueAccent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('🛏 ${student['room']}',
                    style: const TextStyle(color: Colors.blueAccent, fontSize: 11, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 8),
              // Status badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (isActive ? Colors.green : Colors.red).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: (isActive ? Colors.green : Colors.red).withValues(alpha: 0.3),
                  ),
                ),
                child: Text(student['status']!,
                    style: TextStyle(
                      color: isActive ? Colors.greenAccent : Colors.redAccent,
                      fontSize: 10, fontWeight: FontWeight.bold,
                    )),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: Colors.white10, height: 1),
          const SizedBox(height: 12),
          // Info rows
          _buildInfoRow(Icons.location_on, 'Location', student['location']!),
          const SizedBox(height: 8),
          _buildInfoRow(Icons.home_outlined, 'Address', student['address']!),
          const SizedBox(height: 8),
          _buildInfoRow(Icons.phone, 'Contact', student['contact']!),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: Colors.blueAccent.withValues(alpha: 0.6)),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 10)),
              const SizedBox(height: 1),
              Text(value,
                  style: const TextStyle(color: Colors.white, fontSize: 13)),
            ],
          ),
        ),
      ],
    );
  }

  // ── Available Rooms Bottom Sheet ──
  void _showAvailableRoomsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF121420),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        height: MediaQuery.of(context).size.height * 0.6,
        child: Column(
          children: [
            Container(
              width: 40, height: 4, margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.white24, borderRadius: BorderRadius.circular(2),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.greenAccent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.check_circle_outline, size: 18, color: Colors.greenAccent),
                    ),
                    const SizedBox(width: 10),
                    const Text('Available Rooms',
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.greenAccent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('${_availableRoomsData.length} rooms',
                      style: const TextStyle(color: Colors.greenAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.separated(
                itemCount: _availableRoomsData.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, index) {
                  final room = _availableRoomsData[index];
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E2235),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.greenAccent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.meeting_room, color: Colors.greenAccent, size: 24),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text('Room ${room['room']}',
                                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(4)),
                                    child: Text(room['type'] ?? 'Standard', style: const TextStyle(color: Colors.white60, fontSize: 10)),
                                  ),
                                ],
                              ),
                              Text(room['floor'], style: const TextStyle(color: Colors.white54, fontSize: 12)),
                              if ((room['occupants'] as List).isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text('Occupants: ${(room['occupants'] as List).join(', ')}',
                                    style: const TextStyle(color: Colors.blueAccent, fontSize: 11, fontWeight: FontWeight.w500)),
                              ],
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('${room['current']}/${room['capacity']}',
                                style: const TextStyle(color: Colors.greenAccent, fontSize: 14, fontWeight: FontWeight.bold)),
                            const Text('Filled', style: TextStyle(color: Colors.white38, fontSize: 10)),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.pushNamed(context, '/manage_rooms');
                  },
                  icon: const Icon(Icons.arrow_forward, size: 18),
                  label: const Text('Manage Rooms'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.greenAccent,
                    foregroundColor: Colors.black87,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  // ── Occupied Students Bottom Sheet ──
  void _showOccupiedStudentsSheet(BuildContext context) {
    // Stricter filter: MUST have a room assigned AND not be 'N/A'
    final occupiedStudents = _studentsList.where((s) {
      final roomVal = s['room'];
      return roomVal != null && roomVal != 'N/A' && roomVal.isNotEmpty;
    }).toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF121420),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        height: MediaQuery.of(context).size.height * 0.8,
        child: Column(
          children: [
            Container(
              width: 40, height: 4, margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.white24, borderRadius: BorderRadius.circular(2),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.pinkAccent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.person, size: 18, color: Colors.pinkAccent),
                    ),
                    const SizedBox(width: 10),
                    const Text('Occupied Students',
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.pinkAccent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('${occupiedStudents.length} students',
                      style: const TextStyle(color: Colors.pinkAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: occupiedStudents.isEmpty
                  ? const Center(child: Text('No students currently assigned to rooms', style: TextStyle(color: Colors.white54)))
                  : ListView.separated(
                      itemCount: occupiedStudents.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, index) {
                        final s = occupiedStudents[index];
                        return _buildStudentCard(s);
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.pushNamed(context, '/manage_rooms');
                  },
                  icon: const Icon(Icons.meeting_room, size: 18),
                  label: const Text('Manage Assignments'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.pinkAccent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
