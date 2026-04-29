class RoomModel {
  final String id;
  final String roomNumber;
  final int capacity;
  final List<String> occupantIds;
  final int floor;
  final String type; // e.g., 'Single', 'Double', 'AC'
  final double rent;
  final double baseRent;
  final double maintenanceFee;
  final double electricityFee;

  double get foodFee => 4000.0;
  double get totalRent => rent + foodFee;

  RoomModel({
    required this.id,
    required this.roomNumber,
    required this.capacity,
    required this.occupantIds,
    this.floor = 1,
    this.type = 'Standard',
    this.rent = 0.0,
    this.baseRent = 0.0,
    this.maintenanceFee = 0.0,
    this.electricityFee = 0.0,
  });

  factory RoomModel.fromMap(Map<String, dynamic> data, String? id) {
    return RoomModel(
      id: id ?? data['id']?.toString() ?? '',
      roomNumber: data['roomNumber'] ?? '',
      capacity: data['capacity'] ?? 0,
      occupantIds: List<String>.from(data['occupantIds'] ?? []),
      floor: data['floor'] ?? 1,
      type: data['type'] ?? 'Standard',
      rent: (data['rent'] ?? 0.0).toDouble(),
      baseRent: (data['baseRent'] ?? 0.0).toDouble(),
      maintenanceFee: (data['maintenanceFee'] ?? 0.0).toDouble(),
      electricityFee: (data['electricityFee'] ?? 0.0).toDouble(),
    );
  }
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'roomNumber': roomNumber,
      'capacity': capacity,
      'occupantIds': occupantIds,
      'floor': floor,
      'type': type,
      'rent': rent,
      'baseRent': baseRent,
      'maintenanceFee': maintenanceFee,
      'electricityFee': electricityFee,
    };
  }
}
