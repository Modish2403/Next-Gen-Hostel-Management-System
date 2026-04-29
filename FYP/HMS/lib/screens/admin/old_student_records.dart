import 'package:flutter/material.dart';
import '../../services/database_helper.dart';
import 'package:intl/intl.dart';

class OldStudentRecords extends StatefulWidget {
  const OldStudentRecords({super.key});

  @override
  State<OldStudentRecords> createState() => _OldStudentRecordsState();
}

class _OldStudentRecordsState extends State<OldStudentRecords> {
  final _dbHelper = DatabaseHelper();
  List<Map<String, dynamic>> _allRecords = [];
  List<Map<String, dynamic>> _filteredRecords = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadRecords();
  }

  void _loadRecords() async {
    setState(() => _isLoading = true);
    try {
      final records = await _dbHelper.getOldStudentRecords();
      
      // Process records for display
      final processed = records.map((record) {
        final data = Map<String, dynamic>.from(record);
        
        // Format Deletion Date
        String deletedDate = 'N/A';
        if (data['deletedAt'] != null) {
          try {
            final date = DateTime.parse(data['deletedAt']);
            deletedDate = DateFormat('yyyy-MM-dd HH:mm').format(date);
          } catch (_) {}
        }
        data['deletedAtDisplay'] = deletedDate;

        return data;
      }).toList();

      if (mounted) {
        setState(() {
          _allRecords = processed;
          _filteredRecords = processed;
          _isLoading = false;
        });
        _filterRecords(_searchController.text);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading records: $e')),
        );
      }
    }
  }

  void _filterRecords(String query) {
    if (query.isEmpty) {
      setState(() => _filteredRecords = _allRecords);
    } else {
      setState(() {
        _filteredRecords = _allRecords.where((record) {
          final name = (record['name'] ?? '').toLowerCase();
          final email = (record['email'] ?? '').toLowerCase();
          final id = (record['uid'] ?? '').toLowerCase();
          final q = query.toLowerCase();
          return name.contains(q) || email.contains(q) || id.contains(q);
        }).toList();
      });
    }
  }

  void _showDetails(Map<String, dynamic> record) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1D2E),
        title: Text(record['name'] ?? 'Student Details', style: const TextStyle(color: Colors.white)),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _detailRow('UID', record['uid']),
              _detailRow('Email', record['email']),
              _detailRow('Father\'s Name', record['fatherName']),
              _detailRow('Mother\'s Name', record['motherName']),
              _detailRow('Parent Contact', record['parentContact']),
              _detailRow('Aadhar Number', record['aadharNumber']),
              _detailRow('Blood Group', record['bloodGroup']),
              _detailRow('Stay Duration', '${record['stayDurationDays'] ?? 0} days'),
              _detailRow('Last Room', record['lastRoom']),
              _detailRow('Total Fees Paid', '₹${record['totalPaid'] ?? 0}'),
              const SizedBox(height: 12),
              const Text('Payment History:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigoAccent)),
              const SizedBox(height: 4),
              if (record['paymentHistory'] != null && (record['paymentHistory'] as List).isNotEmpty)
                ...(record['paymentHistory'] as List).map((p) => Padding(
                  padding: const EdgeInsets.only(left: 8.0, bottom: 4.0),
                  child: Text(
                    '• ₹${p['amount']} (${p['type']}) - ${p['status']} on ${DateFormat('yyyy-MM-dd').format(DateTime.parse(p['date']))}',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ))
              else
                const Text('No payment history found', style: TextStyle(color: Colors.white38, fontSize: 12)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.indigoAccent),
            ),
            TextSpan(
              text: '${value ?? 'N/A'}',
              style: const TextStyle(color: Colors.white70),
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
        title: const Text('Old Student Records',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        backgroundColor: const Color(0xFF1A1D2E),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadRecords,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFF1A1D2E),
                labelText: 'Search by Name, Email, or ID',
                labelStyle: const TextStyle(color: Colors.white70),
                prefixIcon: const Icon(Icons.search, color: Colors.white70),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear, color: Colors.white70),
                  onPressed: () {
                    _searchController.clear();
                    _filterRecords('');
                  },
                ),
              ),
              onChanged: _filterRecords,
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredRecords.isEmpty
                    ? const Center(child: Text('No records found.', style: TextStyle(color: Colors.white70)))
                    : ListView.builder(
                        itemCount: _filteredRecords.length,
                        itemBuilder: (context, index) {
                          final record = _filteredRecords[index];
                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            color: const Color(0xFF1A1D2E),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            child: ListTile(
                              onTap: () => _showDetails(record),
                              leading: CircleAvatar(
                                backgroundColor: Colors.indigo,
                                child: Text(
                                  (record['name'] ?? 'S')[0].toUpperCase(),
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                              title: Text(
                                record['name'] ?? 'Unknown Student',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Deleted on: ${record['deletedAtDisplay']}',
                                    style: const TextStyle(color: Colors.white60, fontSize: 11),
                                  ),
                                  Text(
                                    'Stay: ${record['stayDurationDays'] ?? 0} days | Paid: ₹${record['totalPaid'] ?? 0}',
                                    style: const TextStyle(color: Colors.indigoAccent, fontSize: 11, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                              trailing: const Icon(Icons.chevron_right, color: Colors.white70),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
