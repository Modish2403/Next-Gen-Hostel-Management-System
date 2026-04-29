import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../services/database_helper.dart';
import '../../models/room_model.dart';

class AttendanceManagement extends StatefulWidget {
  const AttendanceManagement({super.key});

  @override
  State<AttendanceManagement> createState() => _AttendanceManagementState();
}

class _AttendanceManagementState extends State<AttendanceManagement> {
  final _dbHelper = DatabaseHelper();
  List<Map<String, dynamic>> _students = [];
  Map<String, String> _attendanceMap = {}; // userId -> status
  Map<String, String> _studentRoomMap = {}; // userId -> roomNo
  bool _isLoading = true;
  DateTime _selectedDate = DateTime.now();
  String _filterStatus = 'All'; // All, Present, Absent
  bool _isInit = true;

  bool _viewOnly = false;
  List<String>? _visibleColumns; // e.g., ['Name']

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isInit) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Map<String, dynamic>) {
        if (args['filter'] != null &&
            ['All', 'Present', 'Absent'].contains(args['filter'])) {
          setState(() {
            _filterStatus = args['filter'];
          });
        }
        if (args['viewOnly'] == true) {
          setState(() => _viewOnly = true);
        }
        if (args['visibleColumns'] is List) {
          setState(() =>
              _visibleColumns = List<String>.from(args['visibleColumns']));
        }
      } else if (args is String && (args == 'Present' || args == 'Absent')) {
        // Fallback for old calls
        setState(() {
          _filterStatus = args;
        });
      }
      _isInit = false;
    }
  }

  void _loadData() async {
    setState(() => _isLoading = true);
    final students = await _dbHelper.getUsersByRole('student');
    final dateStr = _selectedDate.toIso8601String().split('T')[0];
    final attendanceRecords = await _dbHelper.getAttendanceByDate(dateStr);
    List<RoomModel> rooms = await _dbHelper.getAllRooms();

    final attendanceMap = <String, String>{};
    for (var record in attendanceRecords) {
      final sId = record['studentId'] ?? record['userId'];
      if (sId != null) {
        attendanceMap[sId] = record['status'];
      }
    }

    final studentRoomMap = <String, String>{};
    for (var room in rooms) {
      for (var occupantId in room.occupantIds) {
        studentRoomMap[occupantId] = room.roomNumber;
      }
    }

    if (mounted) {
      setState(() {
        _students = students;
        _attendanceMap = attendanceMap;
        _studentRoomMap = studentRoomMap;
        _isLoading = false;
      });
    }
  }

  void _markAttendance(String userId, String status) async {
    final dateStr = _selectedDate.toIso8601String().split('T')[0];
    final id = "${dateStr}_$userId"; // 2024-01-01_user123

    final record = {
      'id': id,
      'studentId': userId,
      'status': status,
      'date': dateStr
    };

    await _dbHelper.insertAttendance(record);

    setState(() {
      _attendanceMap[userId] = status;
    });
  }

  Future<void> _submitAttendance() async {
    final dateStr = _selectedDate.toIso8601String().split('T')[0];

    if (_attendanceMap.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please mark attendance for at least one student')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      for (var entry in _attendanceMap.entries) {
        final uid = entry.key;
        final status = entry.value;

        await _dbHelper.insertAttendance({
          'id': '${dateStr}_$uid', 
          'date': dateStr,
          'studentId': uid,
          'status': status,
          'timestamp': DateTime.now().toIso8601String(),
        });
      }

      if (mounted) {
        setState(() => _isLoading = false);
        
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: const Color(0xFF1E2233),
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.greenAccent),
                SizedBox(width: 10),
                Text('Success', style: TextStyle(color: Colors.white)),
              ],
            ),
            content: const Text('Attendance recorded successfully! You can now check the Dashboard for today\'s summary.',
                style: TextStyle(color: Colors.white70)),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context); // Close dialog
                  Navigator.pop(context); // Return to dashboard
                },
                child: const Text('OK', style: TextStyle(color: Color(0xFF6C63FF))),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error saving attendance: $e')));
      }
    }
  }

  void _showStudentAttendanceHistory(String uid, String name) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E2233),
          title: Text('$name - Last 30 Days', style: const TextStyle(color: Colors.white)),
          content: SizedBox(
            width: double.maxFinite,
            height: 300,
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _dbHelper.getAttendanceByUser(uid, 30),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(child: Text("No attendance records found.", style: TextStyle(color: Colors.white54)));
                }

                final records = snapshot.data!;
                final present = records.where((r) => r['status'] == 'present').length;
                final absent = records.where((r) => r['status'] == 'absent').length;

                if (present == 0 && absent == 0) {
                  return const Center(child: Text("No attendance marked.", style: TextStyle(color: Colors.white54)));
                }

                return Column(
                  children: [
                    Expanded(
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 2,
                          centerSpaceRadius: 40,
                          sections: [
                            if (present > 0)
                              PieChartSectionData(
                                color: Colors.greenAccent,
                                value: present.toDouble(),
                                title: '$present',
                                radius: 50,
                                titleStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87),
                              ),
                            if (absent > 0)
                              PieChartSectionData(
                                color: Colors.redAccent,
                                value: absent.toDouble(),
                                title: '$absent',
                                radius: 50,
                                titleStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(width: 12, height: 12, color: Colors.greenAccent),
                        const SizedBox(width: 8),
                        const Text('Present', style: TextStyle(color: Colors.white70)),
                        const SizedBox(width: 16),
                        Container(width: 12, height: 12, color: Colors.redAccent),
                        const SizedBox(width: 8),
                        const Text('Absent', style: TextStyle(color: Colors.white70)),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close', style: TextStyle(color: Colors.blueAccent)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateStr = _selectedDate.toIso8601String().split('T')[0];
    final isSimplifiedView = _visibleColumns != null;

    // Filter Logic
    final filteredStudents = _students.where((s) {
      if (_filterStatus == 'All') return true;
      final status = _attendanceMap[s['uid']] ?? 'unknown';
      if (_filterStatus == 'Present') {
        return status == 'present';
      }
      if (_filterStatus == 'Absent') {
        return status == 'absent';
      }
      return false;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFF121420),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(isSimplifiedView ? '$_filterStatus Students' : 'Attendance',
            style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        elevation: 0,
        backgroundColor: const Color(0xFF1A1D2E),
      ),
      body: Column(
        children: [
          if (!isSimplifiedView)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
              decoration: BoxDecoration(
                color: const Color(0xFF1E2233),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    offset: const Offset(0, 2),
                    blurRadius: 4,
                  )
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.indigo.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.calendar_today, size: 20, color: Colors.indigo),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Selected Date', style: TextStyle(fontSize: 12, color: Colors.white54)),
                              Text(
                                dateStr,
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ],
                      ),
                      OutlinedButton.icon(
                        onPressed: _pickDate,
                        icon: const Icon(Icons.edit_calendar, size: 18),
                        label: const Text('Change'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.blueAccent,
                          side: BorderSide(color: Colors.blueAccent.withValues(alpha: 0.4)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: ['All', 'Present', 'Absent'].map((status) {
                        final isSelected = _filterStatus == status;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: ChoiceChip(
                            label: Text(status),
                            selected: isSelected,
                            onSelected: (selected) {
                              if (selected) {
                                setState(() => _filterStatus = status);
                              }
                            },
                            selectedColor: const Color(0xFF6C63FF),
                            backgroundColor: const Color(0xFF2A2D3E),
                            labelStyle: TextStyle(
                              color: isSelected ? Colors.white : Colors.white70,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            showCheckmark: false,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredStudents.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.people_outline, size: 64, color: Colors.white38),
                            const SizedBox(height: 16),
                            const Text('No students found.', style: TextStyle(color: Colors.white54, fontSize: 16)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(top: 16, bottom: 32),
                        itemCount: filteredStudents.length,
                        itemBuilder: (context, index) {
                          final student = filteredStudents[index];
                          final uid = student['uid'];
                          final status = _attendanceMap[uid];

                          // Simplified View
                          if (isSimplifiedView && _visibleColumns!.contains('Name')) {
                            String displayText = student['name'] ?? 'Unknown';
                            if (_visibleColumns!.contains('Room No') && _studentRoomMap.containsKey(uid)) {
                              displayText += " - Room ${_studentRoomMap[uid]}";
                            }

                            return Card(
                              elevation: 1,
                              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Colors.indigo.withValues(alpha: 0.1),
                                  child: Text(
                                    displayText.isNotEmpty ? displayText[0].toUpperCase() : '?',
                                    style: const TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold),
                                  ),
                                ),
                                title: Text(displayText, style: const TextStyle(fontWeight: FontWeight.bold)),
                              ),
                            );
                          }

                          // Default View
                          Color statusColor = Colors.white38;
                          if (status == 'present') statusColor = Colors.green;
                          if (status == 'absent') statusColor = Colors.red;

                          return Card(
                            elevation: 2,
                            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: status != null ? statusColor.withValues(alpha: 0.5) : Colors.transparent,
                                width: 1,
                              ),
                            ),
                            child: InkWell(
                              onTap: () => _showStudentAttendanceHistory(uid, student['name'] ?? 'Unknown'),
                              borderRadius: BorderRadius.circular(12),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8.0),
                                child: ListTile(
                                leading: Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: Colors.indigo.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Center(
                                    child: Text(
                                      (student['name'] ?? 'U').isNotEmpty ? (student['name'] ?? 'U')[0].toUpperCase() : '?',
                                      style: const TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold, fontSize: 18),
                                    ),
                                  ),
                                ),
                                title: Text(student['name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        const Icon(Icons.email_outlined, size: 14, color: Colors.white38),
                                        const SizedBox(width: 4),
                                        Expanded(child: Text(student['email'] ?? '', style: const TextStyle(color: Colors.white54, fontSize: 12), overflow: TextOverflow.ellipsis)),
                                      ],
                                    ),
                                    if (_studentRoomMap.containsKey(uid)) ...[
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const Icon(Icons.meeting_room_outlined, size: 14, color: Colors.white38),
                                          const SizedBox(width: 4),
                                          Text('Room ${_studentRoomMap[uid]}', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                                        ],
                                      ),
                                    ]
                                  ],
                                ),
                                trailing: _viewOnly
                                    ? Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: statusColor.withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(20),
                                          border: Border.all(color: statusColor.withValues(alpha: 0.5)),
                                        ),
                                        child: Text(
                                          status != null ? status.toUpperCase() : 'NOT MARKED',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                            color: statusColor,
                                          ),
                                        ),
                                      )
                                    : Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          _AttendanceButton(
                                            label: 'Present',
                                            icon: Icons.check,
                                            color: Colors.green,
                                            isSelected: status == 'present',
                                            onTap: () => _markAttendance(uid, 'present'),
                                          ),
                                          const SizedBox(width: 8),
                                          _AttendanceButton(
                                            label: 'Absent',
                                            icon: Icons.close,
                                            color: Colors.red,
                                            isSelected: status == 'absent',
                                            onTap: () => _markAttendance(uid, 'absent'),
                                          ),
                                        ],
                                      ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      bottomNavigationBar: isSimplifiedView 
        ? null 
        : Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1D2E),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  offset: const Offset(0, -2),
                  blurRadius: 10,
                )
              ],
            ),
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _submitAttendance,
              icon: const Icon(Icons.cloud_upload),
              label: const Text('SUBMIT TODAY\'S ATTENDANCE',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6C63FF),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 4,
              ),
            ),
          ),
    );
  }
}

class _AttendanceButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _AttendanceButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: isSelected ? color : color.withValues(alpha: 0.05),
            border: Border.all(color: isSelected ? color : color.withValues(alpha: 0.3), width: 1.5),
            borderRadius: BorderRadius.circular(12),
            boxShadow: isSelected
                ? [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 2))]
                : [],
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 20,
            color: isSelected ? Colors.white : color,
          ),
        ),
      ),
    );
  }
}
