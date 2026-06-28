import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../data/database_helper.dart';
import '../../../data/models.dart';
import '../../../widgets/custom_app_bar.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/empty_state_view.dart';
import '../frame_selection_screen.dart'; // Reuses AddFrameBottomSheet

class InventoryTab extends StatefulWidget {
  const InventoryTab({Key? key}) : super(key: key);

  @override
  State<InventoryTab> createState() => _InventoryTabState();
}

class _InventoryTabState extends State<InventoryTab> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  
  String _searchQuery = '';
  bool _isGridView = true;
  
  List<Frame> _frames = [];
  List<Lens> _lenses = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {});
    });
    
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim();
      });
    });

    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _loadData() async {
    setState(() => _isLoading = true);
    final db = DatabaseHelper.instance;
    final fList = await db.getAllFrames();
    final lList = await db.getAllLenses();
    setState(() {
      _frames = fList;
      _lenses = lList;
      _isLoading = false;
    });
  }

  List<Frame> _getFilteredFrames() {
    return _frames.where((f) {
      return f.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          f.brand.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (f.model != null && f.model!.toLowerCase().contains(_searchQuery.toLowerCase()));
    }).toList();
  }

  List<Lens> _getFilteredLenses() {
    return _lenses.where((l) {
      return l.type.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          l.material.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (l.brand != null && l.brand!.toLowerCase().contains(_searchQuery.toLowerCase()));
    }).toList();
  }

  void _showAddFrame() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => AddFrameBottomSheet(onSaved: _loadData),
    );
  }

  void _showEditFrame(Frame frame) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => EditFrameBottomSheet(frame: frame, onSaved: _loadData),
    );
  }

  void _showAddLens() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => AddLensBottomSheet(onSaved: _loadData),
    );
  }

  void _showEditLens(Lens lens) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => EditLensBottomSheet(lens: lens, onSaved: _loadData),
    );
  }

  void _confirmDelete(BuildContext context, String title, VoidCallback onDelete) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Confirm Deletion',
                style: GoogleFonts.playfairDisplay(fontSize: 20, fontWeight: FontWeight.bold, color: const Color(0xFF0A1628)),
              ),
              const SizedBox(height: 12),
              Text(
                'Are you sure you want to delete "$title"? This action cannot be undone.',
                style: GoogleFonts.poppins(fontSize: 14, color: const Color(0xFF6B7280)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('Cancel', style: GoogleFonts.poppins(color: const Color(0xFF6B7280), fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        onDelete();
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE74C3C),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text('Delete', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredFrames = _getFilteredFrames();
    final filteredLenses = _getFilteredLenses();

    // Calculate low stock metrics
    final lowFramesCount = _frames.where((f) => f.stockQty < 2).length;
    final lowLensesCount = _lenses.where((l) => l.stockQty < 2).length;
    final totalLowStock = lowFramesCount + lowLensesCount;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: CustomAppBar(
        title: 'Inventory Control',
        leading: IconButton(
          icon: const Icon(Icons.menu, color: Colors.white),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
        actions: [
          IconButton(
            icon: Icon(_isGridView ? Icons.list_alt_outlined : Icons.grid_view_outlined),
            onPressed: () => setState(() => _isGridView = !_isGridView),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _tabController.index == 0 ? _showAddFrame : _showAddLens,
        backgroundColor: const Color(0xFFC9A84C),
        child: const Icon(Icons.add, color: Color(0xFF0A1628)),
      ),
      body: Column(
        children: [
          // Low stock alert indicator banner
          if (totalLowStock > 0)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: const Color(0xFFE74C3C).withOpacity(0.15),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: Color(0xFFE74C3C), size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Low Stock Alert: $totalLowStock item(s) are critically low (stock < 2).',
                      style: GoogleFonts.poppins(color: const Color(0xFFE74C3C), fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),

          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              style: GoogleFonts.poppins(fontSize: 14),
              decoration: InputDecoration(
                hintText: _tabController.index == 0 ? 'Search frames...' : 'Search lenses...',
                hintStyle: GoogleFonts.poppins(color: const Color(0xFF6B7280).withOpacity(0.5), fontSize: 13),
                prefixIcon: const Icon(Icons.search, size: 18),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ),

          // Tab Bar Headers
          TabBar(
            controller: _tabController,
            indicatorColor: const Color(0xFFC9A84C),
            labelColor: const Color(0xFFC9A84C),
            unselectedLabelColor: const Color(0xFF6B7280),
            labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 14),
            tabs: const [
              Tab(text: 'Frames Stock'),
              Tab(text: 'Lenses Stock'),
            ],
          ),

          // Content List Tab Views
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // Frames list view
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : filteredFrames.isEmpty
                        ? const EmptyStateView(icon: Icons.visibility_outlined, title: 'No Frames', subtitle: 'Frames stock is empty.')
                        : _buildFramesContent(filteredFrames),
                
                // Lenses list view
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : filteredLenses.isEmpty
                        ? const EmptyStateView(icon: Icons.layers_outlined, title: 'No Lenses', subtitle: 'Lenses stock is empty.')
                        : _buildLensesContent(filteredLenses),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFramesContent(List<Frame> list) {
    if (_isGridView) {
      return GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 0.75,
        ),
        itemCount: list.length,
        itemBuilder: (context, index) {
          final f = list[index];
          return _buildSwipeFrameCard(f);
        },
      );
    } else {
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: list.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final f = list[index];
          return _buildSwipeFrameRow(f);
        },
      );
    }
  }

  Widget _buildLensesContent(List<Lens> list) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final l = list[index];
        return _buildSwipeLensRow(l);
      },
    );
  }

  // Swipeable Frame Card
  Widget _buildSwipeFrameCard(Frame f) {
    return Dismissible(
      key: Key('frame_${f.id}'),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          // Edit action on swipe left-to-right
          _showEditFrame(f);
          return false;
        } else {
          // Delete action on swipe right-to-left
          bool deleteConfirm = false;
          _confirmDelete(context, f.name, () async {
            await DatabaseHelper.instance.deleteFrame(f.id!);
            _loadData();
          });
          return false;
        }
      },
      background: _buildSwipeEditBackground(),
      secondaryBackground: _buildSwipeDeleteBackground(),
      child: Container(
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                color: const Color(0xFFF5F6FA),
                width: double.infinity,
                child: const Center(child: Icon(Icons.visibility_outlined, color: Color(0xFF6B7280), size: 36)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(f.brand, style: GoogleFonts.poppins(fontSize: 10, color: const Color(0xFF6B7280), fontWeight: FontWeight.bold)),
                  Text(f.name, style: GoogleFonts.poppins(fontSize: 13, color: const Color(0xFF1A1A2E), fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('PKR ${_formatNumber(f.price)}', style: GoogleFonts.poppins(fontSize: 12, color: const Color(0xFFC9A84C), fontWeight: FontWeight.bold)),
                      _buildStockBadge(f.stockQty),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSwipeFrameRow(Frame f) {
    return Dismissible(
      key: Key('frame_list_${f.id}'),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          _showEditFrame(f);
          return false;
        } else {
          _confirmDelete(context, f.name, () async {
            await DatabaseHelper.instance.deleteFrame(f.id!);
            _loadData();
          });
          return false;
        }
      },
      background: _buildSwipeEditBackground(),
      secondaryBackground: _buildSwipeDeleteBackground(),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            const Icon(Icons.visibility_outlined, size: 28, color: Color(0xFF6B7280)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${f.brand} - ${f.name}', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 14)),
                  Text('${f.shape} • ${f.material ?? ""} • ${f.color ?? ""}', style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF6B7280))),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('PKR ${_formatNumber(f.price)}', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFFC9A84C))),
                const SizedBox(height: 4),
                _buildStockBadge(f.stockQty),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSwipeLensRow(Lens l) {
    return Dismissible(
      key: Key('lens_list_${l.id}'),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          _showEditLens(l);
          return false;
        } else {
          _confirmDelete(context, l.type, () async {
            await DatabaseHelper.instance.deleteLens(l.id!);
            _loadData();
          });
          return false;
        }
      },
      background: _buildSwipeEditBackground(),
      secondaryBackground: _buildSwipeDeleteBackground(),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            const Icon(Icons.layers_outlined, size: 28, color: Color(0xFF6B7280)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${l.brand ?? "Custom"} - ${l.type}', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 14)),
                  Text('${l.material} • Power: ${l.powerRange ?? "-"}', style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF6B7280))),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('PKR ${_formatNumber(l.price)}', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFFC9A84C))),
                const SizedBox(height: 4),
                _buildStockBadge(l.stockQty),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSwipeEditBackground() {
    return Container(
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.only(left: 20),
      decoration: BoxDecoration(color: const Color(0xFF2ECC71), borderRadius: BorderRadius.circular(16)),
      child: const Icon(Icons.edit, color: Colors.white),
    );
  }

  Widget _buildSwipeDeleteBackground() {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 20),
      decoration: BoxDecoration(color: const Color(0xFFE74C3C), borderRadius: BorderRadius.circular(16)),
      child: const Icon(Icons.delete, color: Colors.white),
    );
  }

  Widget _buildStockBadge(int qty) {
    Color color = const Color(0xFF2ECC71);
    if (qty == 0) {
      color = const Color(0xFFE74C3C);
    } else if (qty <= 2) {
      color = const Color(0xFFF39C12);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
      child: Text(qty == 0 ? 'Out' : '$qty pairs', style: GoogleFonts.poppins(fontSize: 9, color: color, fontWeight: FontWeight.bold)),
    );
  }

  String _formatNumber(double val) {
    return NumberFormat('#,###').format(val);
  }
}

// Edit Frame Bottom Sheet
class EditFrameBottomSheet extends StatefulWidget {
  final Frame frame;
  final VoidCallback onSaved;

  const EditFrameBottomSheet({Key? key, required this.frame, required this.onSaved}) : super(key: key);

  @override
  State<EditFrameBottomSheet> createState() => _EditFrameBottomSheetState();
}

class _EditFrameBottomSheetState extends State<EditFrameBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _brandController;
  late TextEditingController _modelController;
  late TextEditingController _colorController;
  late TextEditingController _priceController;
  late TextEditingController _stockController;
  late TextEditingController _notesController;

  late String _shape;
  late String _material;
  late String _genderTarget;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.frame.name);
    _brandController = TextEditingController(text: widget.frame.brand);
    _modelController = TextEditingController(text: widget.frame.model);
    _colorController = TextEditingController(text: widget.frame.color);
    _priceController = TextEditingController(text: widget.frame.price.toInt().toString());
    _stockController = TextEditingController(text: widget.frame.stockQty.toString());
    _notesController = TextEditingController(text: widget.frame.notes);

    _shape = widget.frame.shape;
    _material = widget.frame.material ?? 'Acetate';
    _genderTarget = widget.frame.genderTarget;
  }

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
        id: widget.frame.id,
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
        createdAt: widget.frame.createdAt,
      );

      await db.updateFrame(f);
      widget.onSaved();
      
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Frame updated successfully!'), backgroundColor: Color(0xFF2ECC71)),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating frame: $e'), backgroundColor: const Color(0xFFE74C3C)),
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
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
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
                  Text('Edit Frame', style: GoogleFonts.playfairDisplay(fontSize: 20, fontWeight: FontWeight.bold, color: const Color(0xFF0A1628))),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                ],
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _nameController,
                label: 'Frame Name *',
                validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _brandController,
                      label: 'Brand *',
                      validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: CustomTextField(
                      controller: _modelController,
                      label: 'Model Number',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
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
                    ),
                  ),
                  const SizedBox(width: 16),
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
                      child: Text(g, style: GoogleFonts.poppins(fontSize: 12, fontWeight: isSelected ? FontWeight.bold : FontWeight.w500, color: isSelected ? Colors.white : const Color(0xFF6B7280))),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _notesController,
                label: 'Notes',
              ),
              const SizedBox(height: 24),
              CustomButton(
                text: 'UPDATE FRAME',
                onPressed: _saveFrame,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Add Lens Bottom Sheet
class AddLensBottomSheet extends StatefulWidget {
  final VoidCallback onSaved;

  const AddLensBottomSheet({Key? key, required this.onSaved}) : super(key: key);

  @override
  State<AddLensBottomSheet> createState() => _AddLensBottomSheetState();
}

class _AddLensBottomSheetState extends State<AddLensBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _brandController = TextEditingController();
  final _powerController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();
  final _notesController = TextEditingController();

  String _type = 'Single Vision';
  String _material = 'CR-39';
  final List<String> _coatings = [];

  final List<String> _allCoatings = ['AR', 'UV400', 'Scratch Resistant', 'Hydrophobic', 'Blue Light Filter'];

  @override
  void dispose() {
    _brandController.dispose();
    _powerController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _saveLens() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      final db = DatabaseHelper.instance;
      final lens = Lens(
        type: _type,
        material: _material,
        brand: _brandController.text.trim().isNotEmpty ? _brandController.text.trim() : null,
        coating: _coatings.join(', '),
        powerRange: _powerController.text.trim().isNotEmpty ? _powerController.text.trim() : null,
        price: double.parse(_priceController.text.trim()),
        stockQty: int.parse(_stockController.text.trim()),
        notes: _notesController.text.trim().isNotEmpty ? _notesController.text.trim() : null,
        createdAt: DateTime.now(),
      );

      await db.insertLens(lens);
      widget.onSaved();

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lens added to inventory!'), backgroundColor: Color(0xFF2ECC71)),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error adding lens: $e'), backgroundColor: const Color(0xFFE74C3C)),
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
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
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
                  Text('Add New Lens', style: GoogleFonts.playfairDisplay(fontSize: 20, fontWeight: FontWeight.bold, color: const Color(0xFF0A1628))),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                ],
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                value: _type,
                decoration: const InputDecoration(labelText: 'Lens Type *'),
                onChanged: (val) => setState(() => _type = val!),
                items: ['Single Vision', 'Bifocal', 'Progressive / Varifocal', 'Photochromic (Transitions)', 'Blue Cut', 'Anti-Glare', 'Reading Lens'].map((val) {
                  return DropdownMenuItem(value: val, child: Text(val));
                }).toList(),
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                value: _material,
                decoration: const InputDecoration(labelText: 'Material *'),
                onChanged: (val) => setState(() => _material = val!),
                items: ['CR-39', 'Polycarbonate', 'Hi-Index 1.67', 'Hi-Index 1.74', 'Trivex'].map((val) {
                  return DropdownMenuItem(value: val, child: Text(val));
                }).toList(),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _brandController,
                      label: 'Brand',
                      hint: 'e.g. Zeiss, Essilor',
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: CustomTextField(
                      controller: _powerController,
                      label: 'Power Range',
                      hint: 'e.g. -6.00 to +6.00',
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
                      label: 'Stock Quantity *',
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

              Text('Coatings', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _allCoatings.map((coating) {
                  final isSelected = _coatings.contains(coating);
                  return FilterChip(
                    label: Text(coating, style: GoogleFonts.poppins(fontSize: 11, color: isSelected ? Colors.white : const Color(0xFF6B7280))),
                    selected: isSelected,
                    selectedColor: const Color(0xFF0A1628),
                    checkmarkColor: Colors.white,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _coatings.add(coating);
                        } else {
                          _coatings.remove(coating);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              CustomTextField(
                controller: _notesController,
                label: 'Notes',
              ),
              const SizedBox(height: 24),
              CustomButton(
                text: 'SAVE LENS',
                onPressed: _saveLens,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Edit Lens Bottom Sheet
class EditLensBottomSheet extends StatefulWidget {
  final Lens lens;
  final VoidCallback onSaved;

  const EditLensBottomSheet({Key? key, required this.lens, required this.onSaved}) : super(key: key);

  @override
  State<EditLensBottomSheet> createState() => _EditLensBottomSheetState();
}

class _EditLensBottomSheetState extends State<EditLensBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _brandController;
  late TextEditingController _powerController;
  late TextEditingController _priceController;
  late TextEditingController _stockController;
  late TextEditingController _notesController;

  late String _type;
  late String _material;
  final List<String> _coatings = [];
  final List<String> _allCoatings = ['AR', 'UV400', 'Scratch Resistant', 'Hydrophobic', 'Blue Light Filter'];

  @override
  void initState() {
    super.initState();
    _brandController = TextEditingController(text: widget.lens.brand);
    _powerController = TextEditingController(text: widget.lens.powerRange);
    _priceController = TextEditingController(text: widget.lens.price.toInt().toString());
    _stockController = TextEditingController(text: widget.lens.stockQty.toString());
    _notesController = TextEditingController(text: widget.lens.notes);

    _type = widget.lens.type;
    _material = widget.lens.material;
    
    if (widget.lens.coating.isNotEmpty) {
      _coatings.addAll(widget.lens.coating.split(', '));
    }
  }

  @override
  void dispose() {
    _brandController.dispose();
    _powerController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _saveLens() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      final db = DatabaseHelper.instance;
      final lens = Lens(
        id: widget.lens.id,
        type: _type,
        material: _material,
        brand: _brandController.text.trim().isNotEmpty ? _brandController.text.trim() : null,
        coating: _coatings.join(', '),
        powerRange: _powerController.text.trim().isNotEmpty ? _powerController.text.trim() : null,
        price: double.parse(_priceController.text.trim()),
        stockQty: int.parse(_stockController.text.trim()),
        notes: _notesController.text.trim().isNotEmpty ? _notesController.text.trim() : null,
        createdAt: widget.lens.createdAt,
      );

      await db.updateLens(lens);
      widget.onSaved();

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lens updated successfully!'), backgroundColor: Color(0xFF2ECC71)),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating lens: $e'), backgroundColor: const Color(0xFFE74C3C)),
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
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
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
                  Text('Edit Lens', style: GoogleFonts.playfairDisplay(fontSize: 20, fontWeight: FontWeight.bold, color: const Color(0xFF0A1628))),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _type,
                decoration: const InputDecoration(labelText: 'Lens Type *'),
                onChanged: (val) => setState(() => _type = val!),
                items: ['Single Vision', 'Bifocal', 'Progressive / Varifocal', 'Photochromic (Transitions)', 'Blue Cut', 'Anti-Glare', 'Reading Lens'].map((val) {
                  return DropdownMenuItem(value: val, child: Text(val));
                }).toList(),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _material,
                decoration: const InputDecoration(labelText: 'Material *'),
                onChanged: (val) => setState(() => _material = val!),
                items: ['CR-39', 'Polycarbonate', 'Hi-Index 1.67', 'Hi-Index 1.74', 'Trivex'].map((val) {
                  return DropdownMenuItem(value: val, child: Text(val));
                }).toList(),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _brandController,
                      label: 'Brand',
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: CustomTextField(
                      controller: _powerController,
                      label: 'Power Range',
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
                      label: 'Stock Quantity *',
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
              Text('Coatings', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _allCoatings.map((coating) {
                  final isSelected = _coatings.contains(coating);
                  return FilterChip(
                    label: Text(coating, style: GoogleFonts.poppins(fontSize: 11, color: isSelected ? Colors.white : const Color(0xFF6B7280))),
                    selected: isSelected,
                    selectedColor: const Color(0xFF0A1628),
                    checkmarkColor: Colors.white,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _coatings.add(coating);
                        } else {
                          _coatings.remove(coating);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _notesController,
                label: 'Notes',
              ),
              const SizedBox(height: 24),
              CustomButton(
                text: 'UPDATE LENS',
                onPressed: _saveLens,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
