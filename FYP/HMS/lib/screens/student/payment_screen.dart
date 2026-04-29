import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../models/payment_model.dart';

import '../../services/auth_service.dart';
import '../../services/database_helper.dart';

import '../../models/room_model.dart';
import '../../models/room_request_model.dart';
import 'payment_history_screen.dart';

class PaymentScreen extends StatefulWidget {
  final RoomModel room;
  final bool isRoomChange;
  final String? currentRoomId;
  final double? pendingAmount;

  const PaymentScreen({
    super.key, 
    required this.room,
    this.isRoomChange = false,
    this.currentRoomId,
    this.pendingAmount,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _authService = AuthService();
  final _dbHelper = DatabaseHelper();
  bool _isLoading = false;

  // Amount calculation now handled by _effectiveAmount getter below state definitions

  // Bank Transfer form controllers
  final _accountHolderController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _confirmAccountController = TextEditingController();
  final _ifscController = TextEditingController();
  final _bankNameController = TextEditingController();
  final _bankFormKey = GlobalKey<FormState>();

  Map<String, bool> _selectedCategories = {
    'Room Rent': true,
    'Maintenance Fee': true,
    'Electricity Fee': true,
    'Food Fee': true,
  };
  Set<String> _paidCategories = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    
    if (widget.isRoomChange) {
      _selectedCategories = {
        'Room Rent': true,
        'Maintenance Fee': false,
        'Electricity Fee': false,
        'Food Fee': false,
      };
    }
    _loadPaymentHistory();
  }

  Future<void> _loadPaymentHistory() async {
    final user = _authService.currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);
    try {
      final payments = await _dbHelper.getStudentPayments(user.uid);
      final now = DateTime.now();
      final Set<String> paidThisMonth = {};

      for (var p in payments) {
        final dateStr = p['date'] as String?;
        if (dateStr == null) continue;
        final date = DateTime.tryParse(dateStr);
        
        // Match current month/year
        if (date != null && date.year == now.year && date.month == now.month) {
          // 1. Check for detailed category string (preferred)
          final categoryStr = p['category'] as String? ?? '';
          if (categoryStr.isNotEmpty) {
            final categories = categoryStr.split(',').map((e) => e.trim());
            for (var cat in categories) {
              if (cat.isNotEmpty) paidThisMonth.add(cat);
            }
          } 
          
          // 2. Fallback/Sync with 'type' field (legacy/fallback)
          final type = p['type'] as String? ?? '';
          if (type.isNotEmpty) {
            if (type == 'rent') paidThisMonth.add('Room Rent');
            if (type == 'mess') paidThisMonth.add('Food Fee');
            if (type == 'electricity') paidThisMonth.add('Electricity Fee');
            if (type == 'maintenance') paidThisMonth.add('Maintenance Fee');
          }
        }
      }

      if (mounted) {
        setState(() {
          _paidCategories = paidThisMonth;
          // Uncheck already paid categories
          for (var cat in _paidCategories) {
            _selectedCategories[cat] = false;
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error loading payment history: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _accountHolderController.dispose();
    _accountNumberController.dispose();
    _confirmAccountController.dispose();
    _ifscController.dispose();
    _bankNameController.dispose();
    super.dispose();
  }

  double get _effectiveAmount {
    double total = 0;
    if ((_selectedCategories['Room Rent'] ?? false) && !_paidCategories.contains('Room Rent')) total += widget.room.baseRent;
    if ((_selectedCategories['Maintenance Fee'] ?? false) && !_paidCategories.contains('Maintenance Fee')) total += widget.room.maintenanceFee;
    if ((_selectedCategories['Electricity Fee'] ?? false) && !_paidCategories.contains('Electricity Fee')) total += widget.room.electricityFee;
    if ((_selectedCategories['Food Fee'] ?? false) && !_paidCategories.contains('Food Fee')) total += widget.room.foodFee;
    return total;
  }

  String get _selectedCategoriesString {
    return _selectedCategories.entries
        .where((e) => e.value)
        .map((e) => e.key)
        .join(', ');
  }

  Future<void> _recordPayment(String method, {String? bankDetails}) async {
    setState(() => _isLoading = true);

    final user = _authService.currentUser;
    if (user != null) {
      // Map categories to a primary backend type for backward compatibility
      String primaryType = 'other';
      if (_selectedCategoriesString.contains('Room Rent')) primaryType = 'rent';
      else if (_selectedCategoriesString.contains('Food Fee')) primaryType = 'mess';
      else if (_selectedCategoriesString.contains('Electricity')) primaryType = 'electricity';

      final payment = {
        'id': const Uuid().v4(),
        'studentId': user.uid,
        'amount': _effectiveAmount,
        'status': 'completed',
        'date': DateTime.now().toIso8601String(),
        'method': method,
        'transactionId': bankDetails ?? 'N/A',
        'category': _selectedCategoriesString,
        'type': primaryType, // Explicitly set type for backend schema
      };

      await _dbHelper.insertPayment(PaymentModel.fromMap(payment, payment['id'] as String?));

      if (widget.isRoomChange && widget.currentRoomId != null) {
        final request = RoomRequestModel(
          id: const Uuid().v4(),
          studentId: user.uid,
          currentRoomId: widget.currentRoomId!,
          requestedRoomId: widget.room.id,
          status: 'pending',
          timestamp: DateTime.now(),
        );
        await _dbHelper.submitRoomRequest(request);
      }

      if (mounted) {
        setState(() => _isLoading = false);
        _showSuccessDialog(method, bankDetails);
      }
    } else {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User not logged in!')),
        );
      }
    }
  }

  void _showSuccessDialog(String method, String? transactionId) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2233),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.greenAccent.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle,
                  color: Colors.greenAccent, size: 64),
            ),
            const SizedBox(height: 20),
            Text(
              widget.isRoomChange ? 'Room Switch Requested!' : 'Payment Recorded!',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Amount: ₹${_effectiveAmount.toStringAsFixed(0)}',
              style: const TextStyle(
                fontSize: 18,
                color: Colors.greenAccent,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (_selectedCategoriesString.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Categories: $_selectedCategoriesString',
                style: const TextStyle(fontSize: 12, color: Colors.white70),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'Method: $method',
              style: const TextStyle(fontSize: 14, color: Colors.white54),
            ),
            if (transactionId != null && transactionId.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Txn ID: $transactionId',
                style: const TextStyle(fontSize: 12, color: Colors.white38),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.greenAccent.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.greenAccent.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Colors.greenAccent, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.isRoomChange 
                        ? 'Your room change request has been submitted. Admin will review and approve it shortly.'
                        : 'Your fees due has been reduced by ₹${_effectiveAmount.toStringAsFixed(0)}. Payment is pending verification.',
                      style: const TextStyle(fontSize: 12, color: Colors.white54),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context); // Close dialog
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const PaymentHistoryScreen()),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.greenAccent,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Done',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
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
        title: const Text('Make Payment',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        backgroundColor: const Color(0xFF1A1D2E),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.blueAccent,
          tabs: const [
            Tab(icon: Icon(Icons.qr_code), text: 'UPI / QR'),
            Tab(icon: Icon(Icons.account_balance), text: 'Account Transfer'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildUpiTab(),
                _buildAccountTransferTab(),
              ],
            ),
    );
  }

  // ─── UPI TAB WITH QR CODE ───────────────────────────────────
  Widget _buildUpiTab() {
    final upiUrl =
        'upi://pay?pa=hosteladmin@bank&pn=HostelManagement&am=$_effectiveAmount&cu=INR';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          // Amount card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6C63FF), Color(0xFF3F3D9E)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6C63FF).withOpacity(0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                const Text('Total Amount',
                    style: TextStyle(fontSize: 14, color: Colors.white70)),
                const SizedBox(height: 4),
                Text(
                  '₹${_effectiveAmount.toStringAsFixed(0)}',
                  style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _buildCategorySelection(),
          const SizedBox(height: 16),
          _buildFeeBreakdown(),
          const SizedBox(height: 28),

          // QR Code Section
          const Text(
            'Scan QR Code to Pay',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white70),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Center(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6C63FF).withOpacity(0.2),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: QrImageView(
                data: upiUrl,
                version: QrVersions.auto,
                size: 200.0,
                backgroundColor: Colors.white,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: Color(0xFF1A1D2E),
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: Color(0xFF1A1D2E),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Scan with any UPI app (GPay, PhonePe, Paytm, etc.)',
            style: TextStyle(fontSize: 12, color: Colors.white38),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 28),
          const Divider(color: Colors.white12),
          const SizedBox(height: 16),
          const Text(
            'Or Choose UPI App',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white70),
          ),
          const SizedBox(height: 16),
          // UPI App Options
          _buildUpiOption(
            icon: Icons.account_balance_wallet,
            title: 'Google Pay',
            color: const Color(0xFF4285F4),
            onTap: () => _launchUPIApp('gpay'),
          ),
          const SizedBox(height: 12),
          _buildUpiOption(
            icon: Icons.phone_android,
            title: 'PhonePe',
            color: const Color(0xFF5F259F),
            onTap: () => _launchUPIApp('phonepe'),
          ),
          const SizedBox(height: 12),
          _buildUpiOption(
            icon: Icons.payment,
            title: 'Paytm',
            color: const Color(0xFF00BAF2),
            onTap: () => _launchUPIApp('paytm'),
          ),
          const SizedBox(height: 12),
          _buildUpiOption(
            icon: Icons.apps,
            title: 'Other UPI App',
            color: Colors.deepOrangeAccent,
            onTap: () => _launchUPIApp('other'),
          ),
          const SizedBox(height: 20),

          // Direct Transaction ID Entry
          const Divider(color: Colors.white12),
          const SizedBox(height: 16),
          const Text(
            'Already Paid? Enter Transaction ID',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white70),
          ),
          const SizedBox(height: 12),
          _buildDirectTransactionIdEntry(),
        ],
      ),
    );
  }

  Widget _buildDirectTransactionIdEntry() {
    final txnController = TextEditingController();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2233),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          TextField(
            controller: txnController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Transaction ID / UTR Number',
              labelStyle: const TextStyle(color: Colors.white54),
              prefixIcon: const Icon(Icons.receipt_long, color: Colors.white54),
              enabledBorder: OutlineInputBorder(
                  borderSide: const BorderSide(color: Colors.white24),
                  borderRadius: BorderRadius.circular(10)),
              focusedBorder: OutlineInputBorder(
                  borderSide: const BorderSide(color: Colors.blueAccent),
                  borderRadius: BorderRadius.circular(10)),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                if (txnController.text.trim().isNotEmpty) {
                  _recordPayment('UPI',
                      bankDetails: 'UTR: ${txnController.text.trim()}');
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Please enter Transaction ID')));
                }
              },
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Confirm Payment',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpiOption({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      color: const Color(0xFF1E2233),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 26),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: Colors.white)),
              ),
              const Icon(Icons.arrow_forward_ios,
                  size: 16, color: Colors.white38),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _launchUPIApp(String app) async {
    final upiUrl =
        'upi://pay?pa=hosteladmin@bank&pn=HostelManagement&am=$_effectiveAmount&cu=INR';
    final uri = Uri.parse(upiUrl);

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    } catch (_) {}

    // After returning from UPI app, prompt for transaction confirmation
    if (mounted) {
      _promptUpiTransactionId();
    }
  }

  void _promptUpiTransactionId() {
    final txnController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E2233),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Confirm UPI Payment',
              style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter the UPI Transaction ID / UTR number to verify your payment.',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: txnController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Transaction ID / UTR',
                  labelStyle: const TextStyle(color: Colors.white54),
                  prefixIcon:
                      const Icon(Icons.receipt_long, color: Colors.white54),
                  enabledBorder: OutlineInputBorder(
                      borderSide: const BorderSide(color: Colors.white24),
                      borderRadius: BorderRadius.circular(10)),
                  focusedBorder: OutlineInputBorder(
                      borderSide: const BorderSide(color: Colors.blueAccent),
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child:
                  const Text('Cancel', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              onPressed: () {
                if (txnController.text.trim().isNotEmpty) {
                  Navigator.pop(context);
                  _recordPayment('UPI',
                      bankDetails: 'UTR: ${txnController.text.trim()}');
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Transaction ID is required')));
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Submit'),
            ),
          ],
        );
      },
    );
  }

  // ─── ACCOUNT TRANSFER TAB ──────────────────────────────────
  Widget _buildAccountTransferTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Amount card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF00C9A7), Color(0xFF0E7C61)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF00C9A7).withOpacity(0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                const Text('Amount to Transfer',
                    style: TextStyle(fontSize: 14, color: Colors.white70)),
                const SizedBox(height: 4),
                Text(
                  '₹${_effectiveAmount.toStringAsFixed(0)}',
                  style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildCategorySelection(),
          const SizedBox(height: 16),
          _buildFeeBreakdown(),
          const SizedBox(height: 28),
          const Text(
            'Enter Your Bank Details',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white),
          ),
          const SizedBox(height: 6),
          const Text(
            'Fill in your bank account details to initiate the transfer.',
            style: TextStyle(fontSize: 13, color: Colors.white38),
          ),
          const SizedBox(height: 20),
          Form(
            key: _bankFormKey,
            child: Column(
              children: [
                _buildTextField(
                  controller: _accountHolderController,
                  label: 'Account Holder Name',
                  icon: Icons.person_outline,
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: _bankNameController,
                  label: 'Bank Name',
                  icon: Icons.account_balance_outlined,
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: _accountNumberController,
                  label: 'Account Number',
                  icon: Icons.credit_card,
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Required';
                    if (v.trim().length < 8) return 'Invalid account number';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: _confirmAccountController,
                  label: 'Confirm Account Number',
                  icon: Icons.credit_card,
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Required';
                    if (v.trim() != _accountNumberController.text.trim()) {
                      return 'Account numbers do not match';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: _ifscController,
                  label: 'IFSC Code',
                  icon: Icons.code,
                  textCapitalization: TextCapitalization.characters,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Required';
                    if (v.trim().length != 11) return 'IFSC must be 11 characters';
                    return null;
                  },
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _submitBankTransfer,
                    icon: const Icon(Icons.send),
                    label: const Text('Pay Now',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00C9A7),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      elevation: 4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization textCapitalization = TextCapitalization.none,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      style: const TextStyle(color: Colors.white),
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white54),
        prefixIcon: Icon(icon, color: Colors.white54),
        filled: true,
        fillColor: const Color(0xFF1E2233),
        enabledBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Colors.white12),
          borderRadius: BorderRadius.circular(12),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xFF00C9A7), width: 1.5),
          borderRadius: BorderRadius.circular(12),
        ),
        errorBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Colors.redAccent),
          borderRadius: BorderRadius.circular(12),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  void _submitBankTransfer() {
    if (_bankFormKey.currentState!.validate()) {
      // Collect bank details as a string for the record
      final bankDetails =
          'Account Holder: ${_accountHolderController.text.trim()}, '
          'Bank: ${_bankNameController.text.trim()}, '
          'A/C: ${_accountNumberController.text.trim()}, '
          'IFSC: ${_ifscController.text.trim().toUpperCase()}';

      _recordPayment('Account Transfer', bankDetails: bankDetails);
    }
  }

  // ─── CATEGORY SELECTION WIDGET ──────────────────────────
  Widget _buildCategorySelection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2233),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Select Fees to Pay",
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14)),
              if (widget.isRoomChange)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.blueAccent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.blueAccent.withOpacity(0.3)),
                  ),
                  child: const Text("Room Change Mode",
                      style: TextStyle(color: Colors.blueAccent, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          _buildCategoryCheckbox('Room Rent', '₹${widget.room.baseRent.toStringAsFixed(0)}'),
          _buildCategoryCheckbox('Maintenance Fee', '₹${widget.room.maintenanceFee.toStringAsFixed(0)}'),
          _buildCategoryCheckbox('Electricity Fee', '₹${widget.room.electricityFee.toStringAsFixed(0)}'),
          _buildCategoryCheckbox('Food Fee', '₹${widget.room.foodFee.toStringAsFixed(0)}'),
          if (widget.isRoomChange)
            const Padding(
              padding: EdgeInsets.only(top: 8.0),
              child: Text(
                "* For room change, only room rent is mandatory. Food fees is common across rooms.",
                style: TextStyle(color: Colors.white38, fontSize: 10, fontStyle: FontStyle.italic),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCategoryCheckbox(String category, String amount) {
    bool isPaid = _paidCategories.contains(category);
    bool isLocked = (widget.isRoomChange && category == 'Room Rent') || isPaid;
    
    return InkWell(
      onTap: isLocked ? null : () {
        setState(() {
          _selectedCategories[category] = !(_selectedCategories[category] ?? false);
        });
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            SizedBox(
              height: 24,
              width: 24,
              child: Checkbox(
                value: isPaid ? true : (_selectedCategories[category] ?? false),
                onChanged: isLocked ? null : (val) {
                  setState(() {
                    _selectedCategories[category] = val ?? false;
                  });
                },
                activeColor: isPaid ? Colors.greenAccent : Colors.blueAccent,
                checkColor: Colors.white,
                side: const BorderSide(color: Colors.white24),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(category,
                  style: TextStyle(
                      color: isLocked ? Colors.white54 : Colors.white70,
                      fontSize: 13,
                      fontWeight: isLocked ? FontWeight.bold : FontWeight.normal)),
            ),
            if (isPaid)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.greenAccent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text("Paid", style: TextStyle(color: Colors.greenAccent, fontSize: 10, fontWeight: FontWeight.bold)),
              )
            else
              Text(amount,
                  style: const TextStyle(color: Colors.white38, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  // ─── FEE BREAKDOWN WIDGET ──────────────────────────────
  Widget _buildFeeBreakdown() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2233),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Transaction Summary",
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14)),
          const SizedBox(height: 12),
          if (_selectedCategories['Room Rent'] ?? false)
            _buildFeeRow("Base Rent", widget.room.baseRent),
          if (_selectedCategories['Maintenance Fee'] ?? false)
            _buildFeeRow("Maintenance", widget.room.maintenanceFee),
          if (_selectedCategories['Electricity Fee'] ?? false)
            _buildFeeRow("Electricity", widget.room.electricityFee),
          if (_selectedCategories['Food Fee'] ?? false)
            _buildFeeRow("Food Fee", widget.room.foodFee),
          if (_effectiveAmount == 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text("No items selected", style: TextStyle(color: Colors.redAccent, fontSize: 12)),
            ),
          const Divider(color: Colors.white12, height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Total Payable",
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14)),
              Text("₹${_effectiveAmount.toStringAsFixed(0)}",
                  style: const TextStyle(
                      color: Colors.greenAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 14)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFeeRow(String label, double amount) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: Colors.white54, fontSize: 13)),
          Text("₹${amount.toStringAsFixed(0)}",
              style: const TextStyle(color: Colors.white, fontSize: 13)),
        ],
      ),
    );
  }
}
