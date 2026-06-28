import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:pdf/pdf.dart';
import 'package:sqflite/sqflite.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import '../../../data/database_helper.dart';
import '../../../widgets/custom_app_bar.dart';
import '../../../widgets/custom_button.dart';

class ReportsTab extends StatefulWidget {
  const ReportsTab({Key? key}) : super(key: key);

  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
  String _dateRange = 'This Week'; // Today, This Week, This Month

  // Stats
  double _totalRevenue = 0.0;
  int _totalPatientsCount = 0;
  int _totalOrdersCount = 0;
  double _avgOrderValue = 0.0;

  // Chart data
  List<Map<String, dynamic>> _dailyRevData = [];
  List<Map<String, dynamic>> _lensDistData = [];
  List<Map<String, dynamic>> _frameBrandData = [];

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadReportData();
  }

  void _loadReportData() async {
    setState(() => _isLoading = true);
    final db = DatabaseHelper.instance;

    // Fetch aggregate metrics
    final totalPatients = Sqflite.firstIntValue(await db.database.then((d) => d.rawQuery('SELECT COUNT(*) FROM patients'))) ?? 0;
    final totalOrders = Sqflite.firstIntValue(await db.database.then((d) => d.rawQuery('SELECT COUNT(*) FROM orders'))) ?? 0;
    
    final revenueResult = await db.database.then((d) => d.rawQuery('SELECT SUM(total_amount) as total FROM orders'));
    final double totalRevenue = revenueResult.first['total'] != null ? (revenueResult.first['total'] as num).toDouble() : 0.0;

    final double avgOrder = totalOrders > 0 ? (totalRevenue / totalOrders) : 0.0;

    // Fetch chart data from database helper
    final revData = await db.getDailyRevenueForPeriod(_dateRange);
    final lensData = await db.getLensTypesDistribution();
    final brandData = await db.getFrameBrandsSold();

    setState(() {
      _totalRevenue = totalRevenue;
      _totalPatientsCount = totalPatients;
      _totalOrdersCount = totalOrders;
      _avgOrderValue = avgOrder;
      _dailyRevData = revData;
      _lensDistData = lensData;
      _frameBrandData = brandData;
      _isLoading = false;
    });
  }

  // PDF Report Generator Helper
  Future<pw.Document> _buildReportPdf() async {
    final pdf = pw.Document();
    final todayStr = DateFormat('dd-MMM-yyyy hh:mm a').format(DateTime.now());

    final arabicFont = await PdfGoogleFonts.cairoBold();
    final regularFont = await PdfGoogleFonts.poppinsRegular();
    final boldFont = await PdfGoogleFonts.poppinsBold();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Padding(
            padding: const pw.EdgeInsets.all(20),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('النظرات', style: pw.TextStyle(font: arabicFont, fontSize: 32, color: PdfColor.fromHex('#0A1628'))),
                        pw.Text('AL-NAZARAT OPTICS', style: pw.TextStyle(font: boldFont, fontSize: 14, color: PdfColor.fromHex('#C9A84C'))),
                        pw.Text('Optics Management System', style: pw.TextStyle(font: regularFont, fontSize: 10, color: PdfColor.fromHex('#6B7280'))),
                      ],
                    ),
                    pw.Text('Date: $todayStr', style: pw.TextStyle(font: regularFont, fontSize: 10)),
                  ],
                ),
                pw.SizedBox(height: 12),
                pw.Divider(thickness: 2, color: PdfColor.fromHex('#0A1628')),
                pw.SizedBox(height: 24),
                
                pw.Text('MANAGEMENT SUMMARY REPORT', style: pw.TextStyle(font: boldFont, fontSize: 18, color: PdfColor.fromHex('#0A1628'))),
                pw.SizedBox(height: 16),

                // Metrics Table
                pw.TableHelper.fromTextArray(
                  context: context,
                  border: pw.TableBorder.all(color: PdfColor.fromHex('#E5E7EB')),
                  headerStyle: pw.TextStyle(font: boldFont, color: PdfColors.white),
                  headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#0A1628')),
                  cellStyle: pw.TextStyle(font: regularFont),
                  data: <List<String>>[
                    <String>['KPI Indicator', 'Value Details'],
                    <String>['Total Revenue', 'PKR ${NumberFormat('#,###').format(_totalRevenue)}'],
                    <String>['Total Registered Patients', '$_totalPatientsCount'],
                    <String>['Total Finalized Orders', '$_totalOrdersCount'],
                    <String>['Average Order Ticket Value', 'PKR ${NumberFormat('#,###').format(_avgOrderValue)}'],
                  ],
                ),
                pw.SizedBox(height: 36),

                pw.Text('LENS CATEGORIES DISTRIBUTION:', style: pw.TextStyle(font: boldFont, fontSize: 12, color: PdfColor.fromHex('#0A1628'))),
                pw.SizedBox(height: 8),
                pw.TableHelper.fromTextArray(
                  context: context,
                  border: pw.TableBorder.all(color: PdfColor.fromHex('#E5E7EB')),
                  headerStyle: pw.TextStyle(font: boldFont, color: PdfColors.white),
                  headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#C9A84C')),
                  cellStyle: pw.TextStyle(font: regularFont),
                  data: <List<String>>[
                    <String>['Lens Type / Model', 'Count Sold'],
                    ..._lensDistData.map((d) => <String>[d['type'].toString(), d['count'].toString()]).toList(),
                    if (_lensDistData.isEmpty) <String>['No data available', '0'],
                  ],
                ),
                pw.SizedBox(height: 36),

                pw.Text('FRAME BRANDS DISTRIBUTION:', style: pw.TextStyle(font: boldFont, fontSize: 12, color: PdfColor.fromHex('#0A1628'))),
                pw.SizedBox(height: 8),
                pw.TableHelper.fromTextArray(
                  context: context,
                  border: pw.TableBorder.all(color: PdfColor.fromHex('#E5E7EB')),
                  headerStyle: pw.TextStyle(font: boldFont, color: PdfColors.white),
                  headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#C9A84C')),
                  cellStyle: pw.TextStyle(font: regularFont),
                  data: <List<String>>[
                    <String>['Frame Brand', 'Count Sold'],
                    ..._frameBrandData.map((d) => <String>[d['brand'].toString(), d['count'].toString()]).toList(),
                    if (_frameBrandData.isEmpty) <String>['No data available', '0'],
                  ],
                ),
                
                pw.Spacer(),
                pw.Align(
                  alignment: pw.Alignment.center,
                  child: pw.Text('Report Generated Offline - Al-Nazarat Optics', style: pw.TextStyle(font: regularFont, fontSize: 9, color: PdfColor.fromHex('#6B7280'))),
                ),
              ],
            ),
          );
        },
      ),
    );
    return pdf;
  }

  void _exportReport() async {
    try {
      final pdf = await _buildReportPdf();
      final bytes = await pdf.save();
      final filename = 'Report_${DateFormat('yyyyMMdd').format(DateTime.now())}.pdf';

      String pathStr = '';
      if (Platform.isAndroid) {
        final dir = Directory('/storage/emulated/0/Download');
        if (await dir.exists()) {
          final file = File('${dir.path}/$filename');
          await file.writeAsBytes(bytes);
          pathStr = file.path;
        } else {
          final docDir = await getApplicationDocumentsDirectory();
          final file = File('${docDir.path}/$filename');
          await file.writeAsBytes(bytes);
          pathStr = file.path;
        }
      } else {
        final docDir = await getApplicationDocumentsDirectory();
        final file = File('${docDir.path}/$filename');
        await file.writeAsBytes(bytes);
        pathStr = file.path;
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Report PDF saved to Download: $pathStr'), backgroundColor: const Color(0xFF2ECC71)),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to export PDF: $e'), backgroundColor: const Color(0xFFE74C3C)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: CustomAppBar(
        title: 'Analytical Reports',
        leading: IconButton(
          icon: const Icon(Icons.menu, color: Colors.white),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Range Chips
                  _buildDateFilterRow(),
                  const SizedBox(height: 24),

                  // Metrics Cards grid
                  _buildStatsGrid(),
                  const SizedBox(height: 32),

                  // Chart 1: Daily Revenue (Bar Chart)
                  _buildDailyRevenueChart(),
                  const SizedBox(height: 24),

                  // Chart 2: Lens Types distribution (Pie Chart)
                  _buildLensDistributionChart(),
                  const SizedBox(height: 24),

                  // Export Button
                  CustomButton(
                    text: '📄 EXPORT MANAGEMENT REPORT (PDF)',
                    onPressed: _exportReport,
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  Widget _buildDateFilterRow() {
    return Row(
      children: ['Today', 'This Week', 'This Month'].map((range) {
        final isSelected = _dateRange == range;
        return GestureDetector(
          onTap: () {
            setState(() {
              _dateRange = range;
            });
            _loadReportData();
          },
          child: Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFF0A1628) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: isSelected ? Colors.transparent : const Color(0xFFE5E7EB)),
            ),
            child: Text(
              range,
              style: GoogleFonts.poppins(fontSize: 12, fontWeight: isSelected ? FontWeight.bold : FontWeight.w500, color: isSelected ? Colors.white : const Color(0xFF6B7280)),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildStatsGrid() {
    final revStr = NumberFormat('#,###').format(_totalRevenue);
    final avgStr = NumberFormat('#,###').format(_avgOrderValue);
    
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.35,
      children: [
        _buildStatCard('Total Revenue', 'PKR $revStr', Icons.monetization_on_outlined, const Color(0xFF2ECC71)),
        _buildStatCard('Total Patients', '$_totalPatientsCount', Icons.people_outline, const Color(0xFF0A1628)),
        _buildStatCard('Total Orders', '$_totalOrdersCount', Icons.shopping_bag_outlined, const Color(0xFFC9A84C)),
        _buildStatCard('Avg Ticket', 'PKR $avgStr', Icons.analytics_outlined, const Color(0xFFF39C12)),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Container(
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
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 28),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF1A1A2E)), maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(label, style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF6B7280))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDailyRevenueChart() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Daily Revenue Trend', style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF0A1628))),
          const SizedBox(height: 24),
          _dailyRevData.isEmpty
              ? const SizedBox(height: 150, child: Center(child: Text('No revenue data for selection')))
              : SizedBox(
                  height: 180,
                  child: BarChart(
                    BarChartData(
                      borderData: FlBorderData(show: false),
                      gridData: const FlGridData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              int index = value.toInt();
                              if (index >= 0 && index < _dailyRevData.length) {
                                String dateStr = _dailyRevData[index]['date'].toString();
                                // format YYYY-MM-DD -> DD/MM
                                List<String> parts = dateStr.split('-');
                                if (parts.length >= 3) {
                                  return SideTitleWidget(
                                    meta: meta,
                                    child: Text('${parts[2]}/${parts[1]}', style: GoogleFonts.poppins(fontSize: 9, color: const Color(0xFF6B7280))),
                                  );
                                }
                              }
                              return Container();
                            },
                          ),
                        ),
                      ),
                      barGroups: List.generate(_dailyRevData.length, (idx) {
                        double rev = (_dailyRevData[idx]['revenue'] as num).toDouble();
                        return BarChartGroupData(
                          x: idx,
                          barRods: [
                            BarChartRodData(
                              toY: rev,
                              color: const Color(0xFFC9A84C),
                              width: 14,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildLensDistributionChart() {
    List<Color> colors = [const Color(0xFF0A1628), const Color(0xFFC9A84C), const Color(0xFF2ECC71), const Color(0xFFF39C12), Colors.blue, Colors.purple, Colors.cyan];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Lens Types Sold', style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF0A1628))),
          const SizedBox(height: 24),
          _lensDistData.isEmpty
              ? const SizedBox(height: 150, child: Center(child: Text('No lenses data available')))
              : Row(
                  children: [
                    Expanded(
                      flex: 1,
                      child: SizedBox(
                        height: 140,
                        child: PieChart(
                          PieChartData(
                            sectionsSpace: 3,
                            centerSpaceRadius: 30,
                            sections: List.generate(_lensDistData.length, (index) {
                              final item = _lensDistData[index];
                              final count = (item['count'] as num).toDouble();
                              return PieChartSectionData(
                                color: colors[index % colors.length],
                                value: count,
                                title: count.toInt().toString(),
                                radius: 40,
                                titleStyle: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                              );
                            }),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 1,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: List.generate(_lensDistData.length, (index) {
                          final item = _lensDistData[index];
                          return Row(
                            children: [
                              Container(width: 10, height: 10, color: colors[index % colors.length]),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  item['type'].toString(),
                                  style: GoogleFonts.poppins(fontSize: 10, color: const Color(0xFF1A1A2E), fontWeight: FontWeight.w500),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          );
                        }),
                      ),
                    ),
                  ],
                ),
        ],
      ),
    );
  }
}
