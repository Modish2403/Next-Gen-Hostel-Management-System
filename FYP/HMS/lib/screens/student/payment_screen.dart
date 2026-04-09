import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/payment_model.dart';

import '../../services/auth_service.dart';
import '../../services/database_helper.dart';

import '../../models/room_model.dart';

class PaymentScreen extends StatefulWidget {
  final RoomModel room;

  const PaymentScreen({super.key, required this.room});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _qrTransactionController = TextEditingController();
  final _bankTransactionController = TextEditingController();
  final _authService = AuthService();
  final _dbHelper = DatabaseHelper();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _qrTransactionController.dispose();
    _bankTransactionController.dispose();
    super.dispose();
  }

  Future<void> _submitPayment(String method, String transactionId) async {
    if (transactionId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter Transaction ID')),
      );
      return;
    }

    setState(() => _isLoading = true);

    final user = _authService.currentUser;
    if (user != null) {
      final payment = PaymentModel(
        id: const Uuid().v4(),
        studentId: user.uid,
        amount: widget.room.rent,
        status: 'pending',
        date: DateTime.now(),
        method: method,
        transactionId: transactionId,
      );

      await _dbHelper.insertPayment(payment);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payment submitted for verification!')),
        );
        Navigator.pop(context);
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User not logged in!')),
        );
      }
    }
    if (mounted) setState(() => _isLoading = false);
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
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.touch_app), text: 'Digital Pay'),
            Tab(icon: Icon(Icons.qr_code), text: 'Scan QR'),
            Tab(icon: Icon(Icons.account_balance), text: 'Bank Transfer'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildDigitalPaymentTab(),
                _buildQrTab(),
                _buildBankTab(),
              ],
            ),
    );
  }

  Widget _buildDigitalPaymentTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            "Pay Instantly",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            "Amount: ₹${widget.room.rent}",
            style: const TextStyle(fontSize: 18, color: Colors.greenAccent),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          _buildFeeBreakdown(),
          const SizedBox(height: 32),
          _buildPaymentOption(
            icon: Icons.account_balance_wallet,
            title: 'Pay via UPI',
            subtitle: 'GPay, PhonePe, Paytm, etc.',
            color: Colors.deepPurpleAccent,
            onTap: () => _launchUPIApp(),
          ),
          const SizedBox(height: 16),
          _buildPaymentOption(
            icon: Icons.credit_card,
            title: 'Credit / Debit Card',
            subtitle: 'Visa, MasterCard, RuPay',
            color: Colors.blueAccent,
            onTap: () => _simulateGatewayPayment('Credit/Debit Card'),
          ),
          const SizedBox(height: 16),
          _buildPaymentOption(
            icon: Icons.language,
            title: 'Net Banking',
            subtitle: 'All major banks supported',
            color: Colors.orangeAccent,
            onTap: () => _simulateGatewayPayment('Net Banking'),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentOption({
    required IconData icon,
    required String title,
    required String subtitle,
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
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                    Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.white54)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.white38),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _launchUPIApp() async {
    final upiUrl = 'upi://pay?pa=hosteladmin@bank&pn=HostelManagement&am=${widget.room.rent}&cu=INR';
    final uri = Uri.parse(upiUrl);
    
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
        // Prompt for transaction ID after they return
        _promptForTransactionId('UPI');
      } else {
        // Fallback if no UPI app
        _simulateGatewayPayment('UPI');
      }
    } catch (e) {
      _simulateGatewayPayment('UPI');
    }
  }

  void _simulateGatewayPayment(String method) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E2233),
          title: Text('Processing $method', style: const TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              const Text("Redirecting to secure gateway...", style: TextStyle(color: Colors.white70)),
            ],
          ),
        );
      },
    );

    Future.delayed(const Duration(seconds: 2), () {
      Navigator.pop(context); // Close loading dialog
      _promptForTransactionId(method);
    });
  }

  void _promptForTransactionId(String method) {
    final tc = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E2233),
          title: const Text('Confirm Payment', style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Please enter the Transaction Match ID given by the $method gateway to verify your payment.', style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 16),
              TextField(
                controller: tc,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Transaction ID',
                  labelStyle: const TextStyle(color: Colors.white54),
                  enabledBorder: OutlineInputBorder(borderSide: const BorderSide(color: Colors.white24), borderRadius: BorderRadius.circular(8)),
                  focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: Colors.blueAccent), borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              onPressed: () {
                if (tc.text.isNotEmpty) {
                  Navigator.pop(context);
                  _submitPayment(method, tc.text);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Transaction ID is required')));
                }
              },
              child: const Text('Submit'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildQrTab() {
    // Generate a dummy UPI string or similar for the specific amount
    final upiData =
        "upi://pay?pa=hosteladmin@bank&pn=HostelManagement&am=${widget.room.rent}&cu=INR";

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Text(
            "Scan to Pay",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            "Amount: \u20B9${widget.room.rent}",
            style: const TextStyle(fontSize: 18, color: Colors.greenAccent),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(color: Colors.black12, blurRadius: 10)
              ],
            ),
            child: QrImageView(
              data: upiData,
              version: QrVersions.auto,
              size: 200.0,
            ),
          ),
          const SizedBox(height: 32),
          TextField(
            controller: _qrTransactionController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Transaction ID / UTR',
              labelStyle: const TextStyle(color: Colors.white54),
              enabledBorder: OutlineInputBorder(borderSide: const BorderSide(color: Colors.white24), borderRadius: BorderRadius.circular(8)),
              focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: Colors.blueAccent), borderRadius: BorderRadius.circular(8)),
              prefixIcon: const Icon(Icons.receipt_long, color: Colors.white54),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () =>
                  _submitPayment('QR Code', _qrTransactionController.text),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('Submit Payment'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBankTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Bank Details",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 16),
          _buildBankDetailRow("Bank Name", "National Hostel Bank"),
          _buildBankDetailRow("Account Name", "Hostel Admin"),
          _buildBankDetailRow("Account Number", "123456789012"),
          _buildBankDetailRow("IFSC Code", "NHB0001234"),
          const SizedBox(height: 16),
          _buildFeeBreakdown(),
          const SizedBox(height: 16),
          Text(
            "Amount to Pay: ₹${widget.room.rent}",
            style: const TextStyle(
                fontSize: 18, color: Colors.greenAccent, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 32),
          TextField(
            controller: _bankTransactionController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Transaction ID / Reference No.',
              labelStyle: const TextStyle(color: Colors.white54),
              enabledBorder: OutlineInputBorder(borderSide: const BorderSide(color: Colors.white24), borderRadius: BorderRadius.circular(8)),
              focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: Colors.blueAccent), borderRadius: BorderRadius.circular(8)),
              prefixIcon: const Icon(Icons.receipt_long, color: Colors.white54),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => _submitPayment(
                  'Bank Transfer', _bankTransactionController.text),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('Submit Payment'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBankDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(color: Colors.white54),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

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
          const Text("Fee Breakdown",
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14)),
          const SizedBox(height: 12),
          _buildFeeRow("Base Rent", widget.room.baseRent),
          _buildFeeRow("Maintenance", widget.room.maintenanceFee),
          _buildFeeRow("Electricity", widget.room.electricityFee),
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
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 13)),
          Text("₹${amount.toStringAsFixed(0)}",
              style: const TextStyle(color: Colors.white, fontSize: 13)),
        ],
      ),
    );
  }
}
