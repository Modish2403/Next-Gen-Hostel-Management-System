import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/database_helper.dart';
import '../../widgets/custom_textfield.dart';

class StudentProfileScreen extends StatefulWidget {
  const StudentProfileScreen({super.key});

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  final _authService = AuthService();
  final _dbHelper = DatabaseHelper();
  final _formKey = GlobalKey<FormState>();

  bool _isLoading = true;
  bool _isEditing = false;
  UserModel? _user;

  // Controllers
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _ageController;
  late TextEditingController _contactController;
  late TextEditingController _fatherNameController;
  late TextEditingController _motherNameController;
  late TextEditingController _parentContactController;
  late TextEditingController _stateController;
  late TextEditingController _districtController;
  late TextEditingController _addressController;
  late TextEditingController _aadharController;

  String? _selectedGender;
  String? _selectedBloodGroup;

  final List<String> _bloodGroups = [
    'A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'
  ];

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    _loadUserData();
  }

  void _initializeControllers() {
    _nameController = TextEditingController();
    _emailController = TextEditingController();
    _ageController = TextEditingController();
    _contactController = TextEditingController();
    _fatherNameController = TextEditingController();
    _motherNameController = TextEditingController();
    _parentContactController = TextEditingController();
    _stateController = TextEditingController();
    _districtController = TextEditingController();
    _addressController = TextEditingController();
    _aadharController = TextEditingController();
  }

  void _loadUserData() async {
    final user = _authService.currentUser;
    if (user != null) {
      final userDataMap = await _dbHelper.getUserById(user.uid);
      if (userDataMap != null && mounted) {
        setState(() {
          _user = UserModel(
            uid: userDataMap['uid'],
            email: userDataMap['email'],
            name: userDataMap['name'],
            role: userDataMap['role'],
            age: userDataMap['age'],
            gender: userDataMap['gender'],
            contact: userDataMap['contact'],
            admissionDate: userDataMap['admissionDate'],
            fatherName: userDataMap['fatherName'],
            motherName: userDataMap['motherName'],
            parentContact: userDataMap['parentContact'],
            state: userDataMap['state'],
            district: userDataMap['district'],
            address: userDataMap['address'],
            aadharNumber: userDataMap['aadharNumber'],
            bloodGroup: userDataMap['bloodGroup'],
          );

          _nameController.text = _user?.name ?? '';
          _emailController.text = _user?.email ?? '';
          _ageController.text = _user?.age?.toString() ?? '';
          _contactController.text = _user?.contact ?? '';
          _fatherNameController.text = _user?.fatherName ?? '';
          _motherNameController.text = _user?.motherName ?? '';
          _parentContactController.text = _user?.parentContact ?? '';
          _stateController.text = _user?.state ?? '';
          _districtController.text = _user?.district ?? '';
          _addressController.text = _user?.address ?? '';
          _aadharController.text = _user?.aadharNumber ?? '';

          _selectedGender = _user?.gender;
          if (_selectedGender != null &&
              !['Male', 'Female', 'Other'].contains(_selectedGender)) {
            _selectedGender = null;
          }
          _selectedBloodGroup = _user?.bloodGroup;
          if (_selectedBloodGroup != null &&
              !_bloodGroups.contains(_selectedBloodGroup)) {
            _selectedBloodGroup = null;
          }

          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _ageController.dispose();
    _contactController.dispose();
    _fatherNameController.dispose();
    _motherNameController.dispose();
    _parentContactController.dispose();
    _stateController.dispose();
    _districtController.dispose();
    _addressController.dispose();
    _aadharController.dispose();
    super.dispose();
  }

  void _saveProfile() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      final updatedData = {
        'uid': _user!.uid,
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'age': int.tryParse(_ageController.text),
        'gender': _selectedGender,
        'contact': _contactController.text.trim(),
        'fatherName': _fatherNameController.text.trim(),
        'motherName': _motherNameController.text.trim(),
        'parentContact': _parentContactController.text.trim(),
        'state': _stateController.text.trim(),
        'district': _districtController.text.trim(),
        'address': _addressController.text.trim(),
        'aadharNumber': _aadharController.text.trim(),
        'bloodGroup': _selectedBloodGroup,
      };

      await _dbHelper.updateUser(updatedData);

      if (mounted) {
        setState(() {
          _isLoading = false;
          _isEditing = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile Updated Successfully')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF121420),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF121420),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('My Profile',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        backgroundColor: const Color(0xFF1A1D2E),
        elevation: 0,
        actions: [
          TextButton.icon(
            onPressed: () {
              if (_isEditing) {
                _saveProfile();
              } else {
                setState(() => _isEditing = true);
              }
            },
            icon: Icon(_isEditing ? Icons.save : Icons.edit,
                color: Colors.blueAccent, size: 18),
            label: Text(_isEditing ? 'Save' : 'Edit',
                style: const TextStyle(color: Colors.blueAccent)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Profile Header
              _buildProfileHeader(),
              const SizedBox(height: 24),

              // Personal Details Section
              _buildSectionCard(
                title: 'Personal Details',
                icon: Icons.person,
                children: [
                  _buildInfoRow('Full Name', _nameController.text, Icons.person),
                  _buildInfoRow('Email', _emailController.text, Icons.email),
                  _buildInfoRow(
                      'Age', _ageController.text.isEmpty ? 'Not set' : _ageController.text, Icons.cake),
                  _buildInfoRow('Gender', _selectedGender ?? 'Not set', Icons.male),
                  _buildInfoRow('Blood Group', _selectedBloodGroup ?? 'Not set',
                      Icons.bloodtype),
                  _buildInfoRow(
                      'Contact', _contactController.text.isEmpty ? 'Not set' : _contactController.text, Icons.phone),
                  _buildInfoRow('Aadhaar', _aadharController.text.isEmpty ? 'Not set' : _aadharController.text,
                      Icons.fingerprint),
                ],
              ),
              const SizedBox(height: 16),

              // Parent Details Section
              _buildSectionCard(
                title: 'Parent & Guardian',
                icon: Icons.family_restroom,
                children: [
                  _buildInfoRow("Father's Name",
                      _fatherNameController.text.isEmpty ? 'Not set' : _fatherNameController.text, Icons.person_outline),
                  _buildInfoRow("Mother's Name",
                      _motherNameController.text.isEmpty ? 'Not set' : _motherNameController.text, Icons.person_outline),
                  _buildInfoRow("Parent Contact",
                      _parentContactController.text.isEmpty ? 'Not set' : _parentContactController.text, Icons.phone_android),
                ],
              ),
              const SizedBox(height: 16),

              // Address Section
              _buildSectionCard(
                title: 'Address Details',
                icon: Icons.home,
                children: [
                  _buildInfoRow("Address",
                      _addressController.text.isEmpty ? 'Not set' : _addressController.text, Icons.location_on),
                  _buildInfoRow("State",
                      _stateController.text.isEmpty ? 'Not set' : _stateController.text, Icons.map),
                  _buildInfoRow("District",
                      _districtController.text.isEmpty ? 'Not set' : _districtController.text, Icons.location_city),
                ],
              ),
              const SizedBox(height: 24),

              // Edit Form (shown when editing)
              if (_isEditing) ...[
                _buildEditSection(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6C63FF), Color(0xFF3F3D9E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                (_user?.name ?? 'S').isNotEmpty
                    ? (_user!.name ?? 'S')[0].toUpperCase()
                    : 'S',
                style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: Colors.white),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_user?.name ?? 'Student',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(_user?.email ?? '',
                    style: const TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'ID: ${(_user?.uid ?? '').length > 8 ? _user!.uid.substring(0, 8) : _user?.uid ?? ''}',
                    style:
                        const TextStyle(color: Colors.white60, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E2233),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Icon(icon, color: Colors.blueAccent, size: 20),
                const SizedBox(width: 8),
                Text(title,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
              ],
            ),
          ),
          const Divider(color: Colors.white12, height: 1),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.white38),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Text(label,
                style: const TextStyle(color: Colors.white54, fontSize: 13)),
          ),
          Expanded(
            flex: 3,
            child: Text(value,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w500, fontSize: 14),
                textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }

  Widget _buildEditSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2233),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.blueAccent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.edit, color: Colors.blueAccent, size: 20),
              SizedBox(width: 8),
              Text('Edit Details',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white)),
            ],
          ),
          const SizedBox(height: 16),
          CustomTextField(
              controller: _nameController, hintText: 'Full Name', icon: Icons.person),
          const SizedBox(height: 12),
          CustomTextField(
              controller: _emailController,
              hintText: 'Email',
              icon: Icons.email,
              readOnly: true),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: CustomTextField(
                    controller: _ageController,
                    hintText: 'Age',
                    icon: Icons.calendar_month,
                    keyboardType: TextInputType.number),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedGender,
                  dropdownColor: const Color(0xFF2A2D3E),
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Gender',
                    labelStyle: TextStyle(color: Colors.white54),
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.male, color: Colors.white38),
                    enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.white24)),
                  ),
                  items: ['Male', 'Female', 'Other']
                      .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedGender = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _selectedBloodGroup,
            dropdownColor: const Color(0xFF2A2D3E),
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Blood Group',
              labelStyle: TextStyle(color: Colors.white54),
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.bloodtype, color: Colors.white38),
              enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.white24)),
            ),
            items: _bloodGroups
                .map((bg) => DropdownMenuItem(value: bg, child: Text(bg)))
                .toList(),
            onChanged: (v) => setState(() => _selectedBloodGroup = v),
          ),
          const SizedBox(height: 12),
          CustomTextField(
              controller: _contactController,
              hintText: 'Contact Number',
              icon: Icons.phone,
              keyboardType: TextInputType.phone),
          const SizedBox(height: 12),
          CustomTextField(
              controller: _aadharController,
              hintText: 'Aadhaar Number',
              icon: Icons.fingerprint,
              keyboardType: TextInputType.number),
          const SizedBox(height: 16),
          const Divider(color: Colors.white12),
          const SizedBox(height: 8),
          const Text('Parent Details',
              style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.bold,
                  fontSize: 14)),
          const SizedBox(height: 12),
          CustomTextField(
              controller: _fatherNameController,
              hintText: "Father's Name",
              icon: Icons.person_outline),
          const SizedBox(height: 12),
          CustomTextField(
              controller: _motherNameController,
              hintText: "Mother's Name",
              icon: Icons.person_outline),
          const SizedBox(height: 12),
          CustomTextField(
              controller: _parentContactController,
              hintText: "Parent's Contact",
              icon: Icons.phone_android,
              keyboardType: TextInputType.phone),
          const SizedBox(height: 16),
          const Divider(color: Colors.white12),
          const SizedBox(height: 8),
          const Text('Address',
              style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.bold,
                  fontSize: 14)),
          const SizedBox(height: 12),
          CustomTextField(
              controller: _addressController,
              hintText: "Permanent Address",
              icon: Icons.home,
              maxLines: 3),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: CustomTextField(
                    controller: _stateController,
                    hintText: 'State',
                    icon: Icons.map),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: CustomTextField(
                    controller: _districtController,
                    hintText: 'District',
                    icon: Icons.location_city),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saveProfile,
              icon: const Icon(Icons.save),
              label: const Text('Save Profile'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6C63FF),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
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
