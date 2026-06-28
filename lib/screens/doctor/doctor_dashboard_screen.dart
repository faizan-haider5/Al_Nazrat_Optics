import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../data/database_helper.dart';
import '../../data/models.dart';
import '../../providers/app_state.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/empty_state_view.dart';
import '../login_screen.dart';

class DoctorDashboardScreen extends StatefulWidget {
  const DoctorDashboardScreen({Key? key}) : super(key: key);

  @override
  State<DoctorDashboardScreen> createState() => _DoctorDashboardScreenState();
}

class _DoctorDashboardScreenState extends State<DoctorDashboardScreen> {
  int _currentTab = 0;

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppStateNotifier>(context);

    return Listener(
      onPointerDown: (_) => state.resetInactivityTimer(),
      onPointerMove: (_) => state.resetInactivityTimer(),
      child: Scaffold(
        body: _currentTab == 0
            ? const DoctorQueueTab()
            : const DoctorSettingsTab(),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _currentTab,
          onTap: (index) {
            setState(() {
              _currentTab = index;
            });
          },
          selectedItemColor: const Color(0xFFC9A84C),
          unselectedItemColor: const Color(0xFF6B7280),
          backgroundColor: Colors.white,
          selectedLabelStyle: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 12),
          unselectedLabelStyle: GoogleFonts.poppins(fontSize: 12),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.medical_services_outlined),
              label: 'Patients',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.settings_outlined),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}

// Doctor Queue view
class DoctorQueueTab extends StatefulWidget {
  const DoctorQueueTab({Key? key}) : super(key: key);

  @override
  State<DoctorQueueTab> createState() => _DoctorQueueTabState();
}

class _DoctorQueueTabState extends State<DoctorQueueTab> {
  List<Map<String, dynamic>> _waitingPatients = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _refreshDoctorQueue();
  }

  void _refreshDoctorQueue() async {
    setState(() => _isLoading = true);
    final db = DatabaseHelper.instance;
    // Doctor queue filters: Waiting or With Doctor
    final list = await db.getQueueList();
    final doctorList = list.where((item) => item['status'] == 'Waiting' || item['status'] == 'With Doctor').toList();
    setState(() {
      _waitingPatients = doctorList;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: CustomAppBar(
        title: 'Doctor Queue',
        leading: const Icon(Icons.medical_services_outlined, color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshDoctorQueue,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _refreshDoctorQueue(),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFFC9A84C)))
            : _waitingPatients.isEmpty
                ? const EmptyStateView(
                    icon: Icons.person_outline,
                    title: 'No Patients Waiting',
                    subtitle: 'Your queue is currently empty. Refresh or wait for receptionist tokens.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _waitingPatients.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = _waitingPatients[index];
                      return _buildQueueItem(item);
                    },
                  ),
      ),
    );
  }

  Widget _buildQueueItem(Map<String, dynamic> item) {
    final status = item['status'] as String;
    final date = DateTime.parse(item['visit_date'] as String);
    final timeStr = DateFormat('hh:mm a').format(date);

    return InkWell(
      onTap: () => _openExaminationForm(item),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0A1628).withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFC9A84C).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Text(
                item['token_number'].toString().split('-').last,
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFFC9A84C),
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['full_name'],
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: const Color(0xFF1A1A2E),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${item['age']} yrs • ${item['gender']} • $timeStr',
                    style: GoogleFonts.poppins(
                      color: const Color(0xFF6B7280),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B7280)),
          ],
        ),
      ),
    );
  }

  void _openExaminationForm(Map<String, dynamic> item) async {
    final db = DatabaseHelper.instance;
    final visitId = item['id'] as int;
    
    // Set status to "With Doctor"
    await db.updateVisitStatus(visitId, 'With Doctor');

    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ExaminationFormScreen(
            visitItem: item,
            onSubmitted: () {
              _refreshDoctorQueue();
            },
          ),
        ),
      );
    }
  }
}

// Examination Form Screen
class ExaminationFormScreen extends StatefulWidget {
  final Map<String, dynamic> visitItem;
  final VoidCallback onSubmitted;

  const ExaminationFormScreen({
    Key? key,
    required this.visitItem,
    required this.onSubmitted,
  }) : super(key: key);

  @override
  State<ExaminationFormScreen> createState() => _ExaminationFormScreenState();
}

class _ExaminationFormScreenState extends State<ExaminationFormScreen> {
  // OD Right Eye
  double rightSph = 0.00;
  double rightCyl = 0.00;
  int rightAxis = 90;
  double rightAdd = 1.00;
  double rightPd = 62.0;

  // OS Left Eye
  double leftSph = 0.00;
  double leftCyl = 0.00;
  int leftAxis = 90;
  double leftAdd = 1.00;
  double leftPd = 62.0;

  final TextEditingController _notesController = TextEditingController();

  final List<String> _diagnosisList = ['Myopia', 'Hyperopia', 'Astigmatism', 'Presbyopia', 'Normal'];
  final List<String> _selectedDiagnosis = [];

  bool _isSubmitting = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _submitPrescription() async {
    setState(() => _isSubmitting = true);

    try {
      final db = DatabaseHelper.instance;
      final visitId = widget.visitItem['id'] as int;

      // Create prescription entity
      final rx = Prescription(
        visitId: visitId,
        rightSph: rightSph,
        rightCyl: rightCyl,
        rightAxis: rightAxis,
        rightAdd: rightAdd,
        rightPd: rightPd,
        leftSph: leftSph,
        leftCyl: leftCyl,
        leftAxis: leftAxis,
        leftAdd: leftAdd,
        leftPd: leftPd,
        diagnosis: _selectedDiagnosis.isEmpty ? 'Normal' : _selectedDiagnosis.join(', '),
        doctorNotes: _notesController.text.trim().isNotEmpty ? _notesController.text.trim() : null,
        createdAt: DateTime.now(),
      );

      // Save to DB
      await db.insertPrescription(rx);

      // Update visit status to "With Admin"
      await db.updateVisitStatus(visitId, 'With Admin');

      // Trigger success animation screen
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => SuccessAnimationScreen(
              onFinish: () {
                widget.onSubmitted();
              },
            ),
          ),
        );
      }
    } catch (e) {
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving prescription: $e'),
          backgroundColor: const Color(0xFFE74C3C),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: CustomAppBar(
        title: 'Examination - ${widget.visitItem['full_name']}',
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Patient details card
            _buildPatientHeaderCard(),
            const SizedBox(height: 24),

            // Section 1: Distance Vision
            _buildSectionHeader('Section 1 — Distance Vision (SPH / CYL / AXIS)'),
            const SizedBox(height: 12),
            _buildDistanceVisionGrid(),
            const SizedBox(height: 24),

            // Section 2: Near Vision / ADD
            _buildSectionHeader('Section 2 — Near Vision / ADD (ADD / PD)'),
            const SizedBox(height: 12),
            _buildNearVisionGrid(),
            const SizedBox(height: 24),

            // Section 4: Referral Diagnosis Chips
            _buildSectionHeader('Section 3 — Referral Diagnosis'),
            const SizedBox(height: 12),
            _buildDiagnosisChips(),
            const SizedBox(height: 24),

            // Section 3: Doctor's Notes
            _buildSectionHeader("Section 4 — Doctor's Notes / Recommendations"),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: TextFormField(
                controller: _notesController,
                maxLines: 4,
                style: GoogleFonts.poppins(fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'e.g. Use blue cut lenses for screen work. Progressive lenses recommended.',
                  hintStyle: GoogleFonts.poppins(color: const Color(0xFF6B7280).withOpacity(0.5)),
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Submit Button
            CustomButton(
              text: 'SUBMIT PRESCRIPTION → SEND TO ADMIN',
              isLoading: _isSubmitting,
              onPressed: _submitPrescription,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPatientHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0A1628).withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.visitItem['full_name'],
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: const Color(0xFF0A1628),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Token: ${widget.visitItem['token_number']} | ${widget.visitItem['gender']} | Age: ${widget.visitItem['age']}',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: const Color(0xFF6B7280),
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFC9A84C).withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              widget.visitItem['visit_type'],
              style: GoogleFonts.poppins(
                color: const Color(0xFFC9A84C),
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: GoogleFonts.poppins(
        fontWeight: FontWeight.bold,
        fontSize: 14,
        color: const Color(0xFF0A1628),
      ),
    );
  }

  Widget _buildDistanceVisionGrid() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          // Header row
          Row(
            children: [
              Expanded(flex: 2, child: Container()),
              Expanded(
                flex: 3,
                child: Center(
                  child: Text('SPH', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFF6B7280))),
                ),
              ),
              Expanded(
                flex: 3,
                child: Center(
                  child: Text('CYL', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFF6B7280))),
                ),
              ),
              Expanded(
                flex: 3,
                child: Center(
                  child: Text('AXIS', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFF6B7280))),
                ),
              ),
            ],
          ),
          const Divider(),
          const SizedBox(height: 8),
          
          // Right Eye OD
          Row(
            children: [
              Expanded(
                flex: 2,
                child: Text('Right OD', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13)),
              ),
              Expanded(
                flex: 3,
                child: _buildStepperControl(
                  val: rightSph,
                  min: -20.00,
                  max: 20.00,
                  step: 0.25,
                  onChanged: (newVal) => setState(() => rightSph = newVal),
                  isDecimal: true,
                ),
              ),
              Expanded(
                flex: 3,
                child: _buildStepperControl(
                  val: rightCyl,
                  min: -6.00,
                  max: 6.00,
                  step: 0.25,
                  onChanged: (newVal) => setState(() => rightCyl = newVal),
                  isDecimal: true,
                ),
              ),
              Expanded(
                flex: 3,
                child: _buildStepperControl(
                  val: rightAxis.toDouble(),
                  min: 1.0,
                  max: 180.0,
                  step: 1.0,
                  onChanged: (newVal) => setState(() => rightAxis = newVal.toInt()),
                  isDecimal: false,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Left Eye OS
          Row(
            children: [
              Expanded(
                flex: 2,
                child: Text('Left OS', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13)),
              ),
              Expanded(
                flex: 3,
                child: _buildStepperControl(
                  val: leftSph,
                  min: -20.00,
                  max: 20.00,
                  step: 0.25,
                  onChanged: (newVal) => setState(() => leftSph = newVal),
                  isDecimal: true,
                ),
              ),
              Expanded(
                flex: 3,
                child: _buildStepperControl(
                  val: leftCyl,
                  min: -6.00,
                  max: 6.00,
                  step: 0.25,
                  onChanged: (newVal) => setState(() => leftCyl = newVal),
                  isDecimal: true,
                ),
              ),
              Expanded(
                flex: 3,
                child: _buildStepperControl(
                  val: leftAxis.toDouble(),
                  min: 1.0,
                  max: 180.0,
                  step: 1.0,
                  onChanged: (newVal) => setState(() => leftAxis = newVal.toInt()),
                  isDecimal: false,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNearVisionGrid() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(flex: 2, child: Container()),
              Expanded(
                flex: 3,
                child: Center(
                  child: Text('ADD', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFF6B7280))),
                ),
              ),
              Expanded(
                flex: 3,
                child: Center(
                  child: Text('PD (Pupil Dist)', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFF6B7280))),
                ),
              ),
            ],
          ),
          const Divider(),
          const SizedBox(height: 8),

          Row(
            children: [
              Expanded(
                flex: 2,
                child: Text('Right Eye', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13)),
              ),
              Expanded(
                flex: 3,
                child: _buildStepperControl(
                  val: rightAdd,
                  min: 0.75,
                  max: 3.50,
                  step: 0.25,
                  onChanged: (newVal) => setState(() => rightAdd = newVal),
                  isDecimal: true,
                ),
              ),
              Expanded(
                flex: 3,
                child: _buildStepperControl(
                  val: rightPd,
                  min: 45.0,
                  max: 80.0,
                  step: 0.5,
                  onChanged: (newVal) => setState(() => rightPd = newVal),
                  isDecimal: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                flex: 2,
                child: Text('Left Eye', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13)),
              ),
              Expanded(
                flex: 3,
                child: _buildStepperControl(
                  val: leftAdd,
                  min: 0.75,
                  max: 3.50,
                  step: 0.25,
                  onChanged: (newVal) => setState(() => leftAdd = newVal),
                  isDecimal: true,
                ),
              ),
              Expanded(
                flex: 3,
                child: _buildStepperControl(
                  val: leftPd,
                  min: 45.0,
                  max: 80.0,
                  step: 0.5,
                  onChanged: (newVal) => setState(() => leftPd = newVal),
                  isDecimal: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStepperControl({
    required double val,
    required double min,
    required double max,
    required double step,
    required Function(double) onChanged,
    required bool isDecimal,
  }) {
    String displayVal = isDecimal 
        ? (val >= 0 ? '+' : '') + val.toStringAsFixed(2)
        : val.toInt().toString();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: [
          GestureDetector(
            onTap: () {
              if (val + step <= max) {
                onChanged(val + step);
              }
            },
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFC9A84C).withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Icon(Icons.keyboard_arrow_up, size: 16, color: Color(0xFFC9A84C)),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            displayVal,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1A1A2E),
            ),
          ),
          const SizedBox(height: 4),
          GestureDetector(
            onTap: () {
              if (val - step >= min) {
                onChanged(val - step);
              }
            },
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFC9A84C).withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Icon(Icons.keyboard_arrow_down, size: 16, color: Color(0xFFC9A84C)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiagnosisChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _diagnosisList.map((dx) {
        bool isSelected = _selectedDiagnosis.contains(dx);
        return FilterChip(
          label: Text(
            dx,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected ? Colors.white : const Color(0xFF6B7280),
            ),
          ),
          selected: isSelected,
          selectedColor: const Color(0xFF0A1628),
          checkmarkColor: Colors.white,
          onSelected: (bool selected) {
            setState(() {
              if (selected) {
                if (dx == 'Normal') {
                  _selectedDiagnosis.clear();
                  _selectedDiagnosis.add('Normal');
                } else {
                  _selectedDiagnosis.remove('Normal');
                  _selectedDiagnosis.add(dx);
                }
              } else {
                _selectedDiagnosis.remove(dx);
              }
            });
          },
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: isSelected ? Colors.transparent : const Color(0xFFE5E7EB),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// Success Animation Screen
class SuccessAnimationScreen extends StatefulWidget {
  final VoidCallback onFinish;

  const SuccessAnimationScreen({Key? key, required this.onFinish}) : super(key: key);

  @override
  State<SuccessAnimationScreen> createState() => _SuccessAnimationScreenState();
}

class _SuccessAnimationScreenState extends State<SuccessAnimationScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1800), () {
      Navigator.pop(context);
      widget.onFinish();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1628),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Success Animated Checkmark
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Color(0xFF2ECC71),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check,
                color: Colors.white,
                size: 64,
              ),
            )
            .animate()
            .scale(duration: 400.ms, curve: Curves.easeOutBack)
            .then()
            .shake(duration: 300.ms),
            
            const SizedBox(height: 24),
            
            Text(
              'Prescription Submitted!',
              style: GoogleFonts.playfairDisplay(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            )
            .animate()
            .fadeIn(delay: 200.ms, duration: 400.ms),
            
            const SizedBox(height: 8),
            
            Text(
              'Sent to Admin for frame selection.',
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: const Color(0xFF6B7280),
              ),
            )
            .animate()
            .fadeIn(delay: 450.ms, duration: 400.ms),
          ],
        ),
      ),
    );
  }
}

// Doctor Settings Tab
class DoctorSettingsTab extends StatefulWidget {
  const DoctorSettingsTab({Key? key}) : super(key: key);

  @override
  State<DoctorSettingsTab> createState() => _DoctorSettingsTabState();
}

class _DoctorSettingsTabState extends State<DoctorSettingsTab> {
  final _pinFormKey = GlobalKey<FormState>();
  final _currentPinController = TextEditingController();
  final _newPinController = TextEditingController();
  final _confirmPinController = TextEditingController();

  bool _isUpdating = false;

  @override
  void dispose() {
    _currentPinController.dispose();
    _newPinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  void _updatePin() async {
    if (!_pinFormKey.currentState!.validate()) return;
    
    setState(() => _isUpdating = true);
    final db = DatabaseHelper.instance;
    
    // Authenticate current PIN
    final currentPin = _currentPinController.text.trim();
    final verifiedUser = await db.authenticateDoctorPin(currentPin);

    if (verifiedUser == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Current PIN is incorrect.'), backgroundColor: Color(0xFFE74C3C)),
        );
      }
      setState(() => _isUpdating = false);
      return;
    }

    // Update PIN in DB
    final newPin = _newPinController.text.trim();
    await db.updateDoctorPin(newPin);

    _currentPinController.clear();
    _newPinController.clear();
    _confirmPinController.clear();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Doctor PIN updated successfully!'), backgroundColor: Color(0xFF2ECC71)),
      );
    }
    setState(() => _isUpdating = false);
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppStateNotifier>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: const CustomAppBar(
        title: 'Doctor Settings',
        leading: Icon(Icons.settings_outlined, color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // Profile Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0A1628).withOpacity(0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: const Color(0xFFC9A84C).withOpacity(0.1), shape: BoxShape.circle),
                    child: const Icon(Icons.person, color: Color(0xFFC9A84C), size: 36),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dr. Al-Nazarat',
                        style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF0A1628)),
                      ),
                      Text(
                        'Role: Professional Doctor',
                        style: GoogleFonts.poppins(fontSize: 12, color: const Color(0xFF6B7280)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // PIN Form
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0A1628).withOpacity(0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Form(
                key: _pinFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CHANGE DOCTOR PIN',
                      style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF0A1628), letterSpacing: 1.0),
                    ),
                    const SizedBox(height: 16),
                    
                    // Current PIN
                    TextFormField(
                      controller: _currentPinController,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      style: GoogleFonts.poppins(fontSize: 15),
                      decoration: InputDecoration(
                        labelText: 'Current 6-Digit PIN',
                        labelStyle: GoogleFonts.poppins(fontSize: 13),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().length != 6) return 'Please enter 6 digits';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // New PIN
                    TextFormField(
                      controller: _newPinController,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      style: GoogleFonts.poppins(fontSize: 15),
                      decoration: InputDecoration(
                        labelText: 'New 6-Digit PIN',
                        labelStyle: GoogleFonts.poppins(fontSize: 13),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().length != 6) return 'Please enter 6 digits';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Confirm PIN
                    TextFormField(
                      controller: _confirmPinController,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      style: GoogleFonts.poppins(fontSize: 15),
                      decoration: InputDecoration(
                        labelText: 'Confirm New 6-Digit PIN',
                        labelStyle: GoogleFonts.poppins(fontSize: 13),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().length != 6) return 'Please enter 6 digits';
                        if (val.trim() != _newPinController.text.trim()) return 'PINs do not match';
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),

                    CustomButton(
                      text: 'UPDATE PIN',
                      isLoading: _isUpdating,
                      onPressed: _updatePin,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Logout Action
            CustomButton(
              text: 'LOGOUT',
              isSecondary: true,
              onPressed: () {
                state.logout();
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
