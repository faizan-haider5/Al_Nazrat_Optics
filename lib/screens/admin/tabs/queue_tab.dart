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

class QueueTab extends StatefulWidget {
  const QueueTab({Key? key}) : super(key: key);

  @override
  State<QueueTab> createState() => _QueueTabState();
}

class _QueueTabState extends State<QueueTab> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  final List<String> _statuses = ['All', 'Waiting', 'With Doctor', 'With Admin', 'Done'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _statuses.length, vsync: this);
    _tabController.addListener(() {
      setState(() {});
    });
    
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim();
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppStateNotifier>(context);
    final allQueue = state.queueList;
    
    // Filter queue by search and tab status
    final filteredQueue = allQueue.where((item) {
      final matchesSearch = item['full_name'].toString().toLowerCase().contains(_searchQuery.toLowerCase()) ||
          item['phone'].toString().contains(_searchQuery);
      
      final activeStatus = _statuses[_tabController.index];
      final matchesStatus = activeStatus == 'All' || item['status'] == activeStatus;
      
      return matchesSearch && matchesStatus;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: CustomAppBar(
        title: 'Queue Management',
        leading: IconButton(
          icon: const Icon(Icons.menu, color: Colors.white),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              style: GoogleFonts.poppins(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Search patients by name or phone...',
                hintStyle: GoogleFonts.poppins(color: const Color(0xFF6B7280).withOpacity(0.6), fontSize: 13),
                prefixIcon: const Icon(Icons.search, color: Color(0xFF0A1628), size: 20),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 20, color: Color(0xFF6B7280)),
                        onPressed: () => _searchController.clear(),
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE5E7EB), width: 1.5),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE5E7EB), width: 1.5),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFC9A84C), width: 1.8),
                ),
              ),
            ),
          ),

          // Horizontal Status Tab Bar
          TabBar(
            controller: _tabController,
            isScrollable: true,
            indicatorColor: const Color(0xFFC9A84C),
            labelColor: const Color(0xFFC9A84C),
            unselectedLabelColor: const Color(0xFF6B7280),
            labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13),
            unselectedLabelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 13),
            tabs: _statuses.map((status) => Tab(text: status)).toList(),
          ),
          const SizedBox(height: 12),

          // Queue List View
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                await state.refreshQueue();
                await state.refreshDashboard();
              },
              child: filteredQueue.isEmpty
                  ? SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Container(
                        height: MediaQuery.of(context).size.height - 300,
                        alignment: Alignment.center,
                        child: EmptyStateView(
                          icon: Icons.confirmation_number_outlined,
                          title: 'No Patients Found',
                          subtitle: _searchQuery.isNotEmpty
                              ? 'No queue matches search query "$_searchQuery".'
                              : 'No patients match status "${_statuses[_tabController.index]}".',
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: filteredQueue.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = filteredQueue[index];
                        return _buildQueueCard(context, item, state);
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQueueCard(BuildContext context, Map<String, dynamic> item, AppStateNotifier state) {
    final status = item['status'] as String;
    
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
      onTap: () => _handleQueueTap(context, item, state),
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
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFC9A84C).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                item['token_number'].toString().split('-').last,
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFFC9A84C),
                  fontSize: 16,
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

  void _handleQueueTap(BuildContext context, Map<String, dynamic> item, AppStateNotifier state) async {
    final status = item['status'] as String;
    final visitId = item['id'] as int;

    if (status == 'With Admin') {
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
        
        state.startOrderWizard(visit, patient, rx);
        
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const FrameSelectionScreen()),
        );
      }
    } else {
      _showPatientDetailSheet(context, item);
    }
  }

  void _showPatientDetailSheet(BuildContext context, Map<String, dynamic> item) {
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
