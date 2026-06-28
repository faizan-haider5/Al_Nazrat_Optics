import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../data/database_helper.dart';
import '../../data/models.dart';
import '../../providers/app_state.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import 'receipt_generation_screen.dart';

class LensSelectionScreen extends StatefulWidget {
  const LensSelectionScreen({Key? key}) : super(key: key);

  @override
  State<LensSelectionScreen> createState() => _LensSelectionScreenState();
}

class _LensSelectionScreenState extends State<LensSelectionScreen> {
  final _brandController = TextEditingController();
  final _priceController = TextEditingController();

  String _selectedType = 'Single Vision';
  String _selectedMaterial = 'CR-39';
  
  final List<String> _types = [
    'Single Vision', 'Bifocal', 'Progressive / Varifocal', 
    'Photochromic (Transitions)', 'Blue Cut', 'Anti-Glare', 'Reading Lens'
  ];

  final List<String> _materials = [
    'CR-39', 'Polycarbonate', 'Hi-Index 1.67', 'Hi-Index 1.74', 'Trivex'
  ];

  final List<String> _coatings = [
    'Anti-Reflection (AR)', 'UV400 Protection', 'Scratch Resistant', 
    'Hydrophobic', 'Blue Light Filter'
  ];

  final List<String> _selectedCoatings = [];
  List<Lens> _lensInventory = [];
  Lens? _selectedLensItem;

  @override
  void initState() {
    super.initState();
    _loadLensInventory();
    _priceController.addListener(() {
      final val = double.tryParse(_priceController.text.trim()) ?? 0.0;
      Provider.of<AppStateNotifier>(context, listen: false).updateLensPrice(val);
    });
  }

  @override
  void dispose() {
    _brandController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _loadLensInventory() async {
    final list = await DatabaseHelper.instance.getAllLenses();
    setState(() {
      _lensInventory = list;
    });
    _matchLensFromInventory();
  }

  // Pre-fill brand & price if matching type & material exist in database stock
  void _matchLensFromInventory() {
    final matches = _lensInventory.where((l) => l.type == _selectedType && l.material == _selectedMaterial).toList();
    if (matches.isNotEmpty) {
      final matchedLens = matches.first;
      setState(() {
        _selectedLensItem = matchedLens;
        _brandController.text = matchedLens.brand ?? '';
        _priceController.text = matchedLens.price.toInt().toString();
      });
      Provider.of<AppStateNotifier>(context, listen: false).selectLens(matchedLens);
    } else {
      setState(() {
        _selectedLensItem = null;
        _brandController.clear();
        _priceController.clear();
      });
    }
  }

  void _continueToInvoice() {
    final state = Provider.of<AppStateNotifier>(context, listen: false);

    // Save fields to wizard state
    double price = double.tryParse(_priceController.text.trim()) ?? 0.0;
    state.updateLensPrice(price);

    // If no matching stock item is selected, we can create a temporary mock/custom lens object
    if (_selectedLensItem == null) {
      final customLens = Lens(
        type: _selectedType,
        material: _selectedMaterial,
        brand: _brandController.text.trim().isNotEmpty ? _brandController.text.trim() : 'Custom',
        coating: _selectedCoatings.join(', '),
        price: price,
        stockQty: 0,
        createdAt: DateTime.now(),
      );
      state.selectLens(customLens);
    } else {
      // Create copy of selected lens item with custom/adjusted parameters
      final finalLens = Lens(
        id: _selectedLensItem!.id,
        type: _selectedType,
        material: _selectedMaterial,
        brand: _brandController.text.trim(),
        coating: _selectedCoatings.isEmpty ? _selectedLensItem!.coating : _selectedCoatings.join(', '),
        price: price,
        stockQty: _selectedLensItem!.stockQty,
        createdAt: _selectedLensItem!.createdAt,
      );
      state.selectLens(finalLens);
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ReceiptGenerationScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppStateNotifier>(context);
    final rx = state.activePrescription!;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: const CustomAppBar(title: 'Select Lenses'),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Prescriptions Card OD/OS
                  _buildPrescriptionPreviewCard(rx),
                  const SizedBox(height: 24),

                  // Lens Type Selector
                  Text(
                    'LENS TYPE *',
                    style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF0A1628), letterSpacing: 1.0),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 38,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      children: _types.map((type) {
                        final isSelected = _selectedType == type;
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedType = type;
                            });
                            _matchLensFromInventory();
                          },
                          child: Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFFC9A84C) : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: isSelected ? Colors.transparent : const Color(0xFFE5E7EB)),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              type,
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                color: isSelected ? const Color(0xFF0A1628) : const Color(0xFF6B7280),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Lens Material Selector
                  Text(
                    'LENS MATERIAL *',
                    style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF0A1628), letterSpacing: 1.0),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 38,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      children: _materials.map((mat) {
                        final isSelected = _selectedMaterial == mat;
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedMaterial = mat;
                            });
                            _matchLensFromInventory();
                          },
                          child: Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFFC9A84C) : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: isSelected ? Colors.transparent : const Color(0xFFE5E7EB)),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              mat,
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                color: isSelected ? const Color(0xFF0A1628) : const Color(0xFF6B7280),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Stock matched banner
                  if (_selectedLensItem != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      margin: const EdgeInsets.only(bottom: 24),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2ECC71).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF2ECC71), width: 1),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_outline, color: Color(0xFF2ECC71)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Matching item in stock: ${_selectedLensItem!.brand} (${_selectedLensItem!.stockQty} pairs available)',
                              style: GoogleFonts.poppins(color: const Color(0xFF0A1628), fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Lens Coating Checkboxes
                  Text(
                    'LENS COATINGS (MULTI-SELECT)',
                    style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF0A1628), letterSpacing: 1.0),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      children: _coatings.map((coating) {
                        bool isChecked = _selectedCoatings.contains(coating);
                        return CheckboxListTile(
                          title: Text(coating, style: GoogleFonts.poppins(fontSize: 13, color: const Color(0xFF1A1A2E))),
                          value: isChecked,
                          activeColor: const Color(0xFF0A1628),
                          checkColor: Colors.white,
                          dense: true,
                          controlAffinity: ListTileControlAffinity.leading,
                          contentPadding: EdgeInsets.zero,
                          onChanged: (bool? val) {
                            setState(() {
                              if (val == true) {
                                _selectedCoatings.add(coating);
                              } else {
                                _selectedCoatings.remove(coating);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Custom Brand & Price fields
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      children: [
                        CustomTextField(
                          controller: _brandController,
                          label: 'Lens Brand',
                          hint: 'e.g. Zeiss, Essilor, Custom',
                          prefixIcon: Icons.branding_watermark_outlined,
                        ),
                        const SizedBox(height: 20),
                        CustomTextField(
                          controller: _priceController,
                          label: 'Lens Price (PKR) *',
                          hint: 'e.g. 4500',
                          keyboardType: TextInputType.number,
                          prefixIcon: Icons.payments_outlined,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Sticky bottom checkout/wizard navigator
          Container(
            padding: const EdgeInsets.all(20),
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOTAL AMOUNT PREVIEW',
                      style: GoogleFonts.poppins(fontSize: 9, color: const Color(0xFF6B7280), fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'PKR ${NumberFormat('#,###').format(state.framePrice + (double.tryParse(_priceController.text) ?? 0.0))}',
                      style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFFC9A84C)),
                    ),
                  ],
                ),
                CustomButton(
                  text: 'CONTINUE TO INVOICE →',
                  width: 200,
                  onPressed: _continueToInvoice,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrescriptionPreviewCard(Prescription rx) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0A1628),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.visibility_outlined, color: Color(0xFFC9A84C), size: 20),
              const SizedBox(width: 8),
              Text(
                'Prescription Details',
                style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Right Eye (OD)', style: GoogleFonts.poppins(color: const Color(0xFFC9A84C), fontSize: 11, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text('SPH: ${rx.rightSph != null ? rx.rightSph!.toStringAsFixed(2) : "0.00"}', style: GoogleFonts.poppins(color: Colors.white, fontSize: 12)),
                    Text('CYL: ${rx.rightCyl != null ? rx.rightCyl!.toStringAsFixed(2) : "0.00"}', style: GoogleFonts.poppins(color: Colors.white, fontSize: 12)),
                    Text('AXIS: ${rx.rightAxis ?? "-"}°', style: GoogleFonts.poppins(color: Colors.white, fontSize: 12)),
                    Text('ADD: ${rx.rightAdd != null ? (rx.rightAdd! >= 0 ? "+" : "") + rx.rightAdd!.toStringAsFixed(2) : "-"}', style: GoogleFonts.poppins(color: Colors.white, fontSize: 12)),
                    Text('PD: ${rx.rightPd ?? "-"} mm', style: GoogleFonts.poppins(color: Colors.white, fontSize: 12)),
                  ],
                ),
              ),
              Container(width: 1, height: 100, color: Colors.white24),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Left Eye (OS)', style: GoogleFonts.poppins(color: const Color(0xFFC9A84C), fontSize: 11, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text('SPH: ${rx.leftSph != null ? rx.leftSph!.toStringAsFixed(2) : "0.00"}', style: GoogleFonts.poppins(color: Colors.white, fontSize: 12)),
                    Text('CYL: ${rx.leftCyl != null ? rx.leftCyl!.toStringAsFixed(2) : "0.00"}', style: GoogleFonts.poppins(color: Colors.white, fontSize: 12)),
                    Text('AXIS: ${rx.leftAxis ?? "-"}°', style: GoogleFonts.poppins(color: Colors.white, fontSize: 12)),
                    Text('ADD: ${rx.leftAdd != null ? (rx.leftAdd! >= 0 ? "+" : "") + rx.leftAdd!.toStringAsFixed(2) : "-"}', style: GoogleFonts.poppins(color: Colors.white, fontSize: 12)),
                    Text('PD: ${rx.leftPd ?? "-"} mm', style: GoogleFonts.poppins(color: Colors.white, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
