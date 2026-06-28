import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:path_provider/path_provider.dart';
import '../data/database_helper.dart';
import '../providers/app_state.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_text_field.dart';
import 'login_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Shop Info Controllers
  final _shopArController = TextEditingController();
  final _shopEnController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _taglineController = TextEditingController();

  // Token settings
  final _prefixController = TextEditingController();

  // Security passwords
  final _adminPwdController = TextEditingController();
  final _doctorPinController = TextEditingController();
  final _receptionistPwdController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final state = Provider.of<AppStateNotifier>(context, listen: false);
    _shopArController.text = state.settings['shop_name_ar'] ?? '';
    _shopEnController.text = state.settings['shop_name_en'] ?? '';
    _addressController.text = state.settings['shop_address'] ?? '';
    _phoneController.text = state.settings['shop_phone'] ?? '';
    _taglineController.text = state.settings['shop_tagline'] ?? '';
    _prefixController.text = state.settings['token_prefix'] ?? '';
  }

  @override
  void dispose() {
    _shopArController.dispose();
    _shopEnController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _taglineController.dispose();
    _prefixController.dispose();
    _adminPwdController.dispose();
    _doctorPinController.dispose();
    _receptionistPwdController.dispose();
    super.dispose();
  }

  void _saveShopInfo() async {
    final state = Provider.of<AppStateNotifier>(context, listen: false);
    await state.updateSetting('shop_name_ar', _shopArController.text.trim());
    await state.updateSetting('shop_name_en', _shopEnController.text.trim());
    await state.updateSetting('shop_address', _addressController.text.trim());
    await state.updateSetting('shop_phone', _phoneController.text.trim());
    await state.updateSetting('shop_tagline', _taglineController.text.trim());

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Shop information saved!'), backgroundColor: Color(0xFF2ECC71)),
      );
    }
  }

  void _changeAdminPassword() async {
    if (_adminPwdController.text.trim().length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Admin password must be at least 6 characters.'), backgroundColor: Color(0xFFE74C3C)),
      );
      return;
    }
    await DatabaseHelper.instance.updateUserPassword('admin', _adminPwdController.text.trim());
    _adminPwdController.clear();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Admin password updated!'), backgroundColor: Color(0xFF2ECC71)),
      );
    }
  }

  void _changeDoctorPIN() async {
    if (_doctorPinController.text.trim().length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Doctor PIN must be exactly 6 digits.'), backgroundColor: Color(0xFFE74C3C)),
      );
      return;
    }
    await DatabaseHelper.instance.updateDoctorPin(_doctorPinController.text.trim());
    _doctorPinController.clear();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Doctor PIN updated!'), backgroundColor: Color(0xFF2ECC71)),
      );
    }
  }

  void _changeReceptionistPassword() async {
    if (_receptionistPwdController.text.trim().length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Receptionist password must be at least 6 characters.'), backgroundColor: Color(0xFFE74C3C)),
      );
      return;
    }
    await DatabaseHelper.instance.updateUserPassword('receptionist', _receptionistPwdController.text.trim());
    _receptionistPwdController.clear();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Receptionist password updated!'), backgroundColor: Color(0xFF2ECC71)),
      );
    }
  }

  void _saveTokenSettings() async {
    final state = Provider.of<AppStateNotifier>(context, listen: false);
    await state.updateSetting('token_prefix', _prefixController.text.trim().toUpperCase());
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Token settings saved!'), backgroundColor: Color(0xFF2ECC71)),
      );
    }
  }

  void _exportBackup() async {
    try {
      final jsonStr = await DatabaseHelper.instance.exportDatabaseToJson();
      final filename = 'optics_backup.json';
      
      String pathStr = '';
      if (Platform.isAndroid) {
        final dir = Directory('/storage/emulated/0/Download');
        if (await dir.exists()) {
          final file = File('${dir.path}/$filename');
          await file.writeAsBytes(jsonStr.codeUnits);
          pathStr = file.path;
        } else {
          final docDir = await getApplicationDocumentsDirectory();
          final file = File('${docDir.path}/$filename');
          await file.writeAsBytes(jsonStr.codeUnits);
          pathStr = file.path;
        }
      } else {
        final docDir = await getApplicationDocumentsDirectory();
        final file = File('${docDir.path}/$filename');
        await file.writeAsBytes(jsonStr.codeUnits);
        pathStr = file.path;
      }

      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Backup Success'),
            content: Text('Data exported to JSON successfully at:\n$pathStr'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
            ],
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to export backup: $e'), backgroundColor: const Color(0xFFE74C3C)),
      );
    }
  }

  void _importBackup() async {
    try {
      final filename = 'optics_backup.json';
      File? file;
      
      if (Platform.isAndroid) {
        final dir = Directory('/storage/emulated/0/Download');
        final f = File('${dir.path}/$filename');
        if (await f.exists()) {
          file = f;
        }
      }
      
      if (file == null) {
        final docDir = await getApplicationDocumentsDirectory();
        final f = File('${docDir.path}/$filename');
        if (await f.exists()) {
          file = f;
        }
      }

      if (file == null || !await file.exists()) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No backup file "optics_backup.json" found in Download or Documents directory.'), backgroundColor: Color(0xFFE74C3C)),
          );
        }
        return;
      }

      final jsonStr = await file.readAsString();
      await DatabaseHelper.instance.importDatabaseFromJson(jsonStr);

      final state = Provider.of<AppStateNotifier>(context, listen: false);
      await state.loadSettings();
      await state.refreshQueue();
      await state.refreshDashboard();

      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Backup Restored'),
            content: const Text('All databases, users, inventory, and orders have been restored successfully!'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => const LoginScreen()),
                    (route) => false,
                  );
                },
                child: const Text('OK, Log Out'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to import backup: $e'), backgroundColor: const Color(0xFFE74C3C)),
      );
    }
  }

  void _clearTodayTokens() async {
    await DatabaseHelper.instance.clearTodayTokens();
    final state = Provider.of<AppStateNotifier>(context, listen: false);
    await state.refreshQueue();
    await state.refreshDashboard();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Today's queue visits have been cleared."), backgroundColor: Color(0xFF2ECC71)),
      );
    }
  }

  void _factoryReset() async {
    // Show validation dialog for admin password
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Factory Reset Required'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('This will delete all records. Enter Admin password to confirm:'),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Admin Password'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final db = DatabaseHelper.instance;
                final verified = await db.authenticateUser('admin', controller.text);
                if (verified != null) {
                  await db.factoryReset();
                  
                  final state = Provider.of<AppStateNotifier>(context, listen: false);
                  await state.loadSettings();
                  state.logout();
                  
                  Navigator.pop(context); // close dialog
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => const LoginScreen()),
                    (route) => false,
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Incorrect admin password.'), backgroundColor: Color(0xFFE74C3C)),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE74C3C)),
              child: const Text('CONFIRM RESET'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppStateNotifier>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: const CustomAppBar(title: 'App Settings'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          children: [
            // Shop Information Group
            _buildSettingsContainer(
              title: 'SHOP INFORMATION',
              children: [
                CustomTextField(controller: _shopArController, label: 'Arabic Shop Name (Splash/AppBar)'),
                const SizedBox(height: 16),
                CustomTextField(controller: _shopEnController, label: 'English Shop Name (Receipts)'),
                const SizedBox(height: 16),
                CustomTextField(controller: _addressController, label: 'Shop Address'),
                const SizedBox(height: 16),
                CustomTextField(controller: _phoneController, label: 'Shop Phone Number'),
                const SizedBox(height: 16),
                CustomTextField(controller: _taglineController, label: 'Shop Tagline (Footer)'),
                const SizedBox(height: 20),
                CustomButton(text: 'SAVE SHOP DETAILS', onPressed: _saveShopInfo),
              ],
            ),
            const SizedBox(height: 24),

            // Token Generation Settings Group
            _buildSettingsContainer(
              title: 'TOKEN GENERATOR SETTINGS',
              children: [
                CustomTextField(controller: _prefixController, label: 'Token Prefix (e.g. NZR)'),
                const SizedBox(height: 16),
                SwitchListTile(
                  title: Text('Auto-Reset Daily Tokens', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600)),
                  subtitle: Text('Tokens start from 0001 each day.', style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF6B7280))),
                  value: state.settings['token_auto_reset'] == 'true',
                  activeColor: const Color(0xFFC9A84C),
                  contentPadding: EdgeInsets.zero,
                  onChanged: (val) {
                    state.updateSetting('token_auto_reset', val ? 'true' : 'false');
                  },
                ),
                const SizedBox(height: 16),
                CustomButton(text: 'SAVE TOKEN CONFIG', onPressed: _saveTokenSettings),
              ],
            ),
            const SizedBox(height: 24),

            // Security settings Group
            _buildSettingsContainer(
              title: 'SECURITY & AUTOLOGOUT',
              children: [
                // Auto logout dropdown
                Text(
                  'Auto-Logout Inactivity Timer',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13, color: const Color(0xFF0A1628)),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: state.settings['auto_logout_minutes'] ?? '10',
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onChanged: (val) {
                    if (val != null) {
                      state.updateSetting('auto_logout_minutes', val);
                    }
                  },
                  items: ['5', '10', '15', '30'].map((mins) {
                    return DropdownMenuItem(value: mins, child: Text('$mins Minutes'));
                  }).toList(),
                ),
                const Divider(height: 32),
                
                // Admin Password
                CustomTextField(controller: _adminPwdController, label: 'New Admin Password', hint: 'Enter new password', isPassword: true),
                const SizedBox(height: 12),
                CustomButton(text: 'CHANGE ADMIN PASSWORD', isSecondary: true, onPressed: _changeAdminPassword),
                const Divider(height: 32),
                
                // Doctor PIN
                CustomTextField(controller: _doctorPinController, label: 'New Doctor PIN (6 Digits)', hint: 'e.g. 123456', keyboardType: TextInputType.number, isPassword: true),
                const SizedBox(height: 12),
                CustomButton(text: 'CHANGE DOCTOR PIN', isSecondary: true, onPressed: _changeDoctorPIN),
                const Divider(height: 32),

                // Receptionist Password
                CustomTextField(controller: _receptionistPwdController, label: 'New Receptionist Password', hint: 'Enter new password', isPassword: true),
                const SizedBox(height: 12),
                CustomButton(text: 'CHANGE RECEPTIONIST PASSWORD', isSecondary: true, onPressed: _changeReceptionistPassword),
              ],
            ),
            const SizedBox(height: 24),

            // Receipt settings
            _buildSettingsContainer(
              title: 'RECEIPT/INVOICE DISPLAY CONFIG',
              children: [
                SwitchListTile(
                  title: Text('Show Lens Coatings', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600)),
                  value: state.settings['receipt_show_coatings'] == 'true',
                  activeColor: const Color(0xFFC9A84C),
                  contentPadding: EdgeInsets.zero,
                  onChanged: (val) {
                    state.updateSetting('receipt_show_coatings', val ? 'true' : 'false');
                  },
                ),
                SwitchListTile(
                  title: Text('Show PD (Pupil Distance)', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600)),
                  value: state.settings['receipt_show_pd'] == 'true',
                  activeColor: const Color(0xFFC9A84C),
                  contentPadding: EdgeInsets.zero,
                  onChanged: (val) {
                    state.updateSetting('receipt_show_pd', val ? 'true' : 'false');
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Data backups and clear Group
            _buildSettingsContainer(
              title: 'DATA MANAGEMENT & BACKUPS',
              children: [
                CustomButton(text: '📤 EXPORT JSON BACKUP FILE', isSecondary: true, onPressed: _exportBackup),
                const SizedBox(height: 12),
                CustomButton(text: '📥 IMPORT JSON RESTORE BACKUP', isSecondary: true, onPressed: _importBackup),
                const SizedBox(height: 12),
                CustomButton(text: '🗑️ CLEAR TODAY\'S QUEUE TOKENS', isSecondary: true, onPressed: _clearTodayTokens),
                const Divider(height: 32),
                ElevatedButton(
                  onPressed: _factoryReset,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE74C3C),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    minimumSize: const Size.fromHeight(50),
                  ),
                  child: Text('⚠️ FACTORY RESET APPLICATION', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsContainer({required String title, required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: const Color(0xFF0A1628).withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF0A1628), letterSpacing: 1.0),
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}
