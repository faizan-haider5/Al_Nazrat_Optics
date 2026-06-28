import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../data/database_helper.dart';
import '../../data/models.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/empty_state_view.dart';
import 'patient_registration_screen.dart';

class PatientHistoryScreen extends StatefulWidget {
  const PatientHistoryScreen({Key? key}) : super(key: key);

  @override
  State<PatientHistoryScreen> createState() => _PatientHistoryScreenState();
}

class _PatientHistoryScreenState extends State<PatientHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  List<Patient> _patients = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadPatients();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim();
      });
      _loadPatients();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _loadPatients() async {
    setState(() => _isLoading = true);
    final db = DatabaseHelper.instance;
    final list = await db.searchPatients(_searchQuery);
    setState(() {
      _patients = list;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: const CustomAppBar(title: 'Patient History'),
      body: Column(
        children: [
          // Search Input
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              style: GoogleFonts.poppins(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Search patients by name or phone...',
                hintStyle: GoogleFonts.poppins(color: const Color(0xFF6B7280).withOpacity(0.5), fontSize: 13),
                prefixIcon: const Icon(Icons.search, size: 18),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ),

          // Patients List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFFC9A84C)))
                : _patients.isEmpty
                    ? const EmptyStateView(
                        icon: Icons.people,
                        title: 'No Patients Found',
                        subtitle: 'No records exist in the local database matching the search.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _patients.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final p = _patients[index];
                          return _buildPatientTile(p);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildPatientTile(Patient p) {
    final dateStr = DateFormat('dd-MMM-yyyy').format(p.createdAt);

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PatientTimelineScreen(patient: p),
          ),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0A1628).withOpacity(0.04),
              blurRadius: 10,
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
              child: const Icon(Icons.person, color: Color(0xFFC9A84C), size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.fullName,
                    style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 15, color: const Color(0xFF1A1A2E)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Phone: ${p.phone} | ${p.gender} | ${p.age} yrs',
                    style: GoogleFonts.poppins(fontSize: 12, color: const Color(0xFF6B7280)),
                  ),
                  Text(
                    'Registered: $dateStr',
                    style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF6B7280)),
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
}

// Patient Timeline details view
class PatientTimelineScreen extends StatefulWidget {
  final Patient patient;

  const PatientTimelineScreen({Key? key, required this.patient}) : super(key: key);

  @override
  State<PatientTimelineScreen> createState() => _PatientTimelineScreenState();
}

class _PatientTimelineScreenState extends State<PatientTimelineScreen> {
  List<Map<String, dynamic>> _visits = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  void _loadHistory() async {
    setState(() => _isLoading = true);
    final db = DatabaseHelper.instance;
    final list = await db.getPatientVisitHistory(widget.patient.id!);
    setState(() {
      _visits = list;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: CustomAppBar(title: widget.patient.fullName),
      body: Column(
        children: [
          // Demographics Card
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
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
                  'Patient Demographics',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFF0A1628)),
                ),
                const SizedBox(height: 8),
                _buildDemoRow('Phone Number', widget.patient.phone),
                _buildDemoRow('Age / Gender', '${widget.patient.age} yrs / ${widget.patient.gender}'),
                _buildDemoRow('Registered On', DateFormat('dd-MMM-yyyy').format(widget.patient.createdAt)),
                if (widget.patient.address != null)
                  _buildDemoRow('Address', widget.patient.address!),
              ],
            ),
          ),

          // Visit timeline list
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _visits.isEmpty
                    ? const EmptyStateView(icon: Icons.history, title: 'No Visits Recorded', subtitle: 'This patient has no registered visits.')
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _visits.length,
                        itemBuilder: (context, index) {
                          final visit = _visits[index];
                          return _buildTimelineCard(visit);
                        },
                      ),
          ),

          // Book Follow-up Action
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: CustomButton(
              text: '📅 BOOK FOLLOW-UP VISIT',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PatientRegistrationScreen(
                      prefilledPatient: widget.patient,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDemoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: GoogleFonts.poppins(fontSize: 12, color: const Color(0xFF6B7280), fontWeight: FontWeight.w600)),
          ),
          Expanded(
            child: Text(value, style: GoogleFonts.poppins(fontSize: 12, color: const Color(0xFF1A1A2E), fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineCard(Map<String, dynamic> visit) {
    final date = DateTime.parse(visit['visit_date'] as String);
    final dateStr = DateFormat('dd-MMM-yyyy hh:mm a').format(date);
    
    final status = visit['status'] as String;
    
    // Status colors
    Color color = const Color(0xFF2ECC71);
    if (status == 'Waiting') {
      color = const Color(0xFFF39C12);
    } else if (status == 'With Doctor') {
      color = Colors.blue;
    } else if (status == 'With Admin') {
      color = const Color(0xFFC9A84C);
    }

    final double rightSph = visit['right_sph'] != null ? (visit['right_sph'] as num).toDouble() : 0.0;
    final double leftSph = visit['left_sph'] != null ? (visit['left_sph'] as num).toDouble() : 0.0;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      child: ExpansionTile(
        title: Text(
          'Token: ${visit['token_number']}',
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 14, color: const Color(0xFF0A1628)),
        ),
        subtitle: Text(
          '$dateStr • ${visit['visit_type']}',
          style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF6B7280)),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
          child: Text(status, style: GoogleFonts.poppins(fontSize: 9, color: color, fontWeight: FontWeight.bold)),
        ),
        childrenPadding: const EdgeInsets.all(16),
        expandedAlignment: Alignment.topLeft,
        children: [
          // Prescription specifications
          if (visit['rx_id'] != null) ...[
            Text('PRESCRIPTION DATA', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 11, color: const Color(0xFFC9A84C))),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('OD (Right Eye):', style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.bold)),
                      Text('SPH: ${rightSph.toStringAsFixed(2)} | CYL: ${visit['right_cyl'] != null ? (visit['right_cyl'] as num).toDouble().toStringAsFixed(2) : "0.00"}', style: GoogleFonts.poppins(fontSize: 11)),
                      Text('AXIS: ${visit['right_axis'] ?? 90}° | ADD: ${visit['right_add'] != null ? "+" + (visit['right_add'] as num).toDouble().toStringAsFixed(2) : "+0.00"}', style: GoogleFonts.poppins(fontSize: 11)),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('OS (Left Eye):', style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.bold)),
                      Text('SPH: ${leftSph.toStringAsFixed(2)} | CYL: ${visit['left_cyl'] != null ? (visit['left_cyl'] as num).toDouble().toStringAsFixed(2) : "0.00"}', style: GoogleFonts.poppins(fontSize: 11)),
                      Text('AXIS: ${visit['left_axis'] ?? 90}° | ADD: ${visit['left_add'] != null ? "+" + (visit['left_add'] as num).toDouble().toStringAsFixed(2) : "+0.00"}', style: GoogleFonts.poppins(fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Diagnosis: ${visit['diagnosis']}', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF0A1628))),
            if (visit['doctor_notes'] != null)
              Text('Doctor Notes: ${visit['doctor_notes']}', style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF6B7280))),
            const Divider(),
          ],

          // Order details
          if (visit['order_id'] != null) ...[
            const SizedBox(height: 6),
            Text('ORDER DETAIL & BILLING', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 11, color: const Color(0xFFC9A84C))),
            const SizedBox(height: 6),
            Text('Frame: ${visit['frame_brand'] ?? ""} ${visit['frame_name'] ?? ""}', style: GoogleFonts.poppins(fontSize: 12)),
            Text('Lens: ${visit['lens_type']} (${visit['lens_material']})', style: GoogleFonts.poppins(fontSize: 12)),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Total: PKR ${NumberFormat('#,###').format(visit['total_amount'])}', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold)),
                Text('Bal Due: PKR ${NumberFormat('#,###').format(visit['balance_due'])}', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFFE74C3C))),
              ],
            ),
            Text('Order Status: ${visit['order_status']}', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF0A1628))),
          ] else ...[
            Text('No billing order finalized for this visit.', style: GoogleFonts.poppins(fontSize: 12, color: const Color(0xFF6B7280))),
          ],
        ],
      ),
    );
  }
}
