import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/auth/login_screen.dart';
import 'screens/student/student_dashboard.dart';
import 'screens/student/room_selection.dart';
import 'screens/admin/student_management.dart';
import 'screens/student/complaint_screen.dart';
import 'screens/admin/admin_dashboard.dart';
import 'screens/admin/manage_rooms.dart';
import 'screens/admin/view_complaints.dart';
import 'screens/admin/payment_management.dart';
import 'screens/admin/attendance_management.dart';
import 'screens/admin/reports.dart';
import 'screens/admin/dashboard_overview.dart';
import 'screens/student/student_profile_screen.dart';
import 'screens/admin/menu_management.dart';
import 'screens/student/meal_menu_screen.dart';

import 'screens/admin/room_requests_screen.dart';
import 'screens/admin/old_student_records.dart';

class MyApp extends StatelessWidget {
  final String initialRoute;
  const MyApp({super.key, required this.initialRoute});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hostel Management System',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        primaryColor: const Color(0xFF6C63FF),
        scaffoldBackgroundColor: const Color(0xFF121420),
        textTheme: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6C63FF),
          brightness: Brightness.dark,
          primary: const Color(0xFF6C63FF),
          secondary: const Color(0xFF2A2D3E),
          surface: const Color(0xFF1E2233),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1A1D2E),
          foregroundColor: Colors.white,
          elevation: 0,
          titleTextStyle: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
            letterSpacing: 0.5,
            color: Colors.white,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF1E2233),
          labelStyle: const TextStyle(color: Colors.white54),
          hintStyle: const TextStyle(color: Colors.white38),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.white24),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.white24),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF6C63FF), width: 2),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF6C63FF),
            foregroundColor: Colors.white,
            elevation: 0,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(vertical: 16),
            textStyle: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: 0.5),
          ),
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF1E2233),
          elevation: 2,
          shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(16))),
          shadowColor: Colors.black.withValues(alpha: 0.3),
        ),
        listTileTheme: const ListTileThemeData(
          textColor: Colors.white,
          iconColor: Colors.white70,
        ),
        dividerTheme: const DividerThemeData(color: Colors.white12),
        chipTheme: ChipThemeData(
          backgroundColor: const Color(0xFF1E2233),
          labelStyle: const TextStyle(color: Colors.white),
          selectedColor: const Color(0xFF6C63FF),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        dialogTheme: const DialogThemeData(
          backgroundColor: Color(0xFF1E2233),
          titleTextStyle: TextStyle(
              color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
          contentTextStyle: TextStyle(color: Colors.white70, fontSize: 14),
        ),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: Color(0xFF2A2D3E),
          contentTextStyle: TextStyle(color: Colors.white),
        ),
        tabBarTheme: const TabBarThemeData(
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white54,
          indicatorColor: Colors.blueAccent,
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: Color(0xFF6C63FF),
          foregroundColor: Colors.white,
        ),
        popupMenuTheme: const PopupMenuThemeData(
          color: Color(0xFF1E2233),
          textStyle: TextStyle(color: Colors.white),
        ),
        dropdownMenuTheme: const DropdownMenuThemeData(
          textStyle: TextStyle(color: Colors.white),
        ),
        dataTableTheme: DataTableThemeData(
          headingTextStyle: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold),
          dataTextStyle: const TextStyle(color: Colors.white70),
          decoration: BoxDecoration(
            color: const Color(0xFF1E2233),
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        expansionTileTheme: const ExpansionTileThemeData(
          textColor: Colors.white,
          collapsedTextColor: Colors.white,
          iconColor: Colors.white70,
          collapsedIconColor: Colors.white54,
        ),
      ),
      initialRoute: initialRoute,
      routes: {
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const LoginScreen(),
        '/admin_dashboard': (context) => const AdminDashboard(),
        '/student_dashboard': (context) => const StudentDashboard(),
        '/room_selection': (context) => const RoomSelection(),
        '/complaint_screen': (context) => const ComplaintScreen(),
        '/manage_rooms': (context) => const ManageRooms(),
        '/view_complaints': (context) => const ViewComplaints(),
        '/student_management': (context) => const StudentManagement(),
        '/payment_management': (context) => const PaymentManagement(),
        '/attendance_management': (context) => const AttendanceManagement(),
        '/reports': (context) => const ReportsScreen(),
        '/dashboard_overview': (context) => const DashboardOverview(),
        '/student_profile': (context) => const StudentProfileScreen(),
        '/menu_management': (context) => const MenuManagement(),
        '/meal_menu': (context) => const MealMenuScreen(),
        '/room_requests': (context) => const RoomRequestsScreen(),
        '/old_student_records': (context) => const OldStudentRecords(),
      },
    );
  }
}
