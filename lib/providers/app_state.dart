import 'dart:async';
import 'package:flutter/material.dart';
import '../data/database_helper.dart';
import '../data/models.dart';

class AppStateNotifier extends ChangeNotifier {
  User? _currentUser;
  final Map<String, String> _settings = {};
  Timer? _inactivityTimer;

  // Active Wizard State (when Admin generates orders from a Doctor's prescription)
  Visit? _activeVisit;
  Patient? _activePatient;
  Prescription? _activePrescription;
  
  Frame? _selectedFrame;
  Lens? _selectedLens;
  double _framePrice = 0.0;
  double _lensPrice = 0.0;
  double _extraCharges = 0.0;
  double _advancePaid = 0.0;
  DateTime? _deliveryDate;
  String _orderNotes = '';

  // Cached lists for performance/UI updates
  List<Map<String, dynamic>> _queueList = [];
  Map<String, dynamic> _dashboardMetrics = {
    'today_tokens': 0,
    'pending_orders': 0,
    'today_revenue': 0.0,
    'low_stock_items': 0,
  };

  User? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  Map<String, String> get settings => _settings;
  
  // Wizard Getters/Setters
  Visit? get activeVisit => _activeVisit;
  Patient? get activePatient => _activePatient;
  Prescription? get activePrescription => _activePrescription;
  Frame? get selectedFrame => _selectedFrame;
  Lens? get selectedLens => _selectedLens;
  double get framePrice => _framePrice;
  double get lensPrice => _lensPrice;
  double get extraCharges => _extraCharges;
  double get advancePaid => _advancePaid;
  DateTime? get deliveryDate => _deliveryDate;
  String get orderNotes => _orderNotes;
  
  List<Map<String, dynamic>> get queueList => _queueList;
  Map<String, dynamic> get dashboardMetrics => _dashboardMetrics;

  AppStateNotifier() {
    loadSettings();
    refreshQueue();
    refreshDashboard();
  }

  // Load Settings from SQLite
  Future<void> loadSettings() async {
    final db = DatabaseHelper.instance;
    final keys = [
      'shop_name_ar', 'shop_name_en', 'shop_address', 'shop_phone', 
      'shop_tagline', 'token_prefix', 'token_auto_reset', 'auto_logout_minutes',
      'receipt_show_coatings', 'receipt_show_pd'
    ];
    
    for (var key in keys) {
      String def = '';
      if (key == 'shop_name_ar') def = 'النظرات';
      if (key == 'shop_name_en') def = 'Al-Nazarat Optics';
      if (key == 'token_prefix') def = 'NZR';
      if (key == 'token_auto_reset') def = 'true';
      if (key == 'auto_logout_minutes') def = '10';
      if (key == 'receipt_show_coatings') def = 'true';
      if (key == 'receipt_show_pd') def = 'true';
      
      _settings[key] = await db.getSetting(key, def);
    }
    notifyListeners();
  }

  Future<void> updateSetting(String key, String value) async {
    await DatabaseHelper.instance.saveSetting(key, value);
    _settings[key] = value;
    notifyListeners();
    if (key == 'auto_logout_minutes' && isAuthenticated) {
      resetInactivityTimer();
    }
  }

  // Refresh methods
  Future<void> refreshQueue() async {
    _queueList = await DatabaseHelper.instance.getQueueList();
    notifyListeners();
  }

  Future<void> refreshDashboard() async {
    _dashboardMetrics = await DatabaseHelper.instance.getDashboardMetrics();
    notifyListeners();
  }

  // Auth logic
  void login(User user) {
    _currentUser = user;
    notifyListeners();
    resetInactivityTimer();
  }

  void logout() {
    _currentUser = null;
    _inactivityTimer?.cancel();
    clearWizard();
    notifyListeners();
  }

  // Inactivity Timer
  void resetInactivityTimer() {
    _inactivityTimer?.cancel();
    if (_currentUser == null) return;

    final minsStr = _settings['auto_logout_minutes'] ?? '10';
    final minutes = int.tryParse(minsStr) ?? 10;
    
    _inactivityTimer = Timer(Duration(minutes: minutes), () {
      logout();
    });
  }

  // Wizard state management
  void startOrderWizard(Visit visit, Patient patient, Prescription rx) {
    _activeVisit = visit;
    _activePatient = patient;
    _activePrescription = rx;
    _selectedFrame = null;
    _selectedLens = null;
    _framePrice = 0.0;
    _lensPrice = 0.0;
    _extraCharges = 0.0;
    _advancePaid = 0.0;
    _deliveryDate = DateTime.now().add(const Duration(days: 2)); // Default: 2 days later
    _orderNotes = '';
    notifyListeners();
  }

  void selectFrame(Frame frame) {
    _selectedFrame = frame;
    _framePrice = frame.price;
    notifyListeners();
  }

  void updateFramePrice(double price) {
    _framePrice = price;
    notifyListeners();
  }

  void selectLens(Lens lens) {
    _selectedLens = lens;
    _lensPrice = lens.price;
    notifyListeners();
  }

  void updateLensPrice(double price) {
    _lensPrice = price;
    notifyListeners();
  }

  void updateExtraCharges(double charges) {
    _extraCharges = charges;
    notifyListeners();
  }

  void updateAdvancePaid(double advance) {
    _advancePaid = advance;
    notifyListeners();
  }

  void updateDeliveryDate(DateTime date) {
    _deliveryDate = date;
    notifyListeners();
  }

  void updateOrderNotes(String notes) {
    _orderNotes = notes;
    notifyListeners();
  }

  void clearWizard() {
    _activeVisit = null;
    _activePatient = null;
    _activePrescription = null;
    _selectedFrame = null;
    _selectedLens = null;
    _framePrice = 0.0;
    _lensPrice = 0.0;
    _extraCharges = 0.0;
    _advancePaid = 0.0;
    _deliveryDate = null;
    _orderNotes = '';
    notifyListeners();
  }

  double get totalAmount => _framePrice + _lensPrice + _extraCharges;
  double get balanceDue => totalAmount - _advancePaid;

  // Complete Order
  Future<void> submitOrder() async {
    if (_activeVisit == null || _activeVisit!.id == null) return;
    
    final db = DatabaseHelper.instance;
    final order = Order(
      visitId: _activeVisit!.id!,
      frameId: _selectedFrame?.id,
      lensId: _selectedLens?.id,
      framePrice: _framePrice,
      lensPrice: _lensPrice,
      extraCharges: _extraCharges,
      totalAmount: totalAmount,
      advancePaid: _advancePaid,
      balanceDue: balanceDue,
      status: 'PENDING',
      deliveryDate: _deliveryDate,
      notes: _orderNotes,
      createdAt: DateTime.now(),
    );

    // Save order (decrements stock automatically inside database_helper)
    await db.insertOrder(order);

    // Update visit status to "Done" (or keeping it in database as With Admin / Done)
    await db.updateVisitStatus(_activeVisit!.id!, 'Done');

    // Refresh data
    await refreshQueue();
    await refreshDashboard();

    // Reset wizard
    clearWizard();
  }

  @override
  void dispose() {
    _inactivityTimer?.cancel();
    super.dispose();
  }
}
