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
import '../../widgets/empty_state_view.dart';
import 'lens_selection_screen.dart';

class FrameSelectionScreen extends StatefulWidget {
  const FrameSelectionScreen({Key? key}) : super(key: key);

  @override
  State<FrameSelectionScreen> createState() => _FrameSelectionScreenState();
}

class _FrameSelectionScreenState extends State<FrameSelectionScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _activeFilter = 'All'; // All, Rimless, Half-rim, Full-rim, Kids, Sports
  String _sortBy = 'Brand A-Z'; // Price Low->High, Brand A-Z, Newest
  List<Frame> _frames = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadFrames();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _loadFrames() async {
    setState(() => _isLoading = true);
    final db = DatabaseHelper.instance;
    final list = await db.getAllFrames();
    setState(() {
      _frames = list;
      _isLoading = false;
    });
  }

  List<Frame> _getFilteredFrames() {
    var list = _frames.where((f) {
      final matchesSearch = f.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          f.brand.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (f.model != null && f.model!.toLowerCase().contains(_searchQuery.toLowerCase()));
      
      final matchesFilter = _activeFilter == 'All' || f.shape == _activeFilter;
      return matchesSearch && matchesFilter;
    }).toList();

    // Sort options
    if (_sortBy == 'Price Low->High') {
      list.sort((a, b) => a.price.compareTo(b.price));
    } else if (_sortBy == 'Brand A-Z') {
      list.sort((a, b) => a.brand.compareTo(b.brand));
    } else if (_sortBy == 'Newest') {
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    return list;
  }

  void _showAddFrameSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return AddFrameBottomSheet(
          onSaved: () {
            _loadFrames();
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppStateNotifier>(context);
    final rx = state.activePrescription;
    final patient = state.activePatient;
    
    final filteredFrames = _getFilteredFrames();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: const CustomAppBar(title: 'Select Frame'),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddFrameSheet,
        backgroundColor: const Color(0xFFC9A84C),
        child: const Icon(Icons.add, color: Color(0xFF0A1628)),
      ),
      body: Column(
        children: [
          // Top prescription summary card
          if (patient != null && rx != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF0A1628),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.person, color: Color(0xFFC9A84C), size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Patient: ${patient.fullName}',
                            style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Rx OD: SPH ${rx.rightSph != null ? rx.rightSph!.toStringAsFixed(2) : "0.00"} | OS: SPH ${rx.leftSph != null ? rx.leftSph!.toStringAsFixed(2) : "0.00"}',
                            style: GoogleFonts.poppins(color: Colors.white70, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: TextField(
              controller: _searchController,
              style: GoogleFonts.poppins(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Search frames by name or brand...',
                hintStyle: GoogleFonts.poppins(color: const Color(0xFF6B7280).withOpacity(0.5), fontSize: 13),
                prefixIcon: const Icon(Icons.search, size: 18),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Filters selector row
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              physics: const BouncingScrollPhysics(),
              children: ['All', 'Rimless', 'Half-rim', 'Full-rim', 'Kids', 'Sports'].map((filter) {
                final isSelected = _activeFilter == filter;
                return GestureDetector(
                  onTap: () => setState(() => _activeFilter = filter),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFFC9A84C) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? Colors.transparent : const Color(0xFFE5E7EB),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      filter,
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
          const SizedBox(height: 12),

          // Sort Row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${filteredFrames.length} items found',
                  style: GoogleFonts.poppins(fontSize: 12, color: const Color(0xFF6B7280), fontWeight: FontWeight.w500),
                ),
                DropdownButton<String>(
                  value: _sortBy,
                  icon: const Icon(Icons.keyboard_arrow_down, size: 16, color: Color(0xFF6B7280)),
                  elevation: 8,
                  style: GoogleFonts.poppins(fontSize: 12, color: const Color(0xFF6B7280), fontWeight: FontWeight.bold),
                  underline: Container(),
                  onChanged: (String? value) {
                    if (value != null) {
                      setState(() {
                        _sortBy = value;
                      });
                    }
                  },
                  items: ['Brand A-Z', 'Price Low->High', 'Newest'].map<DropdownMenuItem<String>>((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          // Main catalog grid
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFFC9A84C)))
                : filteredFrames.isEmpty
                    ? const EmptyStateView(
                        icon: Icons.visibility_outlined,
                        title: 'No Frames in Stock',
                        subtitle: 'Use the "+" button to add frames to inventory.',
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: 0.8,
                        ),
                        itemCount: filteredFrames.length,
                        itemBuilder: (context, index) {
                          final f = filteredFrames[index];
                          final isSelected = state.selectedFrame?.id == f.id;
                          return _buildFrameCard(f, isSelected, state);
                        },
                      ),
          ),

          // Sticky bottom summary bar
          if (state.selectedFrame != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Selected Frame',
                            style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF6B7280)),
                          ),
                          Text(
                            '${state.selectedFrame!.brand} - ${state.selectedFrame!.name}',
                            style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF0A1628)),
                          ),
                        ],
                      ),
                      Text(
                        'PKR ${NumberFormat('#,###').format(state.framePrice)}',
                        style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFFC9A84C)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  CustomButton(
                    text: 'CONTINUE TO LENS SELECTION →',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const LensSelectionScreen()),
                      );
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFrameCard(Frame f, bool isSelected, AppStateNotifier state) {
    Color stockColor = const Color(0xFF2ECC71);
    if (f.stockQty == 0) {
      stockColor = const Color(0xFFE74C3C);
    } else if (f.stockQty <= 2) {
      stockColor = const Color(0xFFF39C12);
    }

    return GestureDetector(
      onTap: () {
        if (f.stockQty > 0) {
          state.selectFrame(f);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Item out of stock!'), backgroundColor: Color(0xFFE74C3C)),
          );
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xFFC9A84C) : Colors.transparent,
            width: 2.5,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected 
                  ? const Color(0xFFC9A84C).withOpacity(0.15) 
                  : const Color(0xFF0A1628).withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Frame Icon Image placeholder
              Expanded(
                child: Container(
                  color: const Color(0xFFF5F6FA),
                  width: double.infinity,
                  child: Center(
                    child: Icon(
                      Icons.visibility_outlined,
                      color: isSelected ? const Color(0xFFC9A84C) : const Color(0xFF6B7280).withOpacity(0.5),
                      size: 40,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      f.brand,
                      style: GoogleFonts.poppins(fontSize: 10, color: const Color(0xFF6B7280), fontWeight: FontWeight.bold),
                    ),
                    Text(
                      f.name,
                      style: GoogleFonts.poppins(fontSize: 13, color: const Color(0xFF1A1A2E), fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'PKR ${NumberFormat('#,###').format(f.price)}',
                          style: GoogleFonts.poppins(fontSize: 12, color: const Color(0xFFC9A84C), fontWeight: FontWeight.bold),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: stockColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            f.stockQty == 0 ? 'Out' : '${f.stockQty} left',
                            style: GoogleFonts.poppins(fontSize: 8, color: stockColor, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Add Frame Bottom Sheet
class AddFrameBottomSheet extends StatefulWidget {
  final VoidCallback onSaved;

  const AddFrameBottomSheet({Key? key, required this.onSaved}) : super(key: key);

  @override
  State<AddFrameBottomSheet> createState() => _AddFrameBottomSheetState();
}

class _AddFrameBottomSheetState extends State<AddFrameBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _colorController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();
  final _notesController = TextEditingController();

  String _shape = 'Full-rim'; // Rimless, Half-rim, Full-rim, Kids, Sports
  String _material = 'Acetate'; // Metal, Acetate, TR90, Titanium, Wood
  String _genderTarget = 'Unisex'; // Men, Women, Unisex, Kids

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    _colorController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _saveFrame() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      final db = DatabaseHelper.instance;
      final f = Frame(
        name: _nameController.text.trim(),
        brand: _brandController.text.trim(),
        model: _modelController.text.trim().isNotEmpty ? _modelController.text.trim() : null,
        shape: _shape,
        color: _colorController.text.trim().isNotEmpty ? _colorController.text.trim() : null,
        material: _material,
        genderTarget: _genderTarget,
        price: double.parse(_priceController.text.trim()),
        stockQty: int.parse(_stockController.text.trim()),
        notes: _notesController.text.trim().isNotEmpty ? _notesController.text.trim() : null,
        createdAt: DateTime.now(),
      );

      await db.insertFrame(f);
      widget.onSaved();
      
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Frame added to inventory!'), backgroundColor: Color(0xFF2ECC71)),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving frame: $e'), backgroundColor: const Color(0xFFE74C3C)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        top: 24,
        left: 24,
        right: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Add New Frame',
                    style: GoogleFonts.playfairDisplay(fontSize: 20, fontWeight: FontWeight.bold, color: const Color(0xFF0A1628)),
                  ),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                ],
              ),
              const SizedBox(height: 16),
              
              CustomTextField(
                controller: _nameController,
                label: 'Frame Name *',
                hint: 'e.g. Liteforce, Aviator Classic',
                validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _brandController,
                      label: 'Brand *',
                      hint: 'e.g. Ray-Ban, Oakley',
                      validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: CustomTextField(
                      controller: _modelController,
                      label: 'Model Number',
                      hint: 'e.g. RB3025',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Shape Dropdown
              DropdownButtonFormField<String>(
                value: _shape,
                decoration: const InputDecoration(labelText: 'Frame Shape *'),
                onChanged: (val) => setState(() => _shape = val!),
                items: ['Rimless', 'Half-rim', 'Full-rim', 'Kids', 'Sports'].map((val) {
                  return DropdownMenuItem(value: val, child: Text(val));
                }).toList(),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _colorController,
                      label: 'Color',
                      hint: 'e.g. Matte Black',
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Material Dropdown
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _material,
                      decoration: const InputDecoration(labelText: 'Material *'),
                      onChanged: (val) => setState(() => _material = val!),
                      items: ['Metal', 'Acetate', 'TR90', 'Titanium', 'Wood'].map((val) {
                        return DropdownMenuItem(value: val, child: Text(val));
                      }).toList(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _priceController,
                      label: 'Price (PKR) *',
                      hint: 'e.g. 8500',
                      keyboardType: TextInputType.number,
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) return 'Required';
                        if (double.tryParse(val.trim()) == null) return 'Invalid';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: CustomTextField(
                      controller: _stockController,
                      label: 'Quantity *',
                      hint: 'e.g. 5',
                      keyboardType: TextInputType.number,
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) return 'Required';
                        if (int.tryParse(val.trim()) == null) return 'Invalid';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Gender Target Chips
              Text('Gender Target *', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(
                children: ['Men', 'Women', 'Unisex', 'Kids'].map((g) {
                  final isSelected = _genderTarget == g;
                  return GestureDetector(
                    onTap: () => setState(() => _genderTarget = g),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF0A1628) : const Color(0xFFF5F6FA),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        g,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          color: isSelected ? Colors.white : const Color(0xFF6B7280),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              CustomTextField(
                controller: _notesController,
                label: 'Notes',
                hint: 'Additional frame specifications...',
              ),
              const SizedBox(height: 24),

              CustomButton(
                text: 'SAVE FRAME',
                onPressed: _saveFrame,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
