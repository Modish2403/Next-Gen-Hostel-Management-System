import 'package:flutter/material.dart';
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
  final _suggestionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadMenu();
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
            content: const Text('Thank you for your suggestion!'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
            ],
          ),
        );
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
