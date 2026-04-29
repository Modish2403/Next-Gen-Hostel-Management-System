import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../models/room_model.dart';
import '../../models/room_request_model.dart';
import '../../services/auth_service.dart';
import '../../services/database_helper.dart';
import 'payment_screen.dart';

class RoomSelection extends StatefulWidget {
  const RoomSelection({super.key});

  @override
  State<RoomSelection> createState() => _RoomSelectionState();
}

class _RoomSelectionState extends State<RoomSelection> {
  final _dbHelper = DatabaseHelper();
  final _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _dbHelper.loadRooms();
  }

  void _bookRoom(RoomModel room) async {
    final user = _authService.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please login first')));
      return;
    }

    // Check if room is full first
    if (room.occupantIds.length >= room.capacity) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Room is full!')));
      return;
    }

    // Check if user already has a room
    final existingRoom = await _dbHelper.getStudentRoom(user.uid);
    if (existingRoom != null) {
      if (existingRoom.id == room.id) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('You are already booked in this room.')));
        }
        return;
      }

      // --- Room Change Request Flow ---
      // 1. Check if they have a pending request already
      final pendingRequest = await _dbHelper.getStudentPendingRequest(user.uid);
      if (pendingRequest != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('You already have a pending room change request.')));
        return;
      }

      // 2. Check if they have paid their existing fees
      final payments = await _dbHelper.getStudentPayments(user.uid);
      double totalPaid = 0;
      for (var p in payments) {
        totalPaid += (p['amount'] as num).toDouble();
      }

      if (totalPaid < existingRoom.totalRent) {
        if (mounted) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Action Required'),
              content: Text(
                  'You currently have unpaid fees (Paid: \u20B9${totalPaid.toStringAsFixed(0)} / Required: \u20B9${existingRoom.totalRent.toStringAsFixed(0)}).\n\nYou must pay your current room fees before requesting a room switch.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
        return;
      }

      // 3. Ask for confirmation to proceed to payment for the switch
      if (mounted) {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Request Room Change?'),
            content: Text(
                'You are currently in Room ${existingRoom.roomNumber}. To request a switch to Room ${room.roomNumber}, you must pay the first month\'s fee (\u20B9${room.totalRent.toStringAsFixed(0)}). Your request will then be sent to the Admin for approval.'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel')),
              ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Proceed to Pay')),
            ],
          ),
        );

        if (confirm != true) return;
        
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PaymentScreen(
              room: room, 
              isRoomChange: true, 
              currentRoomId: existingRoom.id,
            ),
          ),
        );
      }
      return;
      // End of Room Change Request Flow
    }

    if (!mounted) return;

    // --- First time booking (no existing room) ---
    try {
      // Update occupants directly for first-time booking
      final newOccupants = List<String>.from(room.occupantIds)..add(user.uid);
      final rowsAffected = await _dbHelper.updateRoomOccupants(room.id, newOccupants);

      if (!mounted) return;

      if (rowsAffected > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Room Booked Successfully!')));

        // Go back to dashboard to refresh state
        Navigator.of(context)
            .popUntil((route) => route.settings.name == '/student_dashboard');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Database update failed')));
      }
    } catch (e) {
      debugPrint("Booking Error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Booking failed: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121420),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Available Rooms',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        backgroundColor: const Color(0xFF1A1D2E),
        elevation: 0,
      ),
      body: StreamBuilder<List<RoomModel>>(
        stream: _dbHelper.roomsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final rooms = snapshot.data ?? [];
          if (rooms.isEmpty) {
            return const Center(child: Text('No rooms available.'));
          }

          // 2. Fetch User Names for all occupants in these rooms
          // Collect all unique user IDs
          final allOccupantIds =
              rooms.expand((r) => r.occupantIds).toSet().toList();

          return FutureBuilder<List<Map<String, dynamic>>>(
            future: _dbHelper.getUsersByIds(allOccupantIds),
            builder: (context, userSnapshot) {
              if (userSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              // Create a Map for quick lookup: uid -> name
              final usersMap = <String, String>{};
              for (var user in userSnapshot.data ?? []) {
                usersMap[user['uid']] = user['name'] ?? 'Unknown';
              }

              return GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.8, // Taller for names
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                ),
                itemCount: rooms.length,
                itemBuilder: (context, index) {
                  final room = rooms[index];
                  final isFull = room.occupantIds.length >= room.capacity;

                  return GestureDetector(
                    onTap:
                        isFull ? null : () => _showBookingDialog(context, room),
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E2233),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: (isFull ? Colors.redAccent : Colors.blueAccent)
                              .withValues(alpha: 0.2),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              room.type.contains('AC') ? Icons.ac_unit : Icons.bedroom_parent,
                              size: 44,
                              color: isFull ? Colors.white24 : (room.type.contains('AC') ? Colors.cyanAccent : Colors.blueAccent),
                            ),
                            const SizedBox(height: 12),
                            Text('Room ${room.roomNumber}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w900, fontSize: 18, color: Colors.white, letterSpacing: 0.5)),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.white10,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(room.type.toUpperCase(),
                                  style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold)),
                            ),
                            const SizedBox(height: 8),
                            Text('${room.occupantIds.length}/${room.capacity}',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: isFull ? Colors.redAccent : Colors.greenAccent)),
                            const SizedBox(height: 12),
                            // Display Occupant Names
                            if (room.occupantIds.isNotEmpty) ...[
                              const Divider(color: Colors.white10),
                              const Text('Occupants:',
                                  style: TextStyle(
                                      fontSize: 10, color: Colors.white38, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              ...room.occupantIds.map((uid) {
                                final name = usersMap[uid] ?? 'Member';
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 2),
                                  child: Text(
                                    name,
                                    style: const TextStyle(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.w500),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              }),
                            ],
                            if (isFull)
                              Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.redAccent.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
                                  ),
                                  child: const Text('FULL',
                                      style: TextStyle(
                                          color: Colors.redAccent,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 11,
                                          letterSpacing: 1.0)),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  void _showBookingDialog(BuildContext context, RoomModel room) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Book Room ${room.roomNumber}?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Are you sure you want to book this room?'),
            const SizedBox(height: 16),
            const Text('Fee Details:',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildFeeRow('Base Rent', room.baseRent),
            _buildFeeRow('Maintenance', room.maintenanceFee),
            _buildFeeRow('Electricity', room.electricityFee),
            _buildFeeRow('Food Fee', room.foodFee),
            const Divider(),
            _buildFeeRow('Total Monthly Rent', room.totalRent, isTotal: true),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _bookRoom(room);
            },
            child: const Text('Confirm Booking'),
          ),
        ],
      ),
    );
  }

  Widget _buildFeeRow(String label, double amount, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
                  fontSize: isTotal ? 16 : 14)),
          Text('₹${amount.toStringAsFixed(2)}',
              style: TextStyle(
                  fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
                  fontSize: isTotal ? 16 : 14,
                  color: isTotal ? Colors.blueAccent : Colors.black87)),
        ],
      ),
    );
  }
}
