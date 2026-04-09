class UserModel {
  final String uid;
  final String email;
  final String? name;
  final String role; // 'student' or 'admin'
  final int? age;
  final String? gender;
  final String? contact;
  final String? admissionDate;

  final String? fatherName;
  final String? motherName;
  final String? parentContact;
  final String? state;
  final String? district;
  final String? address;
  final String? aadharNumber;
  final String? bloodGroup;

  UserModel({
    required this.uid,
    required this.email,
    this.name,
    required this.role,
    this.age,
    this.gender,
    this.contact,
    this.admissionDate,
    this.fatherName,
    this.motherName,
    this.parentContact,
    this.state,
    this.district,
    this.address,
    this.aadharNumber,
    this.bloodGroup,
  });
  factory UserModel.fromMap(Map<String, dynamic> map, String uid) {
    return UserModel(
      uid: uid,
      email: map['email'] ?? '',
      name: map['name'],
      role: map['role'] ?? 'student',
      age: map['age'],
      gender: map['gender'],
      contact: map['contact'],
      admissionDate: map['admissionDate'],
      fatherName: map['fatherName'],
      motherName: map['motherName'],
      parentContact: map['parentContact'],
      state: map['state'],
      district: map['district'],
      address: map['address'],
      aadharNumber: map['aadharNumber'],
      bloodGroup: map['bloodGroup'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'name': name,
      'role': role,
      'age': age,
      'gender': gender,
      'contact': contact,
      'admissionDate': admissionDate,
      'fatherName': fatherName,
      'motherName': motherName,
      'parentContact': parentContact,
      'state': state,
      'district': district,
      'address': address,
      'aadharNumber': aadharNumber,
      'bloodGroup': bloodGroup,
    };
  }
}

