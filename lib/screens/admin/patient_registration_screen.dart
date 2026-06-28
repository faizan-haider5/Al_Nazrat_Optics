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

class PatientRegistrationScreen extends StatefulWidget {
  final bool isTab;
  final Patient? prefilledPatient;

  const PatientRegistrationScreen({Key? key, this.isTab = false, this.prefilledPatient}) : super(key: key);

  @override
  State<PatientRegistrationScreen> createState() => _PatientRegistrationScreenState();
}

class _PatientRegistrationScreenState extends State<PatientRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();

  String _gender = 'Male'; // Male, Female
  String _visitType = 'New Patient'; // New Patient, Follow-up, Delivery Pickup
  String _previewToken = 'NZR-YYYY-XXXX';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadPreviewToken();
    if (widget.prefilledPatient != null) {
      _nameController.text = widget.prefilledPatient!.fullName;
      _ageController.text = widget.prefilledPatient!.age.toString();
      _phoneController.text = widget.prefilledPatient!.phone;
      _addressController.text = widget.prefilledPatient!.address ?? '';
      _gender = widget.prefilledPatient!.gender;
      _visitType = 'Follow-up';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _loadPreviewToken() async {
    final db = DatabaseHelper.instance;
    final token = await db.generateNextToken();
    setState(() {
      _previewToken = token;
    });
  }

  void _generateToken() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final db = DatabaseHelper.instance;
      final state = Provider.of<AppStateNotifier>(context, listen: false);

      // Create Patient
      final patient = Patient(
        fullName: _nameController.text.trim(),
        age: int.parse(_ageController.text.trim()),
        gender: _gender,
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim().isNotEmpty ? _addressController.text.trim() : null,
        createdAt: DateTime.now(),
      );

      final patientId = await db.insertPatient(patient);

      // Generate actual token number to prevent race conditions
      final tokenNumber = await db.generateNextToken();

      // Create Visit (Send to Doctor immediately, status = "Waiting" or "With Doctor")
      // The prompt says "Generate Token & Send to Doctor" and doctor's queue shows "waiting patients assigned to doctor"
      // So status should be "Waiting" (or "With Doctor")
      final visit = Visit(
        patientId: patientId,
        tokenNumber: tokenNumber,
        visitDate: DateTime.now(),
        visitType: _visitType,
        status: 'Waiting',
        notes: _notesController.text.trim().isNotEmpty ? _notesController.text.trim() : null,
        createdAt: DateTime.now(),
      );

      final visitId = await db.insertVisit(visit);
      final finalVisit = Visit(
        id: visitId,
        patientId: patientId,
        tokenNumber: tokenNumber,
        visitDate: visit.visitDate,
        visitType: visit.visitType,
        status: visit.status,
        notes: visit.notes,
        createdAt: visit.createdAt,
      );

      // Refresh global queue lists & metrics
      await state.refreshQueue();
      await state.refreshDashboard();

      // Clear Form Fields
      _nameController.clear();
      _ageController.clear();
      _phoneController.clear();
      _addressController.clear();
      _notesController.clear();
      setState(() {
        _gender = 'Male';
        _visitType = 'New Patient';
      });

      _loadPreviewToken();

      // Show Success Dialog
      if (mounted) {
        _showSuccessDialog(finalVisit, patient);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error generating token: $e'),
            backgroundColor: const Color(0xFFE74C3C),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // PDF Token Slip Generator Helper
  Future<pw.Document> _buildTokenSlipPdf(Visit visit, Patient patient) async {
    final pdf = pw.Document();
    final todayStr = DateFormat('dd-MMM-yyyy hh:mm a').format(visit.visitDate);

    // Load fonts
    final arabicFont = await PdfGoogleFonts.cairoBold();
    final regularFont = await PdfGoogleFonts.poppinsRegular();
    final boldFont = await PdfGoogleFonts.poppinsBold();

    pdf.addPage(
      pw.Page(
        pageFormat: const PdfPageFormat(80 * PdfPageFormat.mm, 150 * PdfPageFormat.mm, marginAll: 5 * PdfPageFormat.mm),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text(
                'النظرات',
                style: pw.TextStyle(font: arabicFont, fontSize: 24, color: PdfColor.fromHex('#0A1628')),
              ),
              pw.Text(
                'AL-NAZARAT OPTICS',
                style: pw.TextStyle(font: boldFont, fontSize: 10, color: PdfColor.fromHex('#C9A84C')),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                'Optics • Eyewear • Vision',
                style: pw.TextStyle(font: regularFont, fontSize: 7, color: PdfColor.fromHex('#6B7280')),
              ),
              pw.SizedBox(height: 8),
              pw.Divider(borderStyle: pw.BorderStyle.dashed),
              pw.SizedBox(height: 8),
              
              pw.Text(
                'TOKEN NUMBER',
                style: pw.TextStyle(font: boldFont, fontSize: 9, color: PdfColor.fromHex('#6B7280')),
              ),
              pw.SizedBox(height: 4),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#F5F6FA'),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Text(
                  visit.tokenNumber,
                  style: pw.TextStyle(font: boldFont, fontSize: 18, color: PdfColor.fromHex('#C9A84C')),
                ),
              ),
              pw.SizedBox(height: 12),
              
              pw.Align(
                alignment: pw.Alignment.centerLeft,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Patient: ${patient.fullName}', style: pw.TextStyle(font: boldFont, fontSize: 9)),
                    pw.SizedBox(height: 3),
                    pw.Text('Age/Gender: ${patient.age} yrs / ${patient.gender}', style: pw.TextStyle(font: regularFont, fontSize: 8)),
                    pw.SizedBox(height: 3),
                    pw.Text('Phone: ${patient.phone}', style: pw.TextStyle(font: regularFont, fontSize: 8)),
                    pw.SizedBox(height: 3),
                    pw.Text('Visit Type: ${visit.visitType}', style: pw.TextStyle(font: regularFont, fontSize: 8)),
                    pw.SizedBox(height: 3),
                    pw.Text('Time: $todayStr', style: pw.TextStyle(font: regularFont, fontSize: 8)),
                  ],
                ),
              ),
              
              pw.SizedBox(height: 12),
              pw.Divider(borderStyle: pw.BorderStyle.dashed),
              pw.SizedBox(height: 8),
              pw.Text(
                'Please wait to be called',
                style: pw.TextStyle(font: boldFont, fontSize: 9, color: PdfColor.fromHex('#0A1628')),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                'Thank you for visiting!',
                style: pw.TextStyle(font: regularFont, fontSize: 8, color: PdfColor.fromHex('#6B7280')),
              ),
            ],
          );
        },
      ),
    );
    return pdf;
  }

  void _printTokenSlip(Visit visit, Patient patient) async {
    final pdf = await _buildTokenSlipPdf(visit, patient);
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Token_${visit.tokenNumber}',
    );
  }

  void _shareTokenSlip(Visit visit, Patient patient) async {
    final pdf = await _buildTokenSlipPdf(visit, patient);
    final bytes = await pdf.save();
    final tempDir = await getTemporaryDirectory();
    final file = File('${tempDir.path}/Token_${visit.tokenNumber}.pdf');
    await file.writeAsBytes(bytes);
    
    await Share.shareXFiles(
      [XFile(file.path)],
      text: 'Token Slip - Al-Nazarat Optics\nPatient: ${patient.fullName}\nToken: ${visit.tokenNumber}',
    );
  }

  void _showSuccessDialog(Visit visit, Patient patient) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Success Badge Icon
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: Color(0xFF2ECC71),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check, color: Colors.white, size: 36),
                ),
                const SizedBox(height: 20),
                Text(
                  'Token Generated Successfully!',
                  style: GoogleFonts.playfairDisplay(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0A1628),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Patient sent to Doctor queue.',
                  style: GoogleFonts.poppins(color: const Color(0xFF6B7280), fontSize: 13),
                ),
                const SizedBox(height: 20),
                
                // Big Gold Token Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F6FA),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFC9A84C), width: 1.5),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'TOKEN NUMBER',
                        style: GoogleFonts.poppins(
                          color: const Color(0xFF6B7280),
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        visit.tokenNumber,
                        style: GoogleFonts.poppins(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFFC9A84C),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                
                // Share & Print Actions
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.share_outlined, color: Color(0xFF0A1628), size: 24),
                      onPressed: () => _shareTokenSlip(visit, patient),
                      tooltip: 'Share via WhatsApp',
                    ),
                    IconButton(
                      icon: const Icon(Icons.print_outlined, color: Color(0xFF0A1628), size: 24),
                      onPressed: () => _printTokenSlip(visit, patient),
                      tooltip: 'Print Token Slip',
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                
                // Done button
                CustomButton(
                  text: 'DONE',
                  onPressed: () {
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppStateNotifier>(context, listen: false);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: widget.isTab
          ? CustomAppBar(
              title: 'New Patient Registration',
              leading: IconButton(
                icon: const Icon(Icons.menu, color: Colors.white),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            )
          : const CustomAppBar(title: 'New Patient'),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Token Preview Card at Top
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'NEXT UP TOKEN',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: const Color(0xFF6B7280),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _previewToken,
                            style: GoogleFonts.poppins(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFFC9A84C),
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFC9A84C).withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.confirmation_num_outlined, color: Color(0xFFC9A84C), size: 28),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Form Container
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PATIENT INFORMATION',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: const Color(0xFF0A1628),
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Full Name
                      CustomTextField(
                        controller: _nameController,
                        label: 'Full Name *',
                        hint: 'Enter patient full name',
                        prefixIcon: Icons.person_outline,
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) return 'Full name is required';
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),

                      // Age & Gender Row
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 1,
                            child: CustomTextField(
                              controller: _ageController,
                              label: 'Age *',
                              hint: 'Age',
                              keyboardType: TextInputType.number,
                              prefixIcon: Icons.calendar_today_outlined,
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) return 'Required';
                                final parsed = int.tryParse(val.trim());
                                if (parsed == null || parsed <= 0) return 'Invalid';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Gender *',
                                  style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: const Color(0xFF0A1628),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  height: 48,
                                  width: double.infinity,
                                  child: SegmentedButton<String>(
                                    segments: const [
                                      ButtonSegment<String>(
                                        value: 'Male',
                                        label: Text('Male'),
                                        icon: Icon(Icons.male, size: 18),
                                      ),
                                      ButtonSegment<String>(
                                        value: 'Female',
                                        label: Text('Female'),
                                        icon: Icon(Icons.female, size: 18),
                                      ),
                                    ],
                                    selected: {_gender},
                                    onSelectionChanged: (Set<String> newSelection) {
                                      setState(() {
                                        _gender = newSelection.first;
                                      });
                                    },
                                    style: SegmentedButton.styleFrom(
                                      selectedBackgroundColor: const Color(0xFF0A1628),
                                      selectedForegroundColor: Colors.white,
                                      foregroundColor: const Color(0xFF6B7280),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Phone Number
                      CustomTextField(
                        controller: _phoneController,
                        label: 'Phone Number *',
                        hint: '03XXXXXXXXX',
                        keyboardType: TextInputType.phone,
                        prefixIcon: Icons.phone_outlined,
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) return 'Phone number is required';
                          // Validate Pakistani format: 03XXXXXXXXX (11 digits starting with 03)
                          final clean = val.trim();
                          final regExp = RegExp(r'^03\d{9}$');
                          if (!regExp.hasMatch(clean)) {
                            return 'Invalid Pakistani number (format: 03XXXXXXXXX)';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),

                      // Address (Optional)
                      CustomTextField(
                        controller: _addressController,
                        label: 'Address (Optional)',
                        hint: 'Enter address',
                        prefixIcon: Icons.location_on_outlined,
                      ),
                      const SizedBox(height: 20),

                      // Visit Type Selection
                      Text(
                        'Visit Type *',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: const Color(0xFF0A1628),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _buildVisitTypeChip('New Patient'),
                          const SizedBox(width: 8),
                          _buildVisitTypeChip('Follow-up'),
                          const SizedBox(width: 8),
                          _buildVisitTypeChip('Delivery Pickup'),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Chief Complaint / Notes
                      CustomTextField(
                        controller: _notesController,
                        label: 'Notes / Chief Complaint',
                        hint: 'Describe patient complaints...',
                        prefixIcon: Icons.edit_note_outlined,
                      ),
                      const SizedBox(height: 28),

                      // Action Button
                      CustomButton(
                        text: 'GENERATE TOKEN & SEND TO DOCTOR',
                        isLoading: _isLoading,
                        onPressed: _generateToken,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVisitTypeChip(String type) {
    final isSelected = _visitType == type;
    return GestureDetector(
      onTap: () {
        setState(() {
          _visitType = type;
        });
      },
      child: Chip(
        label: Text(
          type,
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? const Color(0xFF0A1628) : const Color(0xFF6B7280),
          ),
        ),
        backgroundColor: isSelected ? const Color(0xFFC9A84C).withOpacity(0.2) : const Color(0xFFF5F6FA),
        side: BorderSide(
          color: isSelected ? const Color(0xFFC9A84C) : Colors.transparent,
          width: 1.5,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}
