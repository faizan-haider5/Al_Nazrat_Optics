import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../data/database_helper.dart';
import '../../providers/app_state.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/empty_state_view.dart';

class OrdersManagementScreen extends StatefulWidget {
  const OrdersManagementScreen({Key? key}) : super(key: key);

  @override
  State<OrdersManagementScreen> createState() => _OrdersManagementScreenState();
}

class _OrdersManagementScreenState extends State<OrdersManagementScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<String> _statuses = ['All', 'PENDING', 'READY', 'DELIVERED', 'CANCELLED'];
  
  List<Map<String, dynamic>> _orders = [];
  bool _isLoading = false;

  // Bulk/Multi-select state
  bool _isMultiSelectMode = false;
  final Set<int> _selectedOrderIds = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _statuses.length, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _isMultiSelectMode = false;
        _selectedOrderIds.clear();
      });
    });
    _loadOrders();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _loadOrders() async {
    setState(() => _isLoading = true);
    final list = await DatabaseHelper.instance.getOrdersList();
    setState(() {
      _orders = list;
      _isLoading = false;
    });
  }

  List<Map<String, dynamic>> _getFilteredOrders() {
    final activeStatus = _statuses[_tabController.index];
    if (activeStatus == 'All') return _orders;
    return _orders.where((o) => o['status'] == activeStatus).toList();
  }

  void _updateSingleOrderStatus(int orderId, String status) async {
    await DatabaseHelper.instance.updateOrderStatus(orderId, status);
    _loadOrders();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order status updated to $status.'), backgroundColor: const Color(0xFF2ECC71)),
      );
    }
  }

  void _performBulkAction(String status) async {
    if (_selectedOrderIds.isEmpty) return;

    final db = DatabaseHelper.instance;
    await db.database.then((database) async {
      await database.transaction((txn) async {
        for (var id in _selectedOrderIds) {
          await txn.update(
            'orders',
            {'status': status},
            where: 'id = ?',
            whereArgs: [id],
          );
        }
      });
    });

    setState(() {
      _isMultiSelectMode = false;
      _selectedOrderIds.clear();
    });
    _loadOrders();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Bulk updated selected orders to $status.'), backgroundColor: const Color(0xFF2ECC71)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredOrders = _getFilteredOrders();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: CustomAppBar(
        title: _isMultiSelectMode ? '${_selectedOrderIds.length} Selected' : 'Orders Management',
        leading: _isMultiSelectMode
            ? IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => setState(() {
                  _isMultiSelectMode = false;
                  _selectedOrderIds.clear();
                }),
              )
            : null,
        actions: [
          if (!_isMultiSelectMode && filteredOrders.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.checklist_rtl_outlined, color: Colors.white),
              onPressed: () => setState(() => _isMultiSelectMode = true),
              tooltip: 'Enter multi-select mode',
            ),
        ],
      ),
      body: Column(
        children: [
          TabBar(
            controller: _tabController,
            isScrollable: true,
            indicatorColor: const Color(0xFFC9A84C),
            labelColor: const Color(0xFFC9A84C),
            unselectedLabelColor: const Color(0xFF6B7280),
            labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13),
            tabs: _statuses.map((s) => Tab(text: s)).toList(),
          ),
          const SizedBox(height: 12),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredOrders.isEmpty
                    ? const EmptyStateView(icon: Icons.receipt_long, title: 'No Orders Found', subtitle: 'No orders matches active status tab.')
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: filteredOrders.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final order = filteredOrders[index];
                          return _buildOrderCard(order);
                        },
                      ),
          ),

          // Sticky bottom panel in multi-select mode
          if (_isMultiSelectMode && _selectedOrderIds.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 16, offset: const Offset(0, -4)),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: CustomButton(
                      text: 'MARK READY',
                      isSecondary: true,
                      onPressed: () => _performBulkAction('READY'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: CustomButton(
                      text: 'DELIVER & PAY',
                      onPressed: () => _performBulkAction('DELIVERED'),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order) {
    final orderId = order['id'] as int;
    final status = order['status'] as String;
    final isSelected = _selectedOrderIds.contains(orderId);
    
    Color chipColor;
    Color textColor;
    if (status == 'PENDING') {
      chipColor = const Color(0xFFF39C12).withOpacity(0.15);
      textColor = const Color(0xFFF39C12);
    } else if (status == 'READY') {
      chipColor = const Color(0xFFC9A84C).withOpacity(0.15);
      textColor = const Color(0xFFC9A84C);
    } else if (status == 'DELIVERED') {
      chipColor = const Color(0xFF2ECC71).withOpacity(0.15);
      textColor = const Color(0xFF2ECC71);
    } else {
      chipColor = const Color(0xFFE74C3C).withOpacity(0.15);
      textColor = const Color(0xFFE74C3C);
    }

    final date = DateTime.parse(order['created_at'] as String);
    final dateStr = DateFormat('dd-MMM-yyyy').format(date);
    
    final balance = order['balance_due'] as double;
    final total = order['total_amount'] as double;

    return InkWell(
      onTap: () {
        if (_isMultiSelectMode) {
          setState(() {
            if (isSelected) {
              _selectedOrderIds.remove(orderId);
            } else {
              _selectedOrderIds.add(orderId);
            }
          });
        } else {
          _showOrderDetailsSheet(order);
        }
      },
      onLongPress: () {
        if (!_isMultiSelectMode) {
          setState(() {
            _isMultiSelectMode = true;
            _selectedOrderIds.add(orderId);
          });
        }
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xFFC9A84C) : Colors.transparent,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(color: const Color(0xFF0A1628).withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4)),
          ],
        ),
        child: Row(
          children: [
            if (_isMultiSelectMode) ...[
              Checkbox(
                value: isSelected,
                activeColor: const Color(0xFFC9A84C),
                onChanged: (val) {
                  setState(() {
                    if (val == true) {
                      _selectedOrderIds.add(orderId);
                    } else {
                      _selectedOrderIds.remove(orderId);
                    }
                  });
                },
              ),
              const SizedBox(width: 8),
            ],

            // Gold Token Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFC9A84C).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                order['token_number'].toString().split('-').last,
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: const Color(0xFFC9A84C), fontSize: 14),
              ),
            ),
            const SizedBox(width: 16),

            // Main Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order['full_name'],
                    style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 14, color: const Color(0xFF1A1A2E)),
                  ),
                  Text(
                    '${order['frame_brand'] ?? ""} ${order['frame_name'] ?? ""} | ${order['lens_type'] ?? ""}',
                    style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF6B7280)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        'Total: PKR ${NumberFormat('#,###').format(total)}',
                        style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF0A1628), fontWeight: FontWeight.bold),
                      ),
                      if (balance > 0) ...[
                        const SizedBox(width: 8),
                        Text(
                          'Bal: PKR ${NumberFormat('#,###').format(balance)}',
                          style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFFE74C3C), fontWeight: FontWeight.bold),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            // Status Chip
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: chipColor, borderRadius: BorderRadius.circular(20)),
                  child: Text(status, style: GoogleFonts.poppins(color: textColor, fontSize: 9, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 8),
                Text(dateStr, style: GoogleFonts.poppins(fontSize: 10, color: const Color(0xFF6B7280))),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showOrderDetailsSheet(Map<String, dynamic> order) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        final balance = order['balance_due'] as double;
        final orderId = order['id'] as int;

        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Order Details',
                    style: GoogleFonts.playfairDisplay(fontSize: 20, fontWeight: FontWeight.bold, color: const Color(0xFF0A1628)),
                  ),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                ],
              ),
              const SizedBox(height: 16),
              _buildDetailRow('Token Number', order['token_number']),
              _buildDetailRow('Patient Name', order['full_name']),
              _buildDetailRow('Phone Number', order['phone']),
              _buildDetailRow('Frame Specs', '${order['frame_brand'] ?? ""} ${order['frame_name'] ?? ""} (${order['frame_color'] ?? ""})'),
              _buildDetailRow('Lens Specs', '${order['lens_type'] ?? ""} (${order['lens_material'] ?? ""})'),
              if (order['lens_coating'] != null && order['lens_coating'].toString().isNotEmpty)
                _buildDetailRow('Coating List', order['lens_coating']),
              _buildDetailRow('Total Price', 'PKR ${NumberFormat('#,###').format(order['total_amount'])}'),
              _buildDetailRow('Advance Paid', 'PKR ${NumberFormat('#,###').format(order['advance_paid'])}'),
              _buildDetailRow('Balance Due', 'PKR ${NumberFormat('#,###').format(balance)}', isWarning: balance > 0),
              _buildDetailRow('Delivery Date', DateFormat('dd-MMM-yyyy').format(DateTime.parse(order['delivery_date'] as String))),
              if (order['notes'] != null && order['notes'].toString().isNotEmpty)
                _buildDetailRow('Order Notes', order['notes']),
              
              const SizedBox(height: 24),
              Text('CHANGE STATUS', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF0A1628))),
              const SizedBox(height: 12),
              
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton(
                    onPressed: () {
                      _updateSingleOrderStatus(orderId, 'READY');
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFC9A84C), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                    child: Text('READY', style: GoogleFonts.poppins(fontSize: 12, color: const Color(0xFF0A1628), fontWeight: FontWeight.bold)),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      _updateSingleOrderStatus(orderId, 'DELIVERED');
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2ECC71), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                    child: Text('DELIVERED & PAID', style: GoogleFonts.poppins(fontSize: 12, color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      _updateSingleOrderStatus(orderId, 'CANCELLED');
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE74C3C), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                    child: Text('CANCEL', style: GoogleFonts.poppins(fontSize: 12, color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isWarning = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13, color: const Color(0xFF6B7280)),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.poppins(
                fontWeight: isWarning ? FontWeight.bold : FontWeight.w500,
                fontSize: 14,
                color: isWarning ? const Color(0xFFE74C3C) : const Color(0xFF1A1A2E),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
