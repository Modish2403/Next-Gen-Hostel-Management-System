import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:google_fonts/google_fonts.dart';
import '../../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  // Common state
  bool _isLogin = true;
  bool _isLoading = false;
  final _authService = AuthService();

  // Login Controllers
  final _loginIdentifierController = TextEditingController();
  final _loginPasswordController = TextEditingController();
  final _loginFormKey = GlobalKey<FormState>();

  // Register Controllers
  final _regNameController = TextEditingController();
  final _regEmailController = TextEditingController();
  final _regPasswordController = TextEditingController();
  final _regConfirmPasswordController = TextEditingController();
  String _regRole = 'student';
  final _regFormKey = GlobalKey<FormState>();

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeIn,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _loginIdentifierController.dispose();
    _loginPasswordController.dispose();
    _regNameController.dispose();
    _regEmailController.dispose();
    _regPasswordController.dispose();
    _regConfirmPasswordController.dispose();
    super.dispose();
  }

  void _toggleAuthMode() {
    setState(() {
      _isLogin = !_isLogin;
    });
    _animationController.reset();
    _animationController.forward();
  }

  void _login() async {
    if (_loginFormKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        final user = await _authService.signIn(
          identifier: _loginIdentifierController.text.trim(),
          password: _loginPasswordController.text.trim(),
        );

        if (!mounted) return;

        if (user.role == 'admin') {
          Navigator.pushNamedAndRemoveUntil(context, '/admin_dashboard', (route) => false);
        } else {
          Navigator.pushNamedAndRemoveUntil(context, '/student_dashboard', (route) => false);
        }
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  void _register() async {
    if (_regFormKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        await _authService.signUp(
          email: _regEmailController.text.trim(),
          password: _regPasswordController.text.trim(),
          name: _regNameController.text.trim(),
          role: _regRole,
        );

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Account created! You can now login.'), backgroundColor: Colors.green),
        );
        _toggleAuthMode();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background Image
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/hostel_bg.png'),
                fit: BoxFit.cover,
              ),
            ),
          ),
          // Content
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
                    child: Container(
                      padding: const EdgeInsets.all(40),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.3),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 40,
                            offset: const Offset(0, 20),
                          ),
                        ],
                      ),
                      child: FadeTransition(
                        opacity: _fadeAnimation,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildIcon(_isLogin ? Icons.login_rounded : Icons.person_add_rounded),
                            const SizedBox(height: 20),
                            _buildTitle(_isLogin ? 'Sign In' : 'Create Account'),
                            _buildSubtitle(_isLogin ? 'Welcome back to the portal' : 'Enter your details to register'),
                            const SizedBox(height: 30),
                            _isLogin ? _buildLoginForm() : _buildRegisterForm(),
                            const SizedBox(height: 20),
                            _buildToggleLink(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginForm() {
    return Form(
      key: _loginFormKey,
      child: Column(
        children: [
          _buildTextField(hint: 'Email or Username', controller: _loginIdentifierController, icon: Icons.person_outline),
          const SizedBox(height: 20),
          _buildTextField(hint: 'Password', controller: _loginPasswordController, icon: Icons.lock_outline, isPassword: true),
          const SizedBox(height: 30),
          _buildSubmitButton(text: 'LOGIN', onPressed: _login),
        ],
      ),
    );
  }

  Widget _buildRegisterForm() {
    return Form(
      key: _regFormKey,
      child: Column(
        children: [
          _buildTextField(hint: 'Full Name', controller: _regNameController, icon: Icons.badge_outlined),
          const SizedBox(height: 15),
          _buildTextField(hint: 'Email Address', controller: _regEmailController, icon: Icons.email_outlined),
          const SizedBox(height: 15),
          _buildTextField(hint: 'Password', controller: _regPasswordController, icon: Icons.lock_outline, isPassword: true),
          const SizedBox(height: 20),
          _buildRoleToggle(),
          const SizedBox(height: 30),
          _buildSubmitButton(text: 'REGISTER', onPressed: _register),
        ],
      ),
    );
  }

  Widget _buildRoleToggle() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          _buildRoleOption('student', 'Student', Icons.school_outlined),
          _buildRoleOption('admin', 'Admin', Icons.admin_panel_settings_outlined),
        ],
      ),
    );
  }

  Widget _buildRoleOption(String value, String label, IconData icon) {
    bool isSelected = _regRole == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _regRole = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white.withValues(alpha: 0.2) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: isSelected 
              ? [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 4, offset: const Offset(0, 2))]
              : [],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: isSelected ? const Color(0xFFF8F9FA) : const Color(0xFFADB5BD)),
              const SizedBox(width: 8),
              Text(
                label,
                style: GoogleFonts.poppins(
                  color: isSelected ? const Color(0xFFF8F9FA) : const Color(0xFFADB5BD),
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToggleLink() {
    return TextButton(
      onPressed: _toggleAuthMode,
      child: Text(
        _isLogin 
          ? "Don't have an account? Register here" 
          : "Already have an account? Login here",
        style: GoogleFonts.poppins(
          color: const Color(0xFFA5B4FC), // Soft lavender-blue for premium link feel
          fontSize: 13,
          fontWeight: FontWeight.w500,
          decoration: TextDecoration.underline,
          decorationColor: const Color(0xFFA5B4FC),
        ),
      ),
    );
  }

  Widget _buildIcon(IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Icon(icon, size: 40, color: const Color(0xFFF8F9FA)),
    );
  }

  Widget _buildTitle(String text) {
    return Text(text, style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFFF8F9FA), letterSpacing: 0.5));
  }

  Widget _buildSubtitle(String text) {
    return Text(text, textAlign: TextAlign.center, style: GoogleFonts.poppins(fontSize: 14, color: const Color(0xFFDEE2E6)));
  }

  Widget _buildTextField({required String hint, required TextEditingController controller, required IconData icon, bool isPassword = false}) {
    return TextFormField(
      controller: controller,
      obscureText: isPassword,
      style: GoogleFonts.poppins(color: const Color(0xFFF8F9FA), fontSize: 13),
      decoration: _inputDecoration(hint, icon),
      validator: (v) => v == null || v.isEmpty ? 'Required' : null,
    );
  }

  InputDecoration _inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFFCED4DA), fontSize: 13),
      prefixIcon: Icon(icon, color: const Color(0xFFDEE2E6), size: 18),
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.1),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.3), width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.2), width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.5), width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }

  Widget _buildSubmitButton({required String text, required VoidCallback onPressed}) {
    return Container(
      width: double.infinity,
      height: 52,
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF6A11CB), Color(0xFF2575FC)]),
        borderRadius: BorderRadius.circular(15),
        boxShadow: [BoxShadow(color: const Color(0xFF2575FC).withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 6))],
      ),
      child: ElevatedButton(
        onPressed: _isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
        child: _isLoading ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : Text(text, style: GoogleFonts.poppins(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold, letterSpacing: 1)),
      ),
    );
  }
}
