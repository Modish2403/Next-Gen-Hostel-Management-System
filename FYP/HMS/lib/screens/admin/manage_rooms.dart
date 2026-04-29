import 'package:flutter/material.dart';
import '../../models/room_model.dart';
import '../../services/database_helper.dart';
import '../../widgets/custom_textfield.dart';
import 'package:uuid/uuid.dart';

class ManageRooms extends StatefulWidget {
  const ManageRooms({super.key});

  @override
  State<ManageRooms> createState() => _ManageRoomsState();
}

class _ManageRoomsState extends State<ManageRooms> {
  final _dbHelper = DatabaseHelper();
  // Filters
  String _selectedType = 'All';
  String _selectedStatus = 'All'; // All, Available, Full, Occupied
  final List<String> _roomTypes = [
    'All',
    'Standard',
    'Single AC',
    'Single Non-AC',
    'Double AC',
    'Double Non-AC',
  ];
  final List<String> _roomStatuses = ['All', 'Available', 'Full', 'Occupied'];
  bool _isInit = true;
  bool _viewOnly = false;
  List<String>? _visibleColumns;

  @override
  void initState() {
    super.initState();
    _dbHelper.loadRooms();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isInit) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Map<String, dynamic>) {
        if (args['filter'] != null && _roomStatuses.contains(args['filter'])) {
          setState(() {
            _selectedStatus = args['filter'];
          });
        }
        if (args['viewOnly'] == true) {
          setState(() => _viewOnly = true);
        }
        if (args['visibleColumns'] is List) {
          setState(() =>
              _visibleColumns = List<String>.from(args['visibleColumns']));
        }
      } else if (args is String && _roomStatuses.contains(args)) {
        setState(() {
          _selectedStatus = args;
        });
      }
      _isInit = false;
    }
  }



  @override
  Widget build(BuildContext context) {
    final isSimplifiedView = _visibleColumns != null;

    return Scaffold(
      backgroundColor: const Color(0xFF121420),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Manage Rooms',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        backgroundColor: const Color(0xFF1A1D2E),
        elevation: 0,
      ),
      floatingActionButton: (_viewOnly || isSimplifiedView)
          ? null
          : FloatingActionButton.extended(
              onPressed: () {
                _showAddRoomDialog(context);
              },
              tooltip: 'Add Room',
              icon: const Icon(Icons.add),
              label: const Text('Add Room'),
            ),
      body: Column(
        children: [
          if (!isSimplifiedView)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedType,
                          decoration: const InputDecoration(
                              labelText: 'Filter by Type',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 0)),
                          items: _roomTypes
                              .map((type) => DropdownMenuItem(
                                  value: type, child: Text(type)))
                              .toList(),
                          onChanged: (val) =>
                              setState(() => _selectedType = val!),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedStatus,
                          decoration: const InputDecoration(
                              labelText: 'Filter by Status',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 0)),
                          items: _roomStatuses
                              .map((status) => DropdownMenuItem(
                                  value: status, child: Text(status)))
                              .toList(),
                          onChanged: (val) =>
                              setState(() => _selectedStatus = val!),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh),
                        onPressed: () {
                          _dbHelper.loadRooms();
                        },
                        tooltip: 'Refresh',
                      )
                    ],
                  ),
                ],
              ),
            ),
          if (!isSimplifiedView) const Divider(),
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (isSimplifiedView) ...[
                  if (_visibleColumns!.contains('Room No'))
                    const Expanded(
                        flex: 2,
                        child: Text('Room No',
                            style: TextStyle(fontWeight: FontWeight.bold))),
                  if (_visibleColumns!.contains('Vacancies'))
                    const Expanded(
                        flex: 2,
                        child: Text('Vacancies',
                            style: TextStyle(fontWeight: FontWeight.bold))),
                  if (_visibleColumns!.contains('Status'))
                    const Expanded(
                        flex: 2,
                        child: Text('Status',
                            style: TextStyle(fontWeight: FontWeight.bold))),
                  if (_visibleColumns!.contains('Type'))
                    const Expanded(
                        flex: 2,
                        child: Text('Type',
                            style: TextStyle(fontWeight: FontWeight.bold))),
                  if (_visibleColumns!.contains('Rent'))
                    const Expanded(
                        flex: 2,
                        child: Text('Rent',
                            style: TextStyle(fontWeight: FontWeight.bold))),
                  if (_visibleColumns!.contains('Occupancy'))
                    const Expanded(
                        flex: 2,
                        child: Text('Occupancy',
                            style: TextStyle(fontWeight: FontWeight.bold))),
                ] else ...[
                  const Expanded(
                      flex: 3,
                      child: Text('Room Info',
                          style: TextStyle(fontWeight: FontWeight.bold))),
                  const Expanded(
                      flex: 4,
                      child: Text('Occupancy Details',
                          style: TextStyle(fontWeight: FontWeight.bold))),
                  const Expanded(
                      flex: 2,
                      child: Text('Rent / Status',
                          style: TextStyle(fontWeight: FontWeight.bold))),
                  if (!_viewOnly)
                    const SizedBox(width: 80), // Actions placeholder
                ]
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<RoomModel>>(
                    stream: _dbHelper.roomsStream,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting &&
                          !snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      var rooms = snapshot.data ?? [];

                      // Client-Side Filtering
                      rooms = rooms.where((room) {
                        final matchesType = _selectedType == 'All' ||
                            room.type == _selectedType;
                        final isFull = room.occupantIds.length >= room.capacity;
                        final isOccupied = room.occupantIds.isNotEmpty;

                        bool matchesStatus = true;
                        if (_selectedStatus == 'Full') matchesStatus = isFull;
                        if (_selectedStatus == 'Available') {
                          matchesStatus = !isFull;
                        }
                        if (_selectedStatus == 'Occupied') {
                          matchesStatus = isOccupied;
                        }

                        return matchesType && matchesStatus;
                      }).toList();

                      if (rooms.isEmpty) {
                        return const Center(
                            child: Text('No rooms found matching criteria'));
                      }

                      // Fetch occupant details for all visible rooms to show names
                      final allOccupantIds =
                          rooms.expand((r) => r.occupantIds).toSet().toList();

                      return FutureBuilder<List<Map<String, dynamic>>>(
                        future: _dbHelper.getUsersByIds(allOccupantIds),
                        builder: (context, userSnapshot) {
                          // Note: We don't show loading here to avoid flickering on stream updates if possible,
                          // but for correctness we should handle it.
                          // Ideally, we'd cache users or have a user stream too.
                          // For now, let's just use empty map if loading to keep UI stable
                          final usersMap = <String, String>{};
                          if (userSnapshot.hasData) {
                            for (var user in userSnapshot.data ?? []) {
                              usersMap[user['uid']] = user['name'] ?? 'Unknown';
                            }
                          }

                          return ListView.builder(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            itemCount: rooms.length,
                            itemBuilder: (context, index) {
                              final room = rooms[index];
                              final occupancy = room.occupantIds.length;
                              final available = room.capacity - occupancy;
                              final isFull = occupancy >= room.capacity;

                              final status =
                                  isFull ? 'Full' : 'Available ($available)';
                              final statusColor =
                                  isFull ? Colors.red : Colors.green;

                              // Generate occupant names string
                              final occupantNames = room.occupantIds
                                  .map((id) => usersMap[id] ?? 'Loading...')
                                  .join(', ');

                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: Padding(
                                  padding: const EdgeInsets.all(12.0),
                                  child: Row(
                                    children: [
                                      if (isSimplifiedView) ...[
                                        if (_visibleColumns!
                                            .contains('Room No'))
                                          Expanded(
                                              flex: 2,
                                              child: Text(room.roomNumber,
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold))),
                                        if (_visibleColumns!
                                            .contains('Vacancies'))
                                          Expanded(
                                              flex: 2,
                                              child: Text('$available',
                                                  style: const TextStyle(
                                                      color: Colors.green,
                                                      fontWeight:
                                                          FontWeight.bold))),
                                        // ... other columns similar to previous implementation
                                        if (_visibleColumns!.contains('Status'))
                                          Expanded(
                                              flex: 2,
                                              child: Text(status,
                                                  style: TextStyle(
                                                      color: statusColor))),
                                      ] else ...[
                                        // Standard View
                                        Expanded(
                                          flex: 3,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text('No: ${room.roomNumber}',
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 16)),
                                              Text(room.type,
                                                  style: const TextStyle(
                                                      fontSize: 12,
                                                      color: Colors.grey)),
                                            ],
                                          ),
                                        ),
                                        Expanded(
                                          flex: 4,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              if (occupancy > 0)
                                                Text(
                                                  'Students: $occupantNames',
                                                  style: const TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: Colors.blueAccent),
                                                ),
                                              Text(
                                                isFull
                                                    ? 'Room is Full'
                                                    : 'Need $available more to full',
                                                style: TextStyle(
                                                    fontSize: 12,
                                                    color: isFull
                                                        ? Colors.red
                                                        : Colors.green,
                                                    fontStyle:
                                                        FontStyle.italic),
                                              ),
                                              Text(
                                                  '($occupancy / ${room.capacity})',
                                                  style: const TextStyle(
                                                      fontSize: 10,
                                                      color: Colors.grey)),
                                            ],
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                  '₹${room.rent.toStringAsFixed(0)}',
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold)),
                                              Text(status,
                                                  style: TextStyle(
                                                      fontSize: 12,
                                                      color: statusColor,
                                                      fontWeight:
                                                          FontWeight.bold)),
                                            ],
                                          ),
                                        ),
                                        if (!_viewOnly)
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IconButton(
                                                icon: const Icon(
                                                    Icons.person_add,
                                                    color: Colors.green),
                                                tooltip: 'Add Student',
                                                onPressed: isFull
                                                    ? null
                                                    : () =>
                                                        _showAddStudentDialog(
                                                            context, room),
                                              ),
                                              PopupMenuButton<String>(
                                                onSelected: (value) {
                                                  if (value == 'edit') {
                                                    _showEditRoomDialog(
                                                        context, room);
                                                  } else if (value ==
                                                      'delete') {
                                                    _deleteRoom(room);
                                                  } else if (value == 'manage_students') {
                                                    _showManageStudentsDialog(context, room);
                                                  }
                                                },
                                                itemBuilder: (context) => [
                                                  const PopupMenuItem(
                                                      value: 'edit',
                                                      child: Text('Edit')),
                                                  const PopupMenuItem(
                                                      value: 'manage_students',
                                                      child: Text('Manage Students')),
                                                  const PopupMenuItem(
                                                      value: 'delete',
                                                      child: Text('Delete')),
                                                ],
                                              ),
                                            ],
                                          ),
                                      ]
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _deleteRoom(RoomModel room) {
    if (room.occupantIds.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Cannot delete currently occupied room! Remove students first.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Room'),
        content: const Text('Are you sure you want to delete this room?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _dbHelper.deleteRoom(room.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Room deleted successfully')),
                );
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showAddRoomDialog(BuildContext context) {
    _showRoomDialog(context, null);
  }

  void _showEditRoomDialog(BuildContext context, RoomModel room) {
    _showRoomDialog(context, room);
  }

  void _showAddStudentDialog(BuildContext context, RoomModel room) async {
    final students = await _dbHelper.getUnassignedStudents();

    if (!context.mounted) return;

    if (students.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("No unassigned students available")));
      return;
    }

    String? selectedStudentId;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text('Add Student to Room ${room.roomNumber}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                    "Capacity: ${room.capacity} | Vacancy: ${room.capacity - room.occupantIds.length}"),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Select Student',
                    border: OutlineInputBorder(),
                  ),
                  items: students.map((s) {
                    return DropdownMenuItem(
                      value: s['uid'] as String,
                      child: Text("${s['name']} (${s['email']})"),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setDialogState(() => selectedStudentId = val);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () async {
                  if (selectedStudentId != null) {
                    final newOccupants = List<String>.from(room.occupantIds)
                      ..add(selectedStudentId!);

                    await _dbHelper.updateRoomOccupants(room.id, newOccupants);

                    if (context.mounted) {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text("Student added to room")));
                    }
                  }
                },
                child: const Text('Add'),
              )
            ],
          );
        },
      ),
    );
  }

  void _showManageStudentsDialog(BuildContext context, RoomModel room) async {
    final occupantDetails = await _dbHelper.getUsersByIds(room.occupantIds);

    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text('Manage Students - Room ${room.roomNumber}'),
            content: occupantDetails.isEmpty
                ? const Text("No students in this room.")
                : SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: occupantDetails.map((student) {
                        return ListTile(
                          title: Text(student['name'] ?? 'Unknown'),
                          subtitle: Text(student['email'] ?? ''),
                          trailing: IconButton(
                            icon: const Icon(Icons.person_remove, color: Colors.red),
                            onPressed: () async {
                              final confirm = await showDialog<bool>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Remove Student?'),
                                  content: Text('Are you sure you want to remove ${student['name']} from this room?'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                    TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remove', style: TextStyle(color: Colors.red))),
                                  ],
                                ),
                              );

                              if (confirm == true) {
                                final newOccupants = List<String>.from(room.occupantIds)..remove(student['uid']);
                                await _dbHelper.updateRoomOccupants(room.id, newOccupants);
                                _dbHelper.loadRooms();
                                
                                // Refresh local state
                                setDialogState(() {
                                  occupantDetails.removeWhere((s) => s['uid'] == student['uid']);
                                  room.occupantIds.remove(student['uid']);
                                });

                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Student removed from room")));
                                  if (occupantDetails.isEmpty) Navigator.pop(ctx);
                                }
                              }
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
            ],
          );
        },
      ),
    );
  }

  void _showRoomDialog(BuildContext context, RoomModel? room) {
    final isEdit = room != null;
    final numberController =
        TextEditingController(text: room?.roomNumber ?? '');
    final capacityController =
        TextEditingController(text: room?.capacity.toString() ?? '');
    final rentController =
        TextEditingController(text: room?.rent.toStringAsFixed(0) ?? '2500');
    final floorController =
        TextEditingController(text: room?.floor.toString() ?? '1');
    final baseRentController =
        TextEditingController(text: room?.baseRent.toStringAsFixed(0) ?? '2500');
    final maintenanceController =
        TextEditingController(text: room?.maintenanceFee.toString() ?? '');
    final electricityController =
        TextEditingController(text: room?.electricityFee.toString() ?? '');
    String selectedType = room?.type ?? 'Standard';
    final List<String> types = [
      'Standard',
      'Single AC',
      'Single Non-AC',
      'Double AC',
      'Double Non-AC'
    ];

    if (!types.contains(selectedType)) {
      selectedType = 'Standard';
    }

    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, setDialogState) {
        return AlertDialog(
          title: Text(isEdit ? 'Edit Room' : 'Add New Room'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomTextField(
                    hintText: 'Room Number', controller: numberController),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedType,
                  decoration: const InputDecoration(
                    labelText: 'Room Type',
                    border: OutlineInputBorder(),
                  ),
                  items: types
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (val) {
                    setDialogState(() {
                      selectedType = val!;
                      // Auto-set Base Rent and Capacity based on Type
                      if (selectedType == 'Single AC') {
                        baseRentController.text = '4000';
                        capacityController.text = '1';
                      } else if (selectedType == 'Single Non-AC') {
                        baseRentController.text = '3700';
                        capacityController.text = '1';
                      } else if (selectedType == 'Double AC') {
                        baseRentController.text = '3500';
                        capacityController.text = '2';
                      } else if (selectedType == 'Double Non-AC') {
                        baseRentController.text = '3000';
                        capacityController.text = '2';
                      } else if (selectedType == 'Standard') {
                        baseRentController.text = '2500';
                        if (capacityController.text == '1' || capacityController.text == '2') {
                          capacityController.text = '3';
                        }
                      }
                      
                      // Update Total Rent
                      final br = double.tryParse(baseRentController.text) ?? 0;
                      final m = double.tryParse(maintenanceController.text) ?? 0;
                      final e = double.tryParse(electricityController.text) ?? 0;
                      rentController.text = (br + m + e).toStringAsFixed(0);
                    });
                  },
                ),
                const SizedBox(height: 12),
                CustomTextField(
                    hintText: 'Capacity',
                    controller: capacityController,
                    readOnly: selectedType != 'Standard',
                    keyboardType: TextInputType.number),
                const SizedBox(height: 12),
                CustomTextField(
                    hintText: 'Floor (e.g. 1)',
                    controller: floorController,
                    keyboardType: TextInputType.number),
                const SizedBox(height: 12),
                const Divider(),
                const Text('Fee Breakdown',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                CustomTextField(
                    hintText: 'Base Rent',
                    controller: baseRentController,
                    readOnly: true, // Controlled by Room Type
                    keyboardType: TextInputType.number),
                const SizedBox(height: 12),
                CustomTextField(
                    hintText: 'Maintenance Fee',
                    controller: maintenanceController,
                    onChanged: (val) {
                      final br = double.tryParse(baseRentController.text) ?? 0;
                      final m = double.tryParse(val) ?? 0;
                      final e = double.tryParse(electricityController.text) ?? 0;
                      setDialogState(() {
                        rentController.text = (br + m + e).toStringAsFixed(0);
                      });
                    },
                    keyboardType: TextInputType.number),
                const SizedBox(height: 12),
                CustomTextField(
                    hintText: 'Electricity Fee',
                    controller: electricityController,
                    onChanged: (val) {
                      final br = double.tryParse(baseRentController.text) ?? 0;
                      final m = double.tryParse(maintenanceController.text) ?? 0;
                      final e = double.tryParse(val) ?? 0;
                      setDialogState(() {
                        rentController.text = (br + m + e).toStringAsFixed(0);
                      });
                    },
                    keyboardType: TextInputType.number),
                const SizedBox(height: 12),
                CustomTextField(
                    hintText: 'Total Rent (Automatic)',
                    controller: rentController,
                    readOnly: true,
                    keyboardType: TextInputType.number),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (numberController.text.isNotEmpty &&
                    capacityController.text.isNotEmpty) {
                  final roomNumber = numberController.text.trim();

                  // Fetch current rooms for duplicate check
                  final existingRooms = await _dbHelper.getRooms();

                  final isDuplicate = existingRooms.any(
                      (r) => r.roomNumber == roomNumber && r.id != room?.id);

                  if (!context.mounted) return;

                  if (isDuplicate) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Room number already exists!'),
                          backgroundColor: Colors.red),
                    );
                    return;
                  }

                  final capacity = int.tryParse(capacityController.text) ?? 1;
                  final floor = int.tryParse(floorController.text) ?? 1;

                  final baseRent =
                      double.tryParse(baseRentController.text) ?? 0.0;
                  final maintenance =
                      double.tryParse(maintenanceController.text) ?? 0.0;
                  final electricity =
                      double.tryParse(electricityController.text) ?? 0.0;
                  final totalRent =
                      baseRent + maintenance + electricity;

                  if (isEdit) {
                    final updatedRoom = RoomModel(
                        id: room.id,
                        roomNumber: roomNumber,
                        capacity: capacity,
                        occupantIds: room.occupantIds,
                        floor: floor,
                        type: selectedType,
                        rent: totalRent,
                        baseRent: baseRent,
                        maintenanceFee: maintenance,
                        electricityFee: electricity);
                    await _dbHelper.updateRoom(updatedRoom);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Room updated successfully')),
                      );
                    }
                  } else {
                    final newRoom = RoomModel(
                        id: const Uuid().v4(),
                        roomNumber: roomNumber,
                        capacity: capacity,
                        occupantIds: [],
                        floor: floor,
                        type: selectedType,
                        rent: totalRent,
                        baseRent: baseRent,
                        maintenanceFee: maintenance,
                        electricityFee: electricity);
                    await _dbHelper.insertRoom(newRoom);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Room added successfully')),
                      );
                    }
                  }

                  if (context.mounted) {
                    Navigator.pop(context);
                  }
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Please fill all required fields'),
                        backgroundColor: Colors.orange),
                  );
                }
              },
              child: Text(isEdit ? 'Save' : 'Add'),
            ),
          ],
        );
      }),
    );
  }
}
