import 'package:flutter/material.dart';
import '../../models/menu_model.dart';
import '../../models/suggestion_model.dart';
import '../../services/database_helper.dart';

class MenuManagement extends StatefulWidget {
  const MenuManagement({super.key});

  @override
  State<MenuManagement> createState() => _MenuManagementState();
}

class _MenuManagementState extends State<MenuManagement> with SingleTickerProviderStateMixin {
  final _dbHelper = DatabaseHelper();
  late TabController _tabController;
  bool _isLoading = true;
  List<MenuModel> _weeklyMenu = [];
  List<SuggestionModel> _suggestions = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final menu = await _dbHelper.getWeeklyMenu();
      final suggestions = await _dbHelper.getAllSuggestions();
      setState(() {
        _weeklyMenu = menu;
        _suggestions = suggestions;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading data: $e')),
        );
      }
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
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
        title: const Text('Menu Management',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        backgroundColor: const Color(0xFF1A1D2E),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.blueAccent,
          tabs: const [
            Tab(text: 'Weekly Menu', icon: Icon(Icons.restaurant_menu)),
            Tab(text: 'Suggestions', icon: Icon(Icons.comment)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reset to South Indian Defaults',
            onPressed: _resetMenu,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildMenuTab(),
                _buildSuggestionsTab(),
              ],
            ),
    );
  }

  Widget _buildMenuTab() {
    if (_weeklyMenu.isEmpty) {
      return const Center(child: Text('No menu data available.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _weeklyMenu.length,
      itemBuilder: (context, index) {
        final menu = _weeklyMenu[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: ExpansionTile(
            title: Text(menu.day, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            subtitle: Text('Last updated: ${menu.updatedAt?.toString().split('.')[0] ?? 'Never'}'),
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    _buildMenuInputField('Breakfast', menu.breakfast, (val) {
                      _updateMenuField(index, 'breakfast', val);
                    }),
                    _buildMenuInputField('Lunch', menu.lunch, (val) {
                      _updateMenuField(index, 'lunch', val);
                    }),
                    _buildMenuInputField('Snacks (Tea/Coffee)', menu.snacks, (val) {
                      _updateMenuField(index, 'snacks', val);
                    }),
                    _buildMenuInputField('Dinner', menu.dinner, (val) {
                      _updateMenuField(index, 'dinner', val);
                    }),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => _saveMenu(index),
                      child: const Text('Save Day Menu'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMenuInputField(String label, String value, Function(String) onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: TextFormField(
        initialValue: value,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        onChanged: onChanged,
        maxLines: null,
      ),
    );
  }

  void _updateMenuField(int index, String field, String value) {
    final oldMenu = _weeklyMenu[index];
    _weeklyMenu[index] = MenuModel(
      day: oldMenu.day,
      breakfast: field == 'breakfast' ? value : oldMenu.breakfast,
      lunch: field == 'lunch' ? value : oldMenu.lunch,
      snacks: field == 'snacks' ? value : oldMenu.snacks,
      dinner: field == 'dinner' ? value : oldMenu.dinner,
      updatedAt: oldMenu.updatedAt,
    );
  }

  Future<void> _saveMenu(int index) async {
    try {
      await _dbHelper.updateMenuDay(_weeklyMenu[index]);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Updated ${ _weeklyMenu[index].day} menu')),
      );
      _loadData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving menu: $e')),
      );
    }
  }

  Widget _buildSuggestionsTab() {
    if (_suggestions.isEmpty) {
      return const Center(child: Text('No suggestions yet.'));
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _suggestions.length,
        itemBuilder: (context, index) {
          final suggestion = _suggestions[index];
          return Card(
            child: ListTile(
              title: Text(suggestion.suggestion),
              subtitle: Text('By ${suggestion.studentName} on ${suggestion.date?.toString().split('.')[0] ?? ''}'),
              trailing: IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () => _deleteSuggestion(suggestion.id!),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _deleteSuggestion(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Suggestion?'),
        content: const Text('Are you sure you want to remove this suggestion?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _dbHelper.deleteSuggestion(id);
        _loadData();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error deleting: $e')));
      }
    }
  }

  Future<void> _resetMenu() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Menu?'),
        content: const Text('This will replace the current menu with South Indian food defaults. Are you sure?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Reset', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isLoading = true);
      try {
        await _dbHelper.resetWeeklyMenu();
        _loadData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Menu reset to South Indian defaults')));
        }
      } catch (e) {
        setState(() => _isLoading = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error resetting menu: $e')));
        }
      }
    }
  }
}
