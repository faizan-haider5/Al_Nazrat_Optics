import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../data/database_helper.dart';
import '../../../data/models.dart';
import '../../../providers/app_state.dart';
import '../../../widgets/custom_app_bar.dart';
import '../../../widgets/empty_state_view.dart';
import '../frame_selection_screen.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({Key? key}) : super(key: key);

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  late Timer _timer;
  String _timeString = '';
  String _dateString = '';

  @override
  void initState() {
    super.initState();
    _updateTime();
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer t) => _updateTime());
    
    // Refresh queue and metrics when opening home
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = Provider.of<AppStateNotifier>(context, listen: false);
      state.refreshQueue();
      state.refreshDashboard();
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _updateTime() {
    final DateTime now = DateTime.now();
    final String formattedTime = DateFormat('hh:mm:ss a').format(now);
    final String formattedDate = DateFormat('dd-MMM-yyyy').format(now);
    if (mounted) {
      setState(() {
        _timeString = formattedTime;
        _dateString = formattedDate;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppStateNotifier>(context);
    final metrics = state.dashboardMetrics;
    final queue = state.queueList;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: CustomAppBar(
        title: 'النظرات',
        isArabicTitle: true,
        isGoldGradient: true,
        leading: IconButton(
          icon: const Icon(Icons.menu, color: Color(0xFF0A1628)),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
        actions: [
          // Live Date Time Display
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _timeString,
                    style: GoogleFonts.poppins(
                      color: const Color(0xFF0A1628),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    _dateString,
                    style: GoogleFonts.poppins(
                      color: const Color(0xFF0A1628),
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Notification Bell
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined, color: Color(0xFF0A1628)),
                onPressed: () {
                  // Opens Orders tab
                  state.refreshQueue();
                  state.refreshDashboard();
                },
              ),
              if (metrics['pending_orders'] > 0)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(color: Color(0xFFE74C3C), shape: BoxShape.circle),
                    child: Text(
                      '${metrics['pending_orders']}',
                      style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await state.refreshQueue();
          await state.refreshDashboard();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome Header
              Text(
                'Welcome, ${state.currentUser?.username ?? "Admin"}',
                style: GoogleFonts.playfairDisplay(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF0A1628),
                ),
              ),
              Text(
                'Al-Nazarat Optics Management Dashboard',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: const Color(0xFF6B7280),
                ),
              ),
              const SizedBox(height: 24),

              // Summary Cards horizontal scroll list
              SizedBox(
                height: 105,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  children: [
                    _buildSummaryCard(
                      icon: Icons.confirmation_number_outlined,
                      title: "Today's Tokens",
                      value: "${metrics['today_tokens']}",
                    ),
                    _buildSummaryCard(
                      icon: Icons.visibility_outlined,
                      title: 'Pending Orders',
                      value: "${metrics['pending_orders']}",
                    ),
                    _buildSummaryCard(
                      icon: Icons.monetization_on_outlined,
                      title: "Today's Revenue",
                      value: "PKR ${NumberFormat('#,###').format(metrics['today_revenue'])}",
                    ),
                    _buildSummaryCard(
                      icon: Icons.inventory_2_outlined,
                      title: 'Low Stock Items',
                      value: "${metrics['low_stock_items']}",
                      isWarning: metrics['low_stock_items'] > 0,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Today's Queue List Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Today's Patient Queue",
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0A1628),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      state.refreshQueue();
                    },
                    icon: const Icon(Icons.refresh, size: 16, color: Color(0xFFC9A84C)),
                    label: Text(
                      'Refresh',
                      style: GoogleFonts.poppins(color: const Color(0xFFC9A84C), fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Queue List
              if (queue.isEmpty)
                Container(
                  height: 200,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const EmptyStateView(
                    icon: Icons.visibility_outlined,
                    title: 'No Patients in Queue',
                    subtitle: 'Add patients from the bottom panel or grid.',
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: queue.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final item = queue[index];
                    return _buildQueueCard(item);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard({
    required IconData icon,
    required String title,
    required String value,
    bool isWarning = false,
  }) {
    return Container(
      width: 160,
      margin: const EdgeInsets.only(right: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border(
          left: BorderSide(
            color: isWarning ? const Color(0xFFE74C3C) : const Color(0xFFC9A84C),
            width: 4,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0A1628).withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(
                icon,
                color: isWarning ? const Color(0xFFE74C3C) : const Color(0xFF0A1628),
                size: 24,
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1A1A2E),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: const Color(0xFF6B7280),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQueueCard(Map<String, dynamic> item) {
    final status = item['status'] as String;
    
    // Status color mapping
    Color chipColor;
    Color textColor;
    if (status == 'Waiting') {
      chipColor = const Color(0xFFF39C12).withOpacity(0.15);
      textColor = const Color(0xFFF39C12);
    } else if (status == 'With Doctor') {
      chipColor = Colors.blue.withOpacity(0.15);
      textColor = Colors.blue;
    } else if (status == 'With Admin') {
      chipColor = const Color(0xFFC9A84C).withOpacity(0.15);
      textColor = const Color(0xFFC9A84C);
    } else {
      chipColor = const Color(0xFF2ECC71).withOpacity(0.15);
      textColor = const Color(0xFF2ECC71);
    }

    final date = DateTime.parse(item['visit_date'] as String);
    final timeStr = DateFormat('hh:mm a').format(date);

    return InkWell(
      onTap: () => _handleQueueTap(item),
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
            // Token Badge in Gold
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFC9A84C).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                item['token_number'].toString().split('-').last, // Display final number like "0041"
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFFC9A84C),
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(width: 16),

            // Patient Info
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
                  Row(
                    children: [
                      Text(
                        '${item['age']} yrs | ${item['gender']}',
                        style: GoogleFonts.poppins(
                          color: const Color(0xFF6B7280),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Icon(Icons.access_time, size: 12, color: Color(0xFF6B7280)),
                      const SizedBox(width: 4),
                      Text(
                        timeStr,
                        style: GoogleFonts.poppins(
                          color: const Color(0xFF6B7280),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Status Chip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: chipColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                status,
                style: GoogleFonts.poppins(
                  color: textColor,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleQueueTap(Map<String, dynamic> item) async {
    final status = item['status'] as String;
    final visitId = item['id'] as int;

    if (status == 'With Admin') {
      // Prompt user to select frames for this visit
      final db = DatabaseHelper.instance;
      final rx = await db.getPrescriptionByVisitId(visitId);
      final patient = await db.getPatientById(item['patient_id'] as int);
      
      if (rx != null && patient != null) {
        final visit = Visit(
          id: visitId,
          patientId: item['patient_id'] as int,
          tokenNumber: item['token_number'] as String,
          visitDate: DateTime.parse(item['visit_date'] as String),
          visitType: item['visit_type'] as String,
          status: status,
          notes: item['notes'] as String?,
          createdAt: DateTime.parse(item['created_at'] as String),
        );
        
        if (mounted) {
          final state = Provider.of<AppStateNotifier>(context, listen: false);
          state.startOrderWizard(visit, patient, rx);
          
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const FrameSelectionScreen()),
          );
        }
      }
    } else {
      // Just show patient visit summary
      _showPatientDetailSheet(item);
    }
  }

  void _showPatientDetailSheet(Map<String, dynamic> item) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (context) {
        final date = DateTime.parse(item['visit_date'] as String);
        final timeStr = DateFormat('hh:mm a').format(date);
        final dateStr = DateFormat('dd-MMM-yyyy').format(date);
        
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Patient Visit Card',
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0A1628),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  )
                ],
              ),
              const SizedBox(height: 16),
              _buildDetailRow('Token Number', item['token_number'], isGold: true),
              _buildDetailRow('Patient Name', item['full_name']),
              _buildDetailRow('Phone Number', item['phone']),
              _buildDetailRow('Age / Gender', '${item['age']} years / ${item['gender']}'),
              _buildDetailRow('Visit Date', '$dateStr at $timeStr'),
              _buildDetailRow('Visit Type', item['visit_type']),
              _buildDetailRow('Current Status', item['status']),
              if (item['notes'] != null && item['notes'].toString().isNotEmpty)
                _buildDetailRow('Complaint / Notes', item['notes']),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isGold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: const Color(0xFF6B7280),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.poppins(
                fontWeight: isGold ? FontWeight.bold : FontWeight.w500,
                fontSize: 14,
                color: isGold ? const Color(0xFFC9A84C) : const Color(0xFF1A1A2E),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
