import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../login_screen.dart';
import '../settings_screen.dart';
import 'tabs/home_tab.dart';
import 'tabs/queue_tab.dart';
import 'tabs/inventory_tab.dart';
import 'tabs/reports_tab.dart';
import 'patient_registration_screen.dart';
import 'patient_history_screen.dart';
import 'orders_management_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({Key? key}) : super(key: key);

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _currentIndex = 0;

  final List<Widget> _tabs = [
    const HomeTab(),
    const QueueTab(),
    const PatientRegistrationScreen(isTab: true),
    const InventoryTab(),
    const ReportsTab(),
  ];

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppStateNotifier>(context);

    // Auto-logout user activity interceptor wrapper
    return Listener(
      onPointerDown: (_) => state.resetInactivityTimer(),
      onPointerMove: (_) => state.resetInactivityTimer(),
      child: Scaffold(
        drawer: _buildAdminDrawer(context, state),
        body: IndexedStack(
          index: _currentIndex,
          children: _tabs,
        ),
        bottomNavigationBar: _buildBottomNavBar(),
      ),
    );
  }

  Widget _buildAdminDrawer(BuildContext context, AppStateNotifier state) {
    return Drawer(
      backgroundColor: const Color(0xFFF5F6FA),
      child: Column(
        children: [
          // Drawer Header: Navy gradient with Gold Arabic shop name
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(top: 60, bottom: 24, left: 20, right: 20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF0A1628), Color(0xFF1E3A5F)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Image.asset(
                      'assets/images/logo.png',
                      height: 50,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.remove_red_eye_outlined,
                        color: Color(0xFFC9A84C),
                        size: 36,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'النظرات',
                      style: GoogleFonts.cairo(
                        color: const Color(0xFFC9A84C),
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Al-Nazarat Optics',
                  style: GoogleFonts.poppins(
                    color: Colors.white70,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  state.currentUser?.username != null
                      ? 'Role: ${state.currentUser!.role} (${state.currentUser!.username})'
                      : '',
                  style: GoogleFonts.poppins(
                    color: const Color(0xFFC9A84C),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          // Drawer Items
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 12),
              children: [
                _buildDrawerItem(
                  context,
                  icon: Icons.history_edu_outlined,
                  title: 'Patient History',
                  onTap: () {
                    Navigator.pop(context); // close drawer
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const PatientHistoryScreen()),
                    );
                  },
                ),
                _buildDrawerItem(
                  context,
                  icon: Icons.receipt_long_outlined,
                  title: 'Orders Management',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const OrdersManagementScreen()),
                    );
                  },
                ),
                _buildDrawerItem(
                  context,
                  icon: Icons.settings_outlined,
                  title: 'Settings',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const SettingsScreen()),
                    );
                  },
                ),
                const Divider(color: Color(0xFFE5E7EB), thickness: 1.5, indent: 16, endIndent: 16),
                _buildDrawerItem(
                  context,
                  icon: Icons.logout_outlined,
                  title: 'Logout',
                  color: const Color(0xFFE74C3C),
                  onTap: () => _confirmLogout(context, state),
                ),
              ],
            ),
          ),
          // App version at bottom
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'v1.0.0 | Built Offline',
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: const Color(0xFF6B7280),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? color,
  }) {
    final activeColor = color ?? const Color(0xFF0A1628);
    return ListTile(
      leading: Icon(icon, color: activeColor, size: 22),
      title: Text(
        title,
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.w600,
          fontSize: 14,
          color: activeColor,
        ),
      ),
      onTap: onTap,
      dense: true,
      visualDensity: VisualDensity.compact,
    );
  }

  void _confirmLogout(BuildContext context, AppStateNotifier state) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Confirm Logout',
                style: GoogleFonts.playfairDisplay(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF0A1628),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Are you sure you want to log out of Al-Nazarat Optics?',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: const Color(0xFF6B7280),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        'Cancel',
                        style: GoogleFonts.poppins(
                          color: const Color(0xFF6B7280),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        state.logout();
                        Navigator.pop(context); // close sheet
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(builder: (context) => const LoginScreen()),
                          (route) => false,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE74C3C),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(
                        'Logout',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBottomNavBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0A1628).withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(0, Icons.home_outlined, 'Home'),
          _buildNavItem(1, Icons.confirmation_num_outlined, 'Queue'),
          _buildMiddleNavItem(),
          _buildNavItem(3, Icons.inventory_2_outlined, 'Inventory'),
          _buildNavItem(4, Icons.bar_chart_outlined, 'Reports'),
        ],
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final isSelected = _currentIndex == index;
    return InkWell(
      onTap: () {
        setState(() {
          _currentIndex = index;
        });
      },
      child: Container(
        height: 60,
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Active Gold dot indicator
            Container(
              height: 4,
              width: 24,
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFFC9A84C) : Colors.transparent,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(4)),
              ),
            ),
            Icon(
              icon,
              color: isSelected ? const Color(0xFFC9A84C) : const Color(0xFF6B7280),
              size: 24,
            ),
            if (isSelected)
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFC9A84C),
                ),
              )
            else
              const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildMiddleNavItem() {
    final isSelected = _currentIndex == 2;
    return InkWell(
      onTap: () {
        setState(() {
          _currentIndex = 2;
        });
      },
      child: Container(
        height: 60,
        alignment: Alignment.center,
        child: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [Color(0xFFC9A84C), Color(0xFFF0D080)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFC9A84C).withOpacity(0.35),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(
              color: isSelected ? const Color(0xFF0A1628) : Colors.white,
              width: 2,
            ),
          ),
          child: const Icon(
            Icons.add,
            color: Color(0xFF0A1628),
            size: 28,
          ),
        ),
      ),
    );
  }
}
