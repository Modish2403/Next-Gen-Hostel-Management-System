import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/menu_model.dart';
import '../../models/suggestion_model.dart';
import '../../services/auth_service.dart';
import '../../services/database_helper.dart';

class MealMenuScreen extends StatefulWidget {
  const MealMenuScreen({super.key});

  @override
  State<MealMenuScreen> createState() => _MealMenuScreenState();
}

class _MealMenuScreenState extends State<MealMenuScreen> {
  final _dbHelper = DatabaseHelper();
  final _authService = AuthService();
  bool _isLoading = true;
  List<MenuModel> _weeklyMenu = [];
  List<SuggestionModel> _mySuggestions = [];
  final _suggestionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadMenu();
    _loadMySuggestions();
  }

  Future<void> _loadMenu() async {
    setState(() => _isLoading = true);
    try {
      final menu = await _dbHelper.getWeeklyMenu();
      setState(() {
        _weeklyMenu = menu;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading menu: $e')),
        );
      }
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMySuggestions() async {
    final user = _authService.currentUser;
    if (user == null) return;
    try {
      final allSuggestions = await _dbHelper.getAllSuggestions();
      final mine = allSuggestions
          .where((s) => s.studentId == user.uid)
          .toList();
      if (mounted) {
        setState(() => _mySuggestions = mine);
      }
    } catch (e) {
      debugPrint('Error loading suggestions: $e');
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
        title: const Text('Weekly Meal Menu',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        backgroundColor: const Color(0xFF1A1D2E),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildMenuTable(),
                  const SizedBox(height: 32),
                  _buildSuggestionSection(),
                  const SizedBox(height: 24),
                  _buildMySuggestionsList(),
                ],
              ),
            ),
    );
  }

  Widget _buildMenuTable() {
    if (_weeklyMenu.isEmpty) {
      return const Center(child: Text('Menu not available.'));
    }

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(Colors.indigo.withValues(alpha: 0.1)),
          columns: const [
            DataColumn(label: Text('Day', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Breakfast', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Lunch', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Snacks', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Dinner', style: TextStyle(fontWeight: FontWeight.bold))),
          ],
          rows: _weeklyMenu.map((menu) {
            return DataRow(cells: [
              DataCell(Text(menu.day, style: const TextStyle(fontWeight: FontWeight.w600))),
              DataCell(Text(menu.breakfast.isEmpty ? '-' : menu.breakfast)),
              DataCell(Text(menu.lunch.isEmpty ? '-' : menu.lunch)),
              DataCell(Text(menu.snacks.isEmpty ? '-' : menu.snacks)),
              DataCell(Text(menu.dinner.isEmpty ? '-' : menu.dinner)),
            ]);
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildSuggestionSection() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Have a Suggestion?',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.indigo),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your feedback helps us improve the quality of meals.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _suggestionController,
              decoration: const InputDecoration(
                hintText: 'Enter your suggestion here...',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submitSuggestion,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text('Submit Suggestion'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMySuggestionsList() {
    if (_mySuggestions.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.lightbulb_outline, size: 18, color: Colors.amber),
            ),
            const SizedBox(width: 10),
            const Text('My Suggestions',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                )),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('${_mySuggestions.length}',
                  style: const TextStyle(
                      color: Colors.amber,
                      fontSize: 12,
                      fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _mySuggestions.length,
          itemBuilder: (context, index) {
            final suggestion = _mySuggestions[index];
            final dateStr = suggestion.date != null
                ? DateFormat.yMMMd().add_jm().format(suggestion.date!)
                : 'Unknown date';
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.amber.withOpacity(0.2)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.chat_bubble_outline,
                            size: 16, color: Colors.amber),
                        const SizedBox(width: 8),
                        Text('Suggestion',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.amber.shade200,
                                fontSize: 13)),
                        const Spacer(),
                        Text(dateStr,
                            style: const TextStyle(
                                color: Colors.white38, fontSize: 11)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF121420),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: Text(
                        suggestion.suggestion,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 14, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Future<void> _submitSuggestion() async {
    final text = _suggestionController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a suggestion')),
      );
      return;
    }

    final user = _authService.currentUser;
    if (user == null) return;

    try {
      final suggestion = SuggestionModel(
        studentId: user.uid,
        studentName: user.name ?? 'Student',
        suggestion: text,
      );
      await _dbHelper.submitSuggestion(suggestion);
      _suggestionController.clear();
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Success'),
            content: Text('Your suggestion has been submitted:\n\n"$text"'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
            ],
          ),
        );
        _loadMySuggestions(); // Refresh the suggestions list
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error submitting suggestion: $e')),
      );
    }
  }

  @override
  void dispose() {
    _suggestionController.dispose();
    super.dispose();
  }
}
