import 'package:uuid/uuid.dart';
import '../models/room_model.dart';
import '../services/database_helper.dart';

class SeedData {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final Uuid _uuid = const Uuid();

  Future<void> seedHostelAndRooms() async {
    final existingRooms = await _dbHelper.getRooms();
    
    // Only seed if database is empty
    if (existingRooms.isNotEmpty) return;

    final roomsToSeed = [
      RoomModel(
        id: _uuid.v4(),
        roomNumber: '101',
        capacity: 2,
        occupantIds: [],
        type: 'Standard',
        rent: 5000.0,
      ),
      RoomModel(
        id: _uuid.v4(),
        roomNumber: '102',
        capacity: 3,
        occupantIds: [],
        type: 'Standard',
        rent: 4000.0,
      ),
      RoomModel(
        id: _uuid.v4(),
        roomNumber: '103',
        capacity: 1,
        occupantIds: [],
        type: 'AC',
        rent: 8000.0,
      ),
      RoomModel(
        id: _uuid.v4(),
        roomNumber: '201',
        capacity: 4,
        occupantIds: [],
        type: 'Standard',
        rent: 3000.0,
      ),
      RoomModel(
        id: _uuid.v4(),
        roomNumber: '202',
        capacity: 2,
        occupantIds: [],
        type: 'AC',
        rent: 7000.0,
      ),
    ];

    for (var room in roomsToSeed) {
      await _dbHelper.insertRoom(room);
    }
  }
}
