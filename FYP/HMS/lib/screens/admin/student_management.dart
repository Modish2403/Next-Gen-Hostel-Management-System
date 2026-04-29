import 'package:flutter/material.dart';
import '../../services/database_helper.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';

class StudentManagement extends StatefulWidget {
  const StudentManagement({super.key});

  @override
  State<StudentManagement> createState() => _StudentManagementState();
}

class _StudentManagementState extends State<StudentManagement> {
  final _dbHelper = DatabaseHelper();
  List<Map<String, dynamic>> _allStudents = [];
  List<Map<String, dynamic>> _filteredStudents = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();
  bool _viewOnly = false;
  bool _isInit = true;

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  List<String>? _visibleColumns;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isInit) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Map<String, dynamic>) {
        if (args['viewOnly'] == true) {
          setState(() => _viewOnly = true);
        }
        if (args['visibleColumns'] is List) {
          setState(() =>
              _visibleColumns = List<String>.from(args['visibleColumns']));
        }
      }
      _isInit = false;
    }
  }

  void _loadStudents() async {
    setState(() => _isLoading = true);
    final students = await _dbHelper.getUsersByRole('student');
    // For each student, find their room
    final List<Map<String, dynamic>> studentsWithRooms = [];

    for (var student in students) {
      final room = await _dbHelper.getStudentRoom(student['uid']);
      final studentData = Map<String, dynamic>.from(student);
      studentData['roomNumber'] = room?.roomNumber ?? 'Not Allocated';
      // Normalize data/handle nulls
      studentData['age'] = studentData['age'] ?? 'N/A';
      studentData['gender'] = studentData['gender'] ?? 'N/A';
      studentData['contact'] = studentData['contact'] ?? 'N/A';

      // Format Admission Date
      String admissionDate = 'N/A';
      if (studentData['createdAt'] != null) {
        try {
          final date = DateTime.parse(studentData['createdAt']);
          admissionDate = DateFormat('yyyy-MM-dd').format(date);
        } catch (_) {}
      } else if (studentData['admissionDate'] != null) {
        admissionDate = studentData['admissionDate'];
      }
      studentData['admissionDateDisplay'] = admissionDate;

      studentsWithRooms.add(studentData);
    }

    if (mounted) {
      setState(() {
        _allStudents = studentsWithRooms;
        _filteredStudents = studentsWithRooms;
        _isLoading = false;
      });
      _filterStudents(_searchController.text);
    }
  }

  void _filterStudents(String query) {
    if (query.isEmpty) {
      setState(() => _filteredStudents = _allStudents);
    } else {
      setState(() {
        _filteredStudents = _allStudents.where((student) {
          final name = (student['name'] ?? '').toLowerCase();
          final email = (student['email'] ?? '').toLowerCase();
          final id = (student['uid'] ?? '').toLowerCase();
          final q = query.toLowerCase();
          return name.contains(q) || email.contains(q) || id.contains(q);
        }).toList();
      });
    }
  }

  void _deleteStudent(String uid) async {
    await _dbHelper.deleteUser(uid);
    _loadStudents();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Student removed successfully')));
    }
  }

  void _confirmDelete(String uid, String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Student'),
        content: Text('Are you sure you want to remove $name?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(context);
              _deleteStudent(uid);
            },
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  void _addStudent() {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    final ageController = TextEditingController();
    final contactController = TextEditingController();
    String selectedGender = 'Male';
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, setDialogState) {
        return AlertDialog(
          title: const Text('Add New Student'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Name'),
                    validator: (v) => v!.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: emailController,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: (v) => v!.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: passwordController,
                    decoration: const InputDecoration(labelText: 'Password'),
                    obscureText: true,
                    validator: (v) => v!.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: ageController,
                          decoration: const InputDecoration(labelText: 'Age'),
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedGender,
                          decoration:
                              const InputDecoration(labelText: 'Gender'),
                          items: ['Male']
                              .map((g) =>
                                  DropdownMenuItem(value: g, child: Text(g)))
                              .toList(),
                          onChanged: (v) =>
                              setDialogState(() => selectedGender = v!),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: contactController,
                    decoration:
                        const InputDecoration(labelText: 'Contact Number'),
                    keyboardType: TextInputType.phone,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  final newUser = {
                    'name': nameController.text.trim(),
                    'email': emailController.text.trim(),
                    'role': 'student',
                    'createdAt': DateTime.now().toIso8601String(),
                    'age': int.tryParse(ageController.text),
                    'gender': selectedGender,
                    'contact': contactController.text.trim(),
                    'admissionDate': DateTime.now()
                        .toIso8601String(), // Or same as createdAt
                  };

                  final result = await _dbHelper.insertUser(newUser, passwordController.text);
                  if (context.mounted) {
                    if (result['success'] == true) {
                      Navigator.pop(context);
                      _loadStudents();
                      ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Student Added')));
                    } else {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Error Adding Student'),
                          content: Text(result['message'] ?? 'Unknown error occurred'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))
                          ],
                        )
                      );
                    }
                  }
                }
              },
              child: const Text('Add'),
            ),
          ],
        );
      }),
    );
  }

  void _editStudent(Map<String, dynamic> student) {
    final nameController = TextEditingController(text: student['name']);
    final emailController = TextEditingController(text: student['email']);
    final ageController =
        TextEditingController(text: student['age']?.toString() ?? '');
    final contactController = TextEditingController(text: student['contact']);
    String selectedGender =
        ['Male', 'Female', 'Other'].contains(student['gender'])
            ? student['gender']
            : 'Other';
    final formKey = GlobalKey<FormState>();

    // Store original createdAt/admissionDate to preserve them
    final String createdAt =
        student['createdAt'] ?? DateTime.now().toIso8601String();
    final String admissionDate =
        student['admissionDate'] ?? DateTime.now().toIso8601String();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, setDialogState) {
        return AlertDialog(
          title: const Text('Edit Student'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Name'),
                    validator: (v) => v!.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: emailController,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: (v) => v!.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  // Password field removed for edit slightly for safety, or we can keep it optional?
                  // Usually admin resets password separately, but let's assume we don't edit password here easily unless requested.
                  // For now, let's allow editing other details.
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: ageController,
                          decoration: const InputDecoration(labelText: 'Age'),
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedGender,
                          decoration:
                              const InputDecoration(labelText: 'Gender'),
                          items: ['Male', 'Female', 'Other']
                              .map((g) =>
                                  DropdownMenuItem(value: g, child: Text(g)))
                              .toList(),
                          onChanged: (v) =>
                              setDialogState(() => selectedGender = v!),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: contactController,
                    decoration:
                        const InputDecoration(labelText: 'Contact Number'),
                    keyboardType: TextInputType.phone,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  final updatedUser = {
                    'uid': student['uid'],
                    'name': nameController.text.trim(),
                    'email': emailController.text.trim(),
                    'role': 'student',
                    'createdAt': createdAt,
                    'age': int.tryParse(ageController.text),
                    'gender': selectedGender,
                    'contact': contactController.text.trim(),
                    'admissionDate': admissionDate,
                  };

                  final result = await _dbHelper.updateUser(updatedUser);
                  if (context.mounted) {
                    if (result['success'] == true) {
                      Navigator.pop(context);
                      _loadStudents();
                      ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Student Updated')));
                    } else {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Error Updating Student'),
                          content: Text(result['message'] ?? 'Unknown error occurred'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))
                          ],
                        )
                      );
                    }
                  }
                }
              },
              child: const Text('Update'),
            ),
          ],
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Column Definitions Map
    final Map<String, DataColumn> allColumns = {
      'ID': const DataColumn(label: Text('ID')),
      'Name': const DataColumn(label: Text('Name')),
      'Age': const DataColumn(label: Text('Age')),
      'Gender': const DataColumn(label: Text('Gender')),
      'Room No': const DataColumn(label: Text('Room No')),
      'Admission Date': const DataColumn(label: Text('Admission Date')),
      'Contact': const DataColumn(label: Text('Contact')),
      'Email': const DataColumn(label: Text('Email')),
    };

    // Determine which columns to show
    List<DataColumn> columnsToShow = [];
    if (_visibleColumns != null) {
      for (var colName in _visibleColumns!) {
        if (allColumns.containsKey(colName)) {
          columnsToShow.add(allColumns[colName]!);
        }
      }
    } else {
      columnsToShow = allColumns.values.toList();
    }

    if (!_viewOnly) {
      columnsToShow.add(const DataColumn(label: Text('Actions')));
    }

    return Scaffold(
      backgroundColor: const Color(0xFF121420),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Student Management',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        backgroundColor: const Color(0xFF1A1D2E),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadStudents,
            tooltip: 'Refresh',
          ),
        ],
      ),
      floatingActionButton: _viewOnly
          ? null
          : FloatingActionButton.extended(
              onPressed: _addStudent,
              icon: const Icon(Icons.add),
              label: const Text('Add Student'),
            ),
      body: Column(
        children: [
          // Search Box - Only show if NO custom columns are set (i.e. full view) OR if we decide search is always useful.
          // User said "Simple list or table". Search might be "unrelated info" or useful?
          // Let's keep search for now as it helps find students in the list.
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                labelText: 'Search by Name, Email, or ID',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    _filterStudents('');
                  },
                ),
              ),
              onChanged: _filterStudents,
            ),
          ),
          // Student List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredStudents.isEmpty
                    ? const Center(child: Text('No students found.'))
                    : SingleChildScrollView(
                        scrollDirection: Axis.vertical,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            columns: columnsToShow,
                            rows: _filteredStudents.asMap().entries.map((entry) {
                              final index = entry.key + 1;
                              final student = entry.value;
                              
                              // Define all possible cells mapped by column name
                              final Map<String, DataCell> allCells = {
                                'ID': DataCell(Text(
                                  index.toString(),
                                  style: const TextStyle(fontFamily: 'Courier'),
                                )),
                                'Name': DataCell(Text(student['name'] ?? '')),
                                'Age': DataCell(
                                    Text(student['age']?.toString() ?? 'N/A')),
                                'Gender':
                                    DataCell(Text(student['gender'] ?? 'N/A')),
                                'Room No': DataCell(
                                    Text(student['roomNumber'] ?? 'N/A')),
                                'Admission Date': DataCell(Text(
                                    student['admissionDateDisplay'] ?? 'N/A')),
                                'Contact':
                                    DataCell(Text(student['contact'] ?? 'N/A')),
                                'Email': DataCell(Text(student['email'] ?? '')),
                              };

                              List<DataCell> cellsToShow = [];
                              if (_visibleColumns != null) {
                                for (var colName in _visibleColumns!) {
                                  if (allCells.containsKey(colName)) {
                                    cellsToShow.add(allCells[colName]!);
                                  }
                                }
                              } else {
                                cellsToShow = allCells.values.toList();
                              }

                              if (!_viewOnly) {
                                cellsToShow.add(DataCell(
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit,
                                            color: Colors.blue),
                                        onPressed: () => _editStudent(student),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete,
                                            color: Colors.red),
                                        onPressed: () => _confirmDelete(
                                            student['uid'],
                                            student['name'] ?? 'Student'),
                                      ),
                                    ],
                                  ),
                                ));
                              }

                              return DataRow(cells: cellsToShow);
                            }).toList(),
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
