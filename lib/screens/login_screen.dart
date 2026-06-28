import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../data/database_helper.dart';
import '../providers/app_state.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_text_field.dart';
import 'admin/dashboard_screen.dart';
import 'doctor/doctor_dashboard_screen.dart';
import 'receptionist/receptionist_dashboard_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  
  String _selectedRole = 'Admin'; // Admin, Doctor, Receptionist
  String _doctorPin = '';
  bool _isLoading = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleLogin() async {
    setState(() => _isLoading = true);
    final db = DatabaseHelper.instance;
    final state = Provider.of<AppStateNotifier>(context, listen: false);

    if (_selectedRole == 'Doctor') {
      if (_doctorPin.length != 6) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a 6-digit PIN.'),
            backgroundColor: Color(0xFFE74C3C),
          ),
        );
        setState(() => _isLoading = false);
        return;
      }
      
      final docUser = await db.authenticateDoctorPin(_doctorPin);
      if (docUser != null) {
        state.login(docUser);
        _navigateToDashboard(docUser.role);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invalid Doctor PIN. Please try again.'),
            backgroundColor: Color(0xFFE74C3C),
          ),
        );
        setState(() {
          _doctorPin = '';
          _isLoading = false;
        });
      }
    } else {
      if (!_formKey.currentState!.validate()) {
        setState(() => _isLoading = false);
        return;
      }

      final user = await db.authenticateUser(
        _usernameController.text.trim(),
        _passwordController.text,
      );

      if (user != null && user.role == _selectedRole) {
        state.login(user);
        _navigateToDashboard(user.role);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Invalid username, password, or role for $_selectedRole.'),
            backgroundColor: const Color(0xFFE74C3C),
          ),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  void _navigateToDashboard(String role) {
    Widget nextScreen;
    if (role == 'Admin') {
      nextScreen = const AdminDashboardScreen();
    } else if (role == 'Doctor') {
      nextScreen = const DoctorDashboardScreen();
    } else {
      nextScreen = const ReceptionistDashboardScreen();
    }

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => nextScreen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeInOut;
          var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  void _onKeypadTap(String val) {
    if (_doctorPin.length < 6) {
      setState(() {
        _doctorPin += val;
      });
      if (_doctorPin.length == 6) {
        _handleLogin();
      }
    }
  }

  void _onKeypadDelete() {
    if (_doctorPin.isNotEmpty) {
      setState(() {
        _doctorPin = _doctorPin.substring(0, _doctorPin.length - 1);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      body: SafeArea(
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 20),
                // Logo & Header
                Image.asset(
                  'assets/images/logo.png',
                  height: 90,
                  errorBuilder: (context, error, stackTrace) => Container(),
                ),
                const SizedBox(height: 12),
                Text(
                  'النظرات',
                  style: GoogleFonts.cairo(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFC9A84C),
                    height: 1.2,
                  ),
                ),
                Text(
                  'Optics Management System',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: const Color(0xFF6B7280),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 36),

                // Role Selector Cards
                Text(
                  'SELECT YOUR ROLE',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0A1628),
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildRoleCard('Admin', Icons.admin_panel_settings_outlined),
                    _buildRoleCard('Doctor', Icons.medical_services_outlined),
                    _buildRoleCard('Receptionist', Icons.people_outline),
                  ],
                ),
                const SizedBox(height: 36),

                // Conditional Form
                if (_selectedRole == 'Doctor')
                  _buildDoctorPinPanel()
                else
                  _buildStandardLoginForm(),
                  
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleCard(String role, IconData icon) {
    final isSelected = _selectedRole == role;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedRole = role;
          _doctorPin = '';
        });
      },
      child: Container(
        width: (MediaQuery.of(context).size.width - 64) / 3,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xFFC9A84C) : Colors.transparent,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? const Color(0xFFC9A84C).withOpacity(0.15)
                  : const Color(0xFF0A1628).withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? const Color(0xFFC9A84C) : const Color(0xFF0A1628),
              size: 26,
            ),
            const SizedBox(height: 8),
            Text(
              role,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? const Color(0xFFC9A84C) : const Color(0xFF6B7280),
              ),
            ),
          ],
        ),
      ).animate(target: isSelected ? 1 : 0).scale(begin: const Offset(1.0, 1.0), end: const Offset(1.03, 1.03), duration: 150.ms),
    );
  }

  Widget _buildStandardLoginForm() {
    return Form(
      key: _formKey,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0A1628).withOpacity(0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            CustomTextField(
              controller: _usernameController,
              label: 'Username',
              hint: 'Enter your username',
              prefixIcon: Icons.person_outline,
              validator: (val) {
                if (val == null || val.trim().isEmpty) return 'Username is required';
                return null;
              },
            ),
            const SizedBox(height: 20),
            CustomTextField(
              controller: _passwordController,
              label: 'Password',
              hint: 'Enter your password',
              isPassword: true,
              prefixIcon: Icons.lock_outline,
              validator: (val) {
                if (val == null || val.isEmpty) return 'Password is required';
                return null;
              },
            ),
            const SizedBox(height: 28),
            CustomButton(
              text: 'LOGIN AS ${ _selectedRole.toUpperCase()}',
              isLoading: _isLoading,
              onPressed: _handleLogin,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDoctorPinPanel() {
    return Column(
      children: [
        // PIN Display dots
        Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0A1628).withOpacity(0.05),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Text(
                'ENTER DOCTOR PIN',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF6B7280),
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(6, (index) {
                  bool filled = index < _doctorPin.length;
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled ? const Color(0xFFC9A84C) : Colors.transparent,
                      border: Border.all(
                        color: const Color(0xFFC9A84C),
                        width: 2,
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Keypad Grid
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0A1628).withOpacity(0.05),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              _buildKeypadRow(['1', '2', '3']),
              _buildKeypadRow(['4', '5', '6']),
              _buildKeypadRow(['7', '8', '9']),
              _buildKeypadLastRow(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildKeypadRow(List<String> values) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: values.map((val) => _buildKeypadButton(val)).toList(),
    );
  }

  Widget _buildKeypadLastRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // Clear Button (or empty placeholder)
        _buildSpecialKeypadButton('Clear', () {
          setState(() {
            _doctorPin = '';
          });
        }),
        _buildKeypadButton('0'),
        // Backspace Button
        _buildSpecialKeypadButton('⌫', _onKeypadDelete),
      ],
    );
  }

  Widget _buildKeypadButton(String digit) {
    return Container(
      margin: const EdgeInsets.all(6),
      width: 70,
      height: 70,
      child: TextButton(
        onPressed: () => _onKeypadTap(digit),
        style: TextButton.styleFrom(
          shape: const CircleBorder(),
          backgroundColor: const Color(0xFFF5F6FA),
          foregroundColor: const Color(0xFF0A1628),
        ),
        child: Text(
          digit,
          style: GoogleFonts.poppins(
            fontSize: 24,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildSpecialKeypadButton(String label, VoidCallback action) {
    return Container(
      margin: const EdgeInsets.all(6),
      width: 70,
      height: 70,
      child: TextButton(
        onPressed: action,
        style: TextButton.styleFrom(
          shape: const CircleBorder(),
          foregroundColor: const Color(0xFF0A1628),
        ),
        child: Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: label == 'Clear' ? 14 : 20,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
