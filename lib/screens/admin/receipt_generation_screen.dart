import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import '../../data/database_helper.dart';
import '../../data/models.dart';
import '../../providers/app_state.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import 'dashboard_screen.dart';

class ReceiptGenerationScreen extends StatefulWidget {
  const ReceiptGenerationScreen({Key? key}) : super(key: key);

  @override
  State<ReceiptGenerationScreen> createState() => _ReceiptGenerationScreenState();
}

class _ReceiptGenerationScreenState extends State<ReceiptGenerationScreen> {
  final _extraChargesController = TextEditingController();
  final _advancePaidController = TextEditingController();
  final _notesController = TextEditingController();
  
  String _orderStatus = 'PENDING'; // PENDING, READY, DELIVERED, CANCELLED
  DateTime _deliveryDate = DateTime.now().add(const Duration(days: 2));
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final state = Provider.of<AppStateNotifier>(context, listen: false);
    _extraChargesController.text = state.extraCharges > 0 ? state.extraCharges.toInt().toString() : '0';
    _advancePaidController.text = state.advancePaid > 0 ? state.advancePaid.toInt().toString() : '0';
    _notesController.text = state.orderNotes;

    _extraChargesController.addListener(() {
      final val = double.tryParse(_extraChargesController.text.trim()) ?? 0.0;
      state.updateExtraCharges(val);
    });

    _advancePaidController.addListener(() {
      final val = double.tryParse(_advancePaidController.text.trim()) ?? 0.0;
      state.updateAdvancePaid(val);
    });

    _notesController.addListener(() {
      state.updateOrderNotes(_notesController.text.trim());
    });
  }

  @override
  void dispose() {
    _extraChargesController.dispose();
    _advancePaidController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _selectDeliveryDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _deliveryDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF0A1628),
              onPrimary: Colors.white,
              onSurface: Color(0xFF1A1A2E),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _deliveryDate) {
      setState(() {
        _deliveryDate = picked;
      });
      Provider.of<AppStateNotifier>(context, listen: false).updateDeliveryDate(picked);
    }
  }

  Future<pw.Document> _generatePdfReceipt(AppStateNotifier state) async {
    final pdf = pw.Document();
    
    // Config values
    final shopAr = state.settings['shop_name_ar'] ?? 'النظرات';
    final shopEn = state.settings['shop_name_en'] ?? 'Al-Nazarat Optics';
    final address = state.settings['shop_address'] ?? 'Shop Address';
    final phone = state.settings['shop_phone'] ?? 'Phone';
    final tagline = state.settings['shop_tagline'] ?? 'We Care For Your Vision';

    final rx = state.activePrescription!;
    final patient = state.activePatient!;
    final frame = state.selectedFrame!;
    final lens = state.selectedLens!;

    final dateStr = DateFormat('dd-MMM-yyyy').format(state.activeVisit!.visitDate);
    final delivStr = DateFormat('dd-MMM-yyyy').format(_deliveryDate);

    final arabicFont = await PdfGoogleFonts.cairoBold();
    final regularFont = await PdfGoogleFonts.poppinsRegular();
    final boldFont = await PdfGoogleFonts.poppinsBold();

    pdf.addPage(
      pw.Page(
        pageFormat: const PdfPageFormat(80 * PdfPageFormat.mm, 200 * PdfPageFormat.mm, marginAll: 4 * PdfPageFormat.mm),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text(
                shopAr,
                style: pw.TextStyle(font: arabicFont, fontSize: 22, color: PdfColor.fromHex('#0A1628')),
              ),
              pw.Text(
                shopEn,
                style: pw.TextStyle(font: boldFont, fontSize: 11, color: PdfColor.fromHex('#C9A84C')),
              ),
              pw.Text(
                '$address | $phone',
                style: pw.TextStyle(font: regularFont, fontSize: 7, color: PdfColor.fromHex('#6B7280')),
                textAlign: pw.TextAlign.center,
              ),
              pw.SizedBox(height: 6),
              pw.Text('====================================', style: pw.TextStyle(font: regularFont, fontSize: 8)),
              
              // Patient details
              pw.Align(
                alignment: pw.Alignment.centerLeft,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Token No:    ${state.activeVisit!.tokenNumber}', style: pw.TextStyle(font: boldFont, fontSize: 8)),
                    pw.Text('Date:        $dateStr', style: pw.TextStyle(font: regularFont, fontSize: 8)),
                    pw.Text('Patient:     ${patient.fullName} | Age: ${patient.age}', style: pw.TextStyle(font: regularFont, fontSize: 8)),
                  ],
                ),
              ),
              pw.Text('====================================', style: pw.TextStyle(font: regularFont, fontSize: 8)),
              
              // Prescription details
              pw.Align(
                alignment: pw.Alignment.centerLeft,
                child: pw.Text('PRESCRIPTION:', style: pw.TextStyle(font: boldFont, fontSize: 8)),
              ),
              pw.SizedBox(height: 3),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('       SPH      CYL     AXIS    ADD', style: pw.TextStyle(font: boldFont, fontSize: 7)),
                ],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('OD:   ${rx.rightSph != null ? (rx.rightSph! >= 0 ? '+' : '') + rx.rightSph!.toStringAsFixed(2) : '0.00'}    ${rx.rightCyl != null ? (rx.rightCyl! >= 0 ? '+' : '') + rx.rightCyl!.toStringAsFixed(2) : '0.00'}     ${rx.rightAxis ?? 90}      ${rx.rightAdd != null ? '+' + rx.rightAdd!.toStringAsFixed(2) : '+0.00'}', style: pw.TextStyle(font: regularFont, fontSize: 7)),
                ],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('OS:   ${rx.leftSph != null ? (rx.leftSph! >= 0 ? '+' : '') + rx.leftSph!.toStringAsFixed(2) : '0.00'}    ${rx.leftCyl != null ? (rx.leftCyl! >= 0 ? '+' : '') + rx.leftCyl!.toStringAsFixed(2) : '0.00'}     ${rx.leftAxis ?? 90}      ${rx.leftAdd != null ? '+' + rx.leftAdd!.toStringAsFixed(2) : '+0.00'}', style: pw.TextStyle(font: regularFont, fontSize: 7)),
                ],
              ),
              pw.Text('====================================', style: pw.TextStyle(font: regularFont, fontSize: 8)),
              
              // Hardware details
              pw.Align(
                alignment: pw.Alignment.centerLeft,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Frame:   ${frame.brand} ${frame.name} ${frame.color ?? ""}', style: pw.TextStyle(font: regularFont, fontSize: 8)),
                    pw.Text('Lens:    ${lens.type} | ${lens.material}', style: pw.TextStyle(font: regularFont, fontSize: 8)),
                    if (state.settings['receipt_show_coatings'] == 'true' && lens.coating.isNotEmpty)
                      pw.Text('Coating: ${lens.coating}', style: pw.TextStyle(font: regularFont, fontSize: 7), maxLines: 2),
                  ],
                ),
              ),
              pw.Text('====================================', style: pw.TextStyle(font: regularFont, fontSize: 8)),
              
              // Financial details
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Frame Price:', style: pw.TextStyle(font: regularFont, fontSize: 8)),
                  pw.Text('PKR  ${NumberFormat('#,###').format(state.framePrice)}', style: pw.TextStyle(font: boldFont, fontSize: 8)),
                ],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Lens Price:', style: pw.TextStyle(font: regularFont, fontSize: 8)),
                  pw.Text('PKR  ${NumberFormat('#,###').format(state.lensPrice)}', style: pw.TextStyle(font: boldFont, fontSize: 8)),
                ],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Extra Charges:', style: pw.TextStyle(font: regularFont, fontSize: 8)),
                  pw.Text('PKR  ${NumberFormat('#,###').format(state.extraCharges)}', style: pw.TextStyle(font: boldFont, fontSize: 8)),
                ],
              ),
              pw.Text('------------------------------------', style: pw.TextStyle(font: regularFont, fontSize: 8)),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('TOTAL AMOUNT:', style: pw.TextStyle(font: boldFont, fontSize: 9)),
                  pw.Text('PKR  ${NumberFormat('#,###').format(state.totalAmount)}', style: pw.TextStyle(font: boldFont, fontSize: 9, color: PdfColor.fromHex('#C9A84C'))),
                ],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Advance Paid:', style: pw.TextStyle(font: regularFont, fontSize: 8)),
                  pw.Text('PKR  ${NumberFormat('#,###').format(state.advancePaid)}', style: pw.TextStyle(font: boldFont, fontSize: 8)),
                ],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('BALANCE DUE:', style: pw.TextStyle(font: boldFont, fontSize: 9)),
                  pw.Text('PKR  ${NumberFormat('#,###').format(state.balanceDue)}', style: pw.TextStyle(font: boldFont, fontSize: 9, color: PdfColor.fromHex('#E74C3C'))),
                ],
              ),
              pw.Text('====================================', style: pw.TextStyle(font: regularFont, fontSize: 8)),
              
              // Status & Delivery
              pw.Align(
                alignment: pw.Alignment.centerLeft,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Status:        $_orderStatus', style: pw.TextStyle(font: boldFont, fontSize: 8)),
                    pw.Text('Delivery Date: $delivStr', style: pw.TextStyle(font: boldFont, fontSize: 8)),
                  ],
                ),
              ),
              pw.Text('====================================', style: pw.TextStyle(font: regularFont, fontSize: 8)),
              
              // Tagline Footer
              pw.Text(
                'Thank you for visiting!',
                style: pw.TextStyle(font: boldFont, fontSize: 8),
              ),
              pw.Text(
                tagline,
                style: pw.TextStyle(font: arabicFont, fontSize: 9, color: PdfColor.fromHex('#0A1628')),
                textAlign: pw.TextAlign.center,
              ),
            ],
          );
        },
      ),
    );
    return pdf;
  }

  void _savePdfFile(AppStateNotifier state) async {
    setState(() => _isSaving = true);
    try {
      final pdf = await _generatePdfReceipt(state);
      final bytes = await pdf.save();
      final filename = 'Invoice_${state.activeVisit!.tokenNumber}.pdf';
      
      String destinationPath = '';
      if (Platform.isAndroid) {
        final dir = Directory('/storage/emulated/0/Download');
        if (await dir.exists()) {
          final file = File('${dir.path}/$filename');
          await file.writeAsBytes(bytes);
          destinationPath = file.path;
        } else {
          final docDir = await getApplicationDocumentsDirectory();
          final file = File('${docDir.path}/$filename');
          await file.writeAsBytes(bytes);
          destinationPath = file.path;
        }
      } else {
        final docDir = await getApplicationDocumentsDirectory();
        final file = File('${docDir.path}/$filename');
        await file.writeAsBytes(bytes);
        destinationPath = file.path;
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Receipt PDF saved to: $destinationPath'),
            backgroundColor: const Color(0xFF2ECC71),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save PDF: $e'), backgroundColor: const Color(0xFFE74C3C)),
        );
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }

  void _sharePdfReceipt(AppStateNotifier state) async {
    try {
      final pdf = await _generatePdfReceipt(state);
      final bytes = await pdf.save();
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/Invoice_${state.activeVisit!.tokenNumber}.pdf');
      await file.writeAsBytes(bytes);
      
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Invoice Receipt - Al-Nazarat Optics\nPatient: ${state.activePatient!.fullName}\nToken: ${state.activeVisit!.tokenNumber}',
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to share PDF: $e'), backgroundColor: const Color(0xFFE74C3C)),
      );
    }
  }

  void _submitOrder(AppStateNotifier state) async {
    setState(() => _isSaving = true);
    try {
      // Sets values in state, submits order, clears wizard
      // We pass settings updates manually or let provider handle it
      state.updateOrderNotes(_notesController.text.trim());
      state.updateDeliveryDate(_deliveryDate);
      
      // We need to commit the SQLite transaction
      // Let's create an Order model based on current wizard details
      final db = DatabaseHelper.instance;
      final order = Order(
        visitId: state.activeVisit!.id!,
        frameId: state.selectedFrame!.id!,
        lensId: state.selectedLens!.id, // Could be null for temp lenses, but database supports null lensId
        framePrice: state.framePrice,
        lensPrice: state.lensPrice,
        extraCharges: state.extraCharges,
        totalAmount: state.totalAmount,
        advancePaid: state.advancePaid,
        balanceDue: state.balanceDue,
        status: _orderStatus,
        deliveryDate: _deliveryDate,
        notes: state.orderNotes,
        createdAt: DateTime.now(),
      );

      await db.insertOrder(order);

      // Change status of the visit from "With Admin" to "Done"
      await db.updateVisitStatus(state.activeVisit!.id!, 'Done');

      // Refresh cache lists
      await state.refreshQueue();
      await state.refreshDashboard();

      // Reset
      state.clearWizard();

      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: const BoxDecoration(color: Color(0xFF2ECC71), shape: BoxShape.circle),
                    child: const Icon(Icons.check, color: Colors.white, size: 36),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Order Finalized!',
                    style: GoogleFonts.playfairDisplay(fontSize: 20, fontWeight: FontWeight.bold, color: const Color(0xFF0A1628)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'The invoice has been generated and stock levels updated successfully.',
                    style: GoogleFonts.poppins(fontSize: 13, color: const Color(0xFF6B7280)),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  CustomButton(
                    text: 'RETURN TO HOME',
                    onPressed: () {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(builder: (context) => const AdminDashboardScreen()),
                        (route) => false,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to finalize order: $e'), backgroundColor: const Color(0xFFE74C3C)),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppStateNotifier>(context);
    
    final patient = state.activePatient!;
    final rx = state.activePrescription!;
    final frame = state.selectedFrame!;
    final lens = state.selectedLens!;
    
    final dateStr = DateFormat('dd-MMM-yyyy').format(state.activeVisit!.visitDate);
    final deliveryStr = DateFormat('dd-MMM-yyyy').format(_deliveryDate);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: const CustomAppBar(title: 'Generate Receipt'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          children: [
            // Row Form Fields (Extra Charges, Advance, Delivery Date, Status)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ORDER SETTINGS',
                    style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF0A1628), letterSpacing: 1.0),
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(
                        child: CustomTextField(
                          controller: _extraChargesController,
                          label: 'Extra Charges',
                          hint: '0',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: CustomTextField(
                          controller: _advancePaidController,
                          label: 'Advance Paid',
                          hint: '0',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Date Selector Field
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Delivery Date',
                              style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14, color: const Color(0xFF0A1628)),
                            ),
                            const SizedBox(height: 8),
                            InkWell(
                              onTap: () => _selectDeliveryDate(context),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                decoration: BoxDecoration(
                                  border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
                                  borderRadius: BorderRadius.circular(10),
                                  color: Colors.white,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      deliveryStr,
                                      style: GoogleFonts.poppins(fontSize: 14, color: const Color(0xFF1A1A2E)),
                                    ),
                                    const Icon(Icons.calendar_today_outlined, size: 18, color: Color(0xFF6B7280)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Status dropdown
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Order Status',
                              style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14, color: const Color(0xFF0A1628)),
                            ),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              value: _orderStatus,
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onChanged: (val) => setState(() => _orderStatus = val!),
                              items: ['PENDING', 'READY', 'DELIVERED', 'CANCELLED'].map((val) {
                                return DropdownMenuItem(value: val, child: Text(val));
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  CustomTextField(
                    controller: _notesController,
                    label: 'Order Notes',
                    hint: 'Additional order descriptions...',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Receipt Text Monospace Preview Card
            Text(
              'RECEIPT INVOICE PREVIEW',
              style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF6B7280), letterSpacing: 1.0),
            ),
            const SizedBox(height: 8),
            
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0A1628).withOpacity(0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SelectableText(
                  _buildTextReceiptPreview(state, patient, rx, frame, lens, dateStr, deliveryStr),
                  style: GoogleFonts.courierPrime(
                    fontSize: 13,
                    color: const Color(0xFF1A1A2E),
                    height: 1.25,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Print / Share Floating Actions Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    icon: const Icon(Icons.file_download, color: Color(0xFF0A1628), size: 24),
                    onPressed: () => _savePdfFile(state),
                    tooltip: 'Save to Downloads',
                  ),
                  IconButton(
                    icon: const Icon(Icons.share_outlined, color: Color(0xFF0A1628), size: 24),
                    onPressed: () => _sharePdfReceipt(state),
                    tooltip: 'Share Receipt PDF',
                  ),
                  IconButton(
                    icon: const Icon(Icons.print_outlined, color: Color(0xFF0A1628), size: 24),
                    onPressed: () async {
                      final pdf = await _generatePdfReceipt(state);
                      await Printing.layoutPdf(onLayout: (format) async => pdf.save());
                    },
                    tooltip: 'Direct Print',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Submit Final Button
            CustomButton(
              text: 'SUBMIT ORDER & GENERATE INVOICE',
              isLoading: _isSaving,
              onPressed: () => _submitOrder(state),
            ),
          ],
        ),
      ),
    );
  }

  String _buildTextReceiptPreview(
    AppStateNotifier state,
    Patient patient,
    Prescription rx,
    Frame frame,
    Lens lens,
    String dateStr,
    String deliveryStr,
  ) {
    final tagline = state.settings['shop_tagline'] ?? 'We Care For Your Vision';
    final shopName = state.settings['shop_name_en'] ?? 'Al-Nazarat Optics';

    return '''
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
                 النظرات
            $shopName
      ${state.settings['shop_address'] ?? 'Shop Address'} | ${state.settings['shop_phone'] ?? 'Phone'}
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Token No:    ${state.activeVisit!.tokenNumber}
Date:        $dateStr
Patient:     ${patient.fullName} | Age: ${patient.age} | ${patient.gender}
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
PRESCRIPTION:
          SPH      CYL     AXIS    ADD
Right:   ${rx.rightSph != null ? (rx.rightSph! >= 0 ? '+' : '') + rx.rightSph!.toStringAsFixed(2) : '0.00'}    ${rx.rightCyl != null ? (rx.rightCyl! >= 0 ? '+' : '') + rx.rightCyl!.toStringAsFixed(2) : '0.00'}     ${rx.rightAxis ?? 90}      ${rx.rightAdd != null ? '+' + rx.rightAdd!.toStringAsFixed(2) : '+0.00'}
Left:    ${rx.leftSph != null ? (rx.leftSph! >= 0 ? '+' : '') + rx.leftSph!.toStringAsFixed(2) : '0.00'}    ${rx.leftCyl != null ? (rx.leftCyl! >= 0 ? '+' : '') + rx.leftCyl!.toStringAsFixed(2) : '0.00'}     ${rx.leftAxis ?? 90}      ${rx.leftAdd != null ? '+' + rx.leftAdd!.toStringAsFixed(2) : '+0.00'}
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Frame:   ${frame.brand} ${frame.name} ${frame.color ?? ""}
Lens:    ${lens.type} | ${lens.material}
Coating: ${lens.coating.isEmpty ? "None" : lens.coating}
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Frame Price:      PKR  ${_formatCurrency(state.framePrice)}
Lens Price:       PKR  ${_formatCurrency(state.lensPrice)}
Extra Charges:    PKR  ${_formatCurrency(state.extraCharges)}
────────────────────────────────────────
TOTAL:            PKR  ${_formatCurrency(state.totalAmount)}
Advance Paid:     PKR  ${_formatCurrency(state.advancePaid)}
BALANCE DUE:      PKR  ${_formatCurrency(state.balanceDue)}
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Status: [$_orderStatus]
Delivery Date: [$deliveryStr]
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
        Thank you for visiting!
          $tagline
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
''';
  }

  String _formatCurrency(double amount) {
    return NumberFormat('#,###').format(amount).padLeft(8);
  }
}
