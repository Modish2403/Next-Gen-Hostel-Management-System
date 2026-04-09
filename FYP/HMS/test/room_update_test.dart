import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:hostel_management_system/services/database_helper.dart';
import 'package:hostel_management_system/models/room_model.dart';
import 'package:uuid/uuid.dart';

void main() {
  test('Test Room Add and Edit', () async {
    // Initialize FFI
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    final dbHelper = DatabaseHelper();

    // 2. Add a Room
    final roomId = const Uuid().v4();
    final room = RoomModel(
        id: roomId,
        roomNumber: '101',
        capacity: 2,
        occupantIds: [],
        type: 'Standard',
        rent: 5000.0);
    await dbHelper.insertRoom(room);

    // Verify insertion
    var rooms = await dbHelper.getRooms();
    expect(rooms.length, 1);
    expect(rooms.first.roomNumber, '101');
    expect(rooms.first.rent, 5000.0);

    // 3. Edit the Room
    final updatedRoom = RoomModel(
        id: roomId,
        roomNumber: '102', // Change number
        capacity: 3, // Change capacity
        occupantIds: [],
        type: 'AC', // Change type
        rent: 6000.0 // Change rent
        );
    await dbHelper.updateRoom(updatedRoom);

    // Verify update
    rooms = await dbHelper.getRooms();
    expect(rooms.length, 1);
    expect(rooms.first.roomNumber, '102');
    expect(rooms.first.capacity, 3);
    expect(rooms.first.type, 'AC');
    expect(rooms.first.rent, 6000.0);
  });
}
