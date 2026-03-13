// ============================================================
// SABZIDUKAN — MANAGER SCREENS — COMPLETE FILE
// PART 1 of 8: Imports + Helpers + Screen 25 (Dashboard)
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/api_service.dart';
import '../../services/auth_storage.dart';
import '../login_screen.dart';
import '../Owner/owner_constants.dart';

// ── Helpers ──────────────────────────────────────────────────
String _fmtDate(dynamic d) {
  if (d == null) return '—';
  try {
    final dt = DateTime.parse(d.toString()).toLocal();
    return '${dt.day}/${dt.month}/${dt.year}';
  } catch (_) { return '—'; }
}

String _fmtDateTime(dynamic d) {
  if (d == null) return '—';
  try {
    final dt = DateTime.parse(d.toString()).toLocal();
    final h  = dt.hour.toString().padLeft(2, '0');
    final m  = dt.minute.toString().padLeft(2, '0');
    return '${dt.day}/${dt.month}/${dt.year} $h:$m';
  } catch (_) { return '—'; }
}

String _relTime(String? dateStr) {
  if (dateStr == null) return '';
  try {
    final dt   = DateTime.parse(dateStr).toLocal();
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1)  return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours   < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  } catch (_) { return ''; }
}

double _toDouble(dynamic v) => v == null ? 0.0 : double.tryParse(v.toString()) ?? 0.0;
int    _toInt(dynamic v)    => v == null ? 0   : int.tryParse(v.toString())    ?? 0;

// ============================================================
// SCREEN 25 — MANAGER DASHBOARD (5-tab shell)
// ============================================================
class ManagerDashboardScreen extends StatefulWidget {
  const ManagerDashboardScreen({super.key});
  @override
  State<ManagerDashboardScreen> createState() => _ManagerDashboardScreenState();
}

class _ManagerDashboardScreenState extends State<ManagerDashboardScreen> {
  bool   _isUrdu      = false;
  int    _selectedTab = 0;
  bool   _isLoading   = true;
  String? _errorMsg;
  int    _unreadCount = 0;

  double _todayTxns     = 0;
  double _cashToday     = 0;
  double _creditToday   = 0;
  double _paymentsToday = 0;
  double _vendorPayouts = 0;
  int    _overdueCount  = 0;

  @override
  void initState() { super.initState(); _load(); _loadUnread(); }

  Future<void> _load() async {
    setState(() { _isLoading = true; _errorMsg = null; });
    try {
      final res = await ApiService.getManagerDashboard();
      if (res['success'] == true) {
        final d = res['data'] as Map<String, dynamic>;
        setState(() {
          _todayTxns     = _toDouble(d['totalTxns']);
          _cashToday     = _toDouble(d['cashCollected']);
          _creditToday   = _toDouble(d['creditGiven']);
          _paymentsToday = _toDouble(d['paymentsReceived']);
          _vendorPayouts = _toDouble(d['vendorPayouts']);
          _overdueCount  = _toInt(d['overdueCustomers']);
          _isLoading     = false;
        });
      } else {
        setState(() { _errorMsg = res['message'] ?? 'Failed'; _isLoading = false; });
      }
    } catch (_) {
      setState(() { _errorMsg = 'Connection failed'; _isLoading = false; });
    }
  }

  Future<void> _loadUnread() async {
    try {
      final res = await ApiService.getManagerNotifications();
      if (res['success'] == true)
        setState(() => _unreadCount = _toInt(res['unreadCount']));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          _buildTopBar(),
          Expanded(child: _getTabBody()),
        ]),
        bottomNavigationBar: _buildBottomNav(),
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [greenDark, greenMid],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Row(children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5),
              ),
              child: const Center(child: Text('🥦', style: TextStyle(fontSize: 20))),
            ),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('SabziDukan',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
              Text(_isUrdu ? 'مینیجر' : 'Manager Dashboard',
                  style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 11, fontWeight: FontWeight.w600)),
            ])),
            GestureDetector(
              onTap: () async {
                await Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const ManagerNotificationScreen()));
                _loadUnread();
              },
              child: Stack(children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5),
                  ),
                  child: const Icon(Icons.notifications_rounded, color: Colors.white, size: 20),
                ),
                if (_unreadCount > 0)
                  Positioned(right: 4, top: 4,
                    child: Container(
                      width: 16, height: 16,
                      decoration: const BoxDecoration(color: Color(0xFFEF4444), shape: BoxShape.circle),
                      child: Center(child: Text('$_unreadCount',
                          style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w800))),
                    )),
              ]),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => setState(() => _isUrdu = !_isUrdu),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5),
                ),
                child: Text(_isUrdu ? 'EN' : 'اردو',
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _getTabBody() {
    switch (_selectedTab) {
      case 0: return _buildDashboardTab();
      case 1: return SellingScreen(isUrdu: _isUrdu, onSaleComplete: () { _load(); _loadUnread(); });
      case 2: return ManagerCustomerListScreen(isUrdu: _isUrdu);
      case 3: return ManagerVendorListScreen(isUrdu: _isUrdu);
      case 4: return _buildMoreTab();
      default: return _buildDashboardTab();
    }
  }

  Widget _buildDashboardTab() {
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: greenAccent));
    if (_errorMsg != null) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.wifi_off_rounded, size: 48, color: textMuted),
        const SizedBox(height: 12),
        Text(_errorMsg!, style: const TextStyle(color: textMuted)),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _load,
          icon: const Icon(Icons.refresh_rounded),
          label: Text(_isUrdu ? 'دوبارہ' : 'Retry'),
          style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white),
        ),
      ]));
    }
    return RefreshIndicator(
      color: greenAccent,
      onRefresh: _load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_isUrdu ? 'السلام علیکم 👋' : 'Good Day, Manager! 👋',
                  style: const TextStyle(color: textDark, fontSize: 14, fontWeight: FontWeight.w800)),
              Text(_isUrdu ? 'آج کی رپورٹ' : "Today's overview",
                  style: const TextStyle(color: textMuted, fontSize: 12)),
            ])),
          ]),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () => setState(() => _selectedTab = 1),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [greenDark, greenMid],
                    begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [BoxShadow(color: greenDark.withOpacity(0.4), blurRadius: 18, offset: const Offset(0, 8))],
              ),
              child: Row(children: [
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(color: greenAccent.withOpacity(0.2), borderRadius: BorderRadius.circular(14)),
                  child: const Center(child: Icon(Icons.add_shopping_cart_rounded, color: greenAccent, size: 24)),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_isUrdu ? 'نئی فروخت شروع کریں' : 'Start New Sale',
                      style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 11, fontWeight: FontWeight.w600)),
                  Text(_isUrdu ? 'آج کی فروخت: ${_todayTxns.toInt()}' : 'Today\'s transactions: ${_todayTxns.toInt()}',
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                ])),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(color: greenAccent, borderRadius: BorderRadius.circular(14)),
                  child: Text(_isUrdu ? 'شروع' : 'Sell',
                      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _statCard(Icons.payments_rounded,
                _isUrdu ? 'کیش' : 'Cash', fmtRs(_cashToday), const Color(0xFF3B82F6), const Color(0xFFEFF6FF))),
            const SizedBox(width: 10),
            Expanded(child: _statCard(Icons.credit_card_rounded,
                _isUrdu ? 'ادھار' : 'Credit', fmtRs(_creditToday), const Color(0xFFF59E0B), const Color(0xFFFFFBEB))),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _statCard(Icons.moving_rounded,
                _isUrdu ? 'وصولی' : 'Received', fmtRs(_paymentsToday), greenAccent, const Color(0xFFECFDF5))),
            const SizedBox(width: 10),
            Expanded(child: _statCard(Icons.local_shipping_rounded,
                _isUrdu ? 'وینڈر ادائیگی' : 'Vendor Pay', fmtRs(_vendorPayouts), const Color(0xFF8B5CF6), const Color(0xFFF5F3FF))),
          ]),
          const SizedBox(height: 10),
          if (_overdueCount > 0)
            GestureDetector(
              onTap: () => setState(() => _selectedTab = 2),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.4), width: 1.5),
                ),
                child: Row(children: [
                  const Icon(Icons.warning_amber_rounded, color: Color(0xFFEF4444), size: 22),
                  const SizedBox(width: 10),
                  Expanded(child: Text(
                    _isUrdu ? '$_overdueCount گاہک میعاد گزر چکے' : '$_overdueCount customers overdue',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFFEF4444)),
                  )),
                  const Text('View →', style: TextStyle(fontSize: 12, color: Color(0xFFEF4444), fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
          if (_overdueCount > 0) const SizedBox(height: 10),
          Text(_isUrdu ? 'فوری اقدامات' : 'Quick Actions',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textDark)),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _quickAction(Icons.people_rounded, _isUrdu ? 'گاہک' : 'Customers',
                const Color(0xFF3B82F6), () => setState(() => _selectedTab = 2))),
            const SizedBox(width: 10),
            Expanded(child: _quickAction(Icons.local_shipping_rounded, _isUrdu ? 'وینڈرز' : 'Vendors',
                const Color(0xFF8B5CF6), () => setState(() => _selectedTab = 3))),
            const SizedBox(width: 10),
            Expanded(child: _quickAction(Icons.more_horiz_rounded, _isUrdu ? 'مزید' : 'More',
                textMuted, () => setState(() => _selectedTab = 4))),
          ]),
        ]),
      ),
    );
  }

  Widget _statCard(IconData icon, String label, String value, Color color, Color bg) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2), width: 1.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: 34, height: 34,
          decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
          child: Center(child: Icon(icon, color: color, size: 17))),
        const SizedBox(height: 8),
        Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color.withOpacity(0.8))),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: color)),
      ]),
    );
  }

  Widget _quickAction(IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.25), width: 1.5),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 5),
          Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color),
              textAlign: TextAlign.center),
        ]),
      ),
    );
  }

  Widget _buildMoreTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_isUrdu ? 'مزید اختیارات' : 'More Options',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: textDark)),
        const SizedBox(height: 16),
        _navCard(_isUrdu ? 'سبزی قیمت لسٹ' : 'Vegetable Price List',
            _isUrdu ? 'قیمتیں اور وینڈر مقرر کریں' : 'Set prices, vendors & quick add',
            Icons.eco_rounded, greenAccent,
            () => Navigator.push(context, MaterialPageRoute(builder: (_) => VegetablePriceListScreen(isUrdu: _isUrdu)))),
        _navCard(_isUrdu ? 'میرے ملازمین' : 'My Employees',
            _isUrdu ? 'ملازمین کا انتظام' : 'Manage your team',
            Icons.badge_rounded, const Color(0xFF3B82F6),
            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyEmployeesScreen()))),
        _navCard(_isUrdu ? 'واپسی' : 'Process Return',
            _isUrdu ? 'ٹرانزیکشن واپس کریں' : 'Return items from a sale',
            Icons.assignment_return_rounded, const Color(0xFFEF4444),
            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReturnProcessingScreen()))),
        _navCard(_isUrdu ? 'اطلاعات' : 'Notifications',
            _isUrdu ? 'تمام اطلاعات دیکھیں' : 'View all alerts',
            Icons.notifications_rounded, const Color(0xFFF59E0B),
            () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const ManagerNotificationScreen()));
              _loadUnread();
            }),
        _navCard(_isUrdu ? 'پروفائل' : 'Profile & Logout',
            _isUrdu ? 'اکاؤنٹ کا انتظام' : 'Account settings',
            Icons.person_rounded, textMuted,
            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ManagerProfileScreen()))),
      ]),
    );
  }

  Widget _navCard(String title, String subtitle, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)],
        ),
        child: Row(children: [
          Container(width: 46, height: 46,
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(14)),
            child: Center(child: Icon(icon, color: color, size: 22))),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark)),
            Text(subtitle, style: const TextStyle(fontSize: 12, color: textMuted, fontWeight: FontWeight.w600)),
          ])),
          Icon(Icons.chevron_right_rounded, color: color.withOpacity(0.5)),
        ]),
      ),
    );
  }

  Widget _buildBottomNav() {
    final tabs  = _isUrdu
        ? ['ڈیش بورڈ', 'فروخت', 'گاہک', 'وینڈر', 'مزید']
        : ['Dashboard', 'Sell', 'Customers', 'Vendors', 'More'];
    final icons = [
      Icons.dashboard_rounded,
      Icons.add_shopping_cart_rounded,
      Icons.people_rounded,
      Icons.local_shipping_rounded,
      Icons.more_horiz_rounded,
    ];
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 20, offset: const Offset(0, -4))],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(5, (i) {
              final selected = _selectedTab == i;
              return GestureDetector(
                onTap: () {
                  setState(() => _selectedTab = i);
                  if (i == 0) { _load(); _loadUnread(); }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: EdgeInsets.symmetric(horizontal: selected ? 14 : 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: selected ? greenAccent.withOpacity(0.12) : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(icons[i], color: selected ? greenAccent : textMuted, size: 20),
                    const SizedBox(height: 2),
                    Text(tabs[i], style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700,
                        color: selected ? greenAccent : textMuted)),
                  ]),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// PART 2 of 8: Vegetable Price List + Cart Models + Selling
// ============================================================

// ============================================================
// CART ITEM MODEL
// ============================================================
class _CartItem {
  final String itemName;
  final double pricePerKg;
  final Map<String, dynamic>? vendor;
  double qty;

  _CartItem({
    required this.itemName,
    required this.pricePerKg,
    required this.vendor,
    this.qty = 1.0,
  });

  double get lineTotal => qty * pricePerKg;

  Map<String, dynamic> toMap() => {
    'itemName':       itemName,
    'qty':            qty,
    'pricePerKg':     pricePerKg,
    'selectedVendor': vendor,
  };
}

// ============================================================
// VEGETABLE PRICE LIST ENTRY MODEL (local state)
// ============================================================
class _PriceEntry {
  final TextEditingController nameCtrl;
  final TextEditingController priceCtrl;
  Map<String, dynamic>? vendor;

  _PriceEntry()
      : nameCtrl  = TextEditingController(),
        priceCtrl = TextEditingController();

  String get name  => nameCtrl.text.trim();
  double get price => double.tryParse(priceCtrl.text.trim()) ?? 0;
  bool   get isValid => name.isNotEmpty && price > 0;

  void dispose() {
    nameCtrl.dispose();
    priceCtrl.dispose();
  }
}

// ============================================================
// VEGETABLE PRICE LIST SCREEN
// Manage the named items with price + vendor.
// Tap + to add that item to the selling cart from SellingScreen.
// ============================================================
class VegetablePriceListScreen extends StatefulWidget {
  final bool isUrdu;
  const VegetablePriceListScreen({super.key, this.isUrdu = false});
  @override
  State<VegetablePriceListScreen> createState() => _VegetablePriceListScreenState();
}

class _VegetablePriceListScreenState extends State<VegetablePriceListScreen> {
  late bool _isUrdu;
  final List<_PriceEntry> _entries = [];

  @override
  void initState() {
    super.initState();
    _isUrdu = widget.isUrdu;
    // Start with 3 blank rows
    _entries.addAll([_PriceEntry(), _PriceEntry(), _PriceEntry()]);
  }

  @override
  void dispose() {
    for (final e in _entries) e.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(
            context: context,
            titleEn: 'Vegetable Price List',
            titleUr: 'سبزی قیمت لسٹ',
            isUrdu: _isUrdu,
            onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            color: greenAccent.withOpacity(0.07),
            child: Row(children: [
              const Icon(Icons.info_outline_rounded, color: greenAccent, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _isUrdu
                      ? 'یہاں قیمتیں مقرر کریں۔ فروخت ٹیب میں + دبا کر فوری کارٹ میں شامل کریں۔'
                      : 'Set item prices here. Tap + in the Sell tab to instantly add to cart.',
                  style: const TextStyle(fontSize: 11, color: greenAccent, fontWeight: FontWeight.w600),
                ),
              ),
            ]),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: _entries.length + 1,
              itemBuilder: (_, i) {
                if (i == _entries.length) {
                  // Add row button
                  return GestureDetector(
                    onTap: () => setState(() => _entries.add(_PriceEntry())),
                    child: Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: greenAccent.withOpacity(0.07),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: greenAccent.withOpacity(0.3), width: 1.5),
                      ),
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Icon(Icons.add_rounded, color: greenAccent, size: 20),
                        const SizedBox(width: 6),
                        Text(
                          _isUrdu ? 'نئی سبزی / آئٹم' : 'Add New Item',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: greenAccent),
                        ),
                      ]),
                    ),
                  );
                }
                return _buildEntryRow(i);
              },
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildEntryRow(int index) {
    final entry = _entries[index];
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE8EFE9), width: 1.5),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Row header
        Row(children: [
          Container(
            width: 26, height: 26,
            decoration: BoxDecoration(color: greenAccent.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
            child: Center(child: Text('${index + 1}',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: greenAccent))),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              entry.name.isEmpty
                  ? (_isUrdu ? 'آئٹم ${index + 1}' : 'Item ${index + 1}')
                  : entry.name,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textMuted),
            ),
          ),
          if (_entries.length > 1)
            GestureDetector(
              onTap: () {
                entry.dispose();
                setState(() => _entries.removeAt(index));
              },
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.delete_rounded, color: Color(0xFFEF4444), size: 15),
              ),
            ),
        ]),
        const SizedBox(height: 10),

        // Name + Price row
        Row(children: [
          Expanded(
            flex: 3,
            child: TextField(
              controller: entry.nameCtrl,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontSize: 13, color: textDark, fontWeight: FontWeight.w600),
              decoration: _inputDeco(
                  _isUrdu ? 'سبزی / آئٹم نام' : 'Item name (e.g. Tomato)',
                  Icons.eco_rounded),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: TextField(
              controller: entry.priceCtrl,
              onChanged: (_) => setState(() {}),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))],
              style: const TextStyle(fontSize: 13, color: textDark, fontWeight: FontWeight.w600),
              decoration: _inputDeco(
                  _isUrdu ? 'قیمت/کلو' : 'Rs/kg',
                  Icons.currency_rupee_rounded),
            ),
          ),
        ]),
        const SizedBox(height: 8),

        // Vendor selector
        _InlineVendorPicker(
          isUrdu: _isUrdu,
          selectedVendor: entry.vendor,
          onSelected: (v) => setState(() => entry.vendor = v),
        ),
      ]),
    );
  }

  InputDecoration _inputDeco(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(fontSize: 12, color: textMuted.withOpacity(0.6)),
      prefixIcon: Icon(icon, size: 16, color: textMuted),
      filled: true,
      fillColor: cream,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: greenAccent, width: 2)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    );
  }
}

// ============================================================
// INLINE VENDOR PICKER widget (shared by Price List + Selling)
// ============================================================
class _InlineVendorPicker extends StatefulWidget {
  final bool isUrdu;
  final Map<String, dynamic>? selectedVendor;
  final ValueChanged<Map<String, dynamic>?> onSelected;

  const _InlineVendorPicker({
    required this.isUrdu,
    required this.selectedVendor,
    required this.onSelected,
  });

  @override
  State<_InlineVendorPicker> createState() => _InlineVendorPickerState();
}

class _InlineVendorPickerState extends State<_InlineVendorPicker> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  List<Map<String, dynamic>> _results = [];
  bool _loading = false;
  bool _open = false;

  @override
  void initState() {
    super.initState();
    if (widget.selectedVendor != null && widget.selectedVendor!['isAnonymous'] != true) {
      _ctrl.text = widget.selectedVendor!['full_name'] ?? widget.selectedVendor!['vendor_name'] ?? '';
    }
    _focus.addListener(() {
      if (!_focus.hasFocus) {
        Future.delayed(const Duration(milliseconds: 150), () {
          if (mounted) setState(() => _open = false);
        });
      }
    });
  }

  @override
  void dispose() { _ctrl.dispose(); _focus.dispose(); super.dispose(); }

  Future<void> _search(String q) async {
    if (q.length < 2) { setState(() { _results = []; _open = q.isNotEmpty; }); return; }
    setState(() { _loading = true; _open = true; });
    try {
      final res = await ApiService.searchVendors(q);
      if (mounted) setState(() { _results = List<Map<String, dynamic>>.from(res['data'] ?? []); _loading = false; });
    } catch (_) { if (mounted) setState(() => _loading = false); }
  }

  void _pick(Map<String, dynamic>? v) {
    widget.onSelected(v);
    if (v == null || v['isAnonymous'] == true) {
      _ctrl.clear();
    } else {
      _ctrl.text = v['full_name'] ?? v['vendor_name'] ?? '';
    }
    setState(() { _open = false; _results = []; });
    _focus.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final isSelected = widget.selectedVendor != null;
    const purple = Color(0xFF8B5CF6);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(Icons.local_shipping_rounded, size: 12, color: textMuted.withOpacity(0.6)),
        const SizedBox(width: 4),
        Text(widget.isUrdu ? 'وینڈر (اختیاری)' : 'Vendor (optional)',
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: textMuted.withOpacity(0.7))),
      ]),
      const SizedBox(height: 5),

      if (isSelected)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: purple.withOpacity(0.07),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: purple.withOpacity(0.35), width: 1.5),
          ),
          child: Row(children: [
            Container(width: 26, height: 26,
              decoration: BoxDecoration(color: purple.withOpacity(0.15), borderRadius: BorderRadius.circular(7)),
              child: Center(child: widget.selectedVendor!['isAnonymous'] == true
                  ? const Icon(Icons.person_off_rounded, size: 14, color: purple)
                  : Text(
                      (widget.selectedVendor!['full_name'] ?? '?')[0].toUpperCase(),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: purple),
                    ))),
            const SizedBox(width: 8),
            Expanded(child: Text(
              widget.selectedVendor!['isAnonymous'] == true
                  ? (widget.isUrdu ? 'گمنام وینڈر' : 'Anonymous Vendor')
                  : (widget.selectedVendor!['full_name'] ?? widget.selectedVendor!['vendor_name'] ?? ''),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textDark),
            )),
            GestureDetector(
              onTap: () => _pick(null),
              child: const Icon(Icons.close_rounded, size: 14, color: purple),
            ),
          ]),
        )
      else
        TextField(
          controller: _ctrl,
          focusNode: _focus,
          onChanged: _search,
          style: const TextStyle(fontSize: 12, color: textDark, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            hintText: widget.isUrdu ? 'وینڈر ٹائپ کریں...' : 'Type vendor name...',
            hintStyle: TextStyle(fontSize: 11, color: textMuted.withOpacity(0.6)),
            prefixIcon: _loading
                ? const Padding(padding: EdgeInsets.all(10),
                    child: SizedBox(width: 14, height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: purple)))
                : const Icon(Icons.local_shipping_rounded, size: 16, color: textMuted),
            filled: true, fillColor: cream,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: purple, width: 2)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          ),
        ),

      if (_open && !isSelected)
        Container(
          margin: const EdgeInsets.only(top: 3),
          decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(12),
            border: Border.all(color: purple.withOpacity(0.2), width: 1.5),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 12, offset: const Offset(0, 3))],
          ),
          child: Column(children: [
            _tile(Icons.person_off_rounded,
                widget.isUrdu ? 'گمنام وینڈر' : 'Anonymous Vendor',
                widget.isUrdu ? 'بغیر ریکارڈ' : 'No record',
                textMuted,
                () => _pick({'id': null, 'full_name': 'Anonymous', 'isAnonymous': true})),
            if (_results.isNotEmpty) const Divider(height: 1),
            ..._results.take(5).map((v) => _tile(
                Icons.local_shipping_rounded,
                v['full_name'] ?? v['vendor_name'] ?? '',
                v['unique_id'] ?? v['phone'] ?? '',
                purple,
                () => _pick(v))),
            if (_results.isEmpty && !_loading)
              Padding(
                padding: const EdgeInsets.all(10),
                child: Text(widget.isUrdu ? 'کوئی نہیں ملا' : 'No vendors found',
                    style: const TextStyle(fontSize: 11, color: textMuted), textAlign: TextAlign.center),
              ),
          ]),
        ),
    ]);
  }

  Widget _tile(IconData icon, String name, String sub, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(children: [
          Container(width: 30, height: 30,
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
            child: Center(child: Icon(icon, color: color, size: 15))),
          const SizedBox(width: 8),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textDark)),
            if (sub.isNotEmpty) Text(sub, style: const TextStyle(fontSize: 10, color: textMuted)),
          ])),
        ]),
      ),
    );
  }
}

// ============================================================
// SCREEN 26 — SELLING SCREEN
// Shows the price list with + buttons to add items to cart.
// Cart is shown at the bottom. Confirm → TransactionConfirmScreen
// ============================================================
class SellingScreen extends StatefulWidget {
  final bool isUrdu;
  final VoidCallback? onSaleComplete;
  const SellingScreen({super.key, this.isUrdu = false, this.onSaleComplete});
  @override
  State<SellingScreen> createState() => _SellingScreenState();
}

class _SellingScreenState extends State<SellingScreen> {
  late bool _isUrdu;
  String _paymentType = 'cash';
  DateTime? _dueDate;
  Map<String, dynamic>? _selectedCustomer;
  List<_CartItem> _cart = [];
  List<Map<String, dynamic>> _parkedTxns = [];
  bool _isSubmitting = false;
  bool _cartExpanded = false;

  final List<_PriceEntry> _priceList = [];

  @override
  void initState() {
    super.initState();
    _isUrdu = widget.isUrdu;
    _priceList.addAll([_PriceEntry(), _PriceEntry(), _PriceEntry()]);
    _loadParked();
  }

  @override
  void dispose() {
    for (final e in _priceList) e.dispose();
    super.dispose();
  }

  Future<void> _loadParked() async {
    final res = await ApiService.getParkedTransactions();
    if (res['success'] == true && mounted)
      setState(() => _parkedTxns = List<Map<String, dynamic>>.from(res['data'] ?? []));
  }

  double get _grandTotal => _cart.fold(0, (s, i) => s + i.lineTotal);
  int    get _cartCount  => _cart.length;

  void _addToCart(_PriceEntry entry) {
    if (!entry.isValid) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_isUrdu ? 'نام اور قیمت درج کریں' : 'Enter item name and price first'),
        backgroundColor: const Color(0xFFEF4444),
      ));
      return;
    }
    setState(() {
      final existing = _cart.where((c) =>
          c.itemName == entry.name &&
          c.vendor?['id'] == entry.vendor?['id']).toList();
      if (existing.isNotEmpty) {
        existing.first.qty += 1;
      } else {
        _cart.add(_CartItem(
          itemName:   entry.name,
          pricePerKg: entry.price,
          vendor:     entry.vendor,
        ));
      }
      _cartExpanded = true;
    });
  }

  Future<void> _parkCurrent() async {
    if (_cart.isEmpty) return;
    final cartData = {
      'customer':    _selectedCustomer,
      'items':       _cart.map((i) => i.toMap()).toList(),
      'paymentType': _paymentType,
      'dueDate':     _dueDate?.toIso8601String(),
    };
    await ApiService.saveParkedTransaction(cartData);
    setState(() { _cart.clear(); _cartExpanded = false; });
    _loadParked();
  }

  Future<void> _confirmTransaction() async {
    if (_cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_isUrdu ? 'کارٹ خالی ہے' : 'Cart is empty'),
        backgroundColor: const Color(0xFFEF4444),
      ));
      return;
    }

    final confirmed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SaleConfirmScreen(
          customer:    _selectedCustomer,
          cart:        _cart,
          paymentType: _paymentType,
          dueDate:     _dueDate,
          grandTotal:  _grandTotal,
          isUrdu:      _isUrdu,
        ),
      ),
    );
    if (confirmed != true) return;

    setState(() => _isSubmitting = true);
    final body = {
      if (_selectedCustomer != null) 'customerId': _selectedCustomer!['id'],
      'items': _cart.map((i) => {
        'itemName':   i.itemName,
        'qty':        i.qty,
        'pricePerKg': i.pricePerKg,
        if (i.vendor != null && i.vendor!['isAnonymous'] != true) 'vendorId': i.vendor!['id'],
        'vendorName': i.vendor == null
            ? 'Anonymous'
            : (i.vendor!['isAnonymous'] == true ? 'Anonymous'
                : (i.vendor!['full_name'] ?? i.vendor!['vendor_name'] ?? 'Anonymous')),
      }).toList(),
      'type': _paymentType,
      if (_dueDate != null) 'dueDate': _dueDate!.toIso8601String().split('T')[0],
    };

    final res = await ApiService.submitTransaction(body);
    setState(() => _isSubmitting = false);
    if (!mounted) return;

    if (res['success'] == true) {
      // ── Only clear cart quantities, keep all rows & customer ──
      setState(() {
        _cart.clear();
        _cartExpanded = false;
      });
      widget.onSaleComplete?.call();
      Navigator.push(context, MaterialPageRoute(
          builder: (_) => TransactionSuccessScreen(txnId: res['data']?['id'], isUrdu: _isUrdu)));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(res['message'] ?? 'Error'),
        backgroundColor: const Color(0xFFEF4444),
      ));
    }
  }

  Future<void> _selectCustomer() async {
    final result = await Navigator.push<Map<String, dynamic>?>(
      context,
      MaterialPageRoute(builder: (_) => CustomerSearchScreen(isUrdu: _isUrdu)),
    );
    if (result != null) setState(() => _selectedCustomer = result);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: SafeArea(
          child: Column(children: [
            // ── Top bar ──────────────────────────────────────────
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [greenDark, greenMid],
                    begin: Alignment.topLeft, end: Alignment.bottomRight),
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Row(children: [
                Text(_isUrdu ? 'نئی فروخت' : 'New Sale',
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                const Spacer(),
                if (_parkedTxns.isNotEmpty)
                  GestureDetector(
                    onTap: _showParkedSheet,
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.5)),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.pause_circle_rounded, color: Color(0xFFF59E0B), size: 16),
                        const SizedBox(width: 4),
                        Text('${_parkedTxns.length} ${_isUrdu ? 'پارک' : 'Parked'}',
                            style: const TextStyle(color: Color(0xFFF59E0B), fontSize: 12, fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  ),
                GestureDetector(
                  onTap: _parkCurrent,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withOpacity(0.3)),
                    ),
                    child: Text(_isUrdu ? 'پارک' : 'Park',
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ),
              ]),
            ),

            // ── Customer picker ───────────────────────────────────
            GestureDetector(
              onTap: _selectCustomer,
              child: Container(
                margin: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _selectedCustomer != null ? greenAccent.withOpacity(0.5) : const Color(0xFFE8EFE9),
                    width: 1.5,
                  ),
                ),
                child: Row(children: [
                  Icon(
                    _selectedCustomer != null ? Icons.person_rounded : Icons.search_rounded,
                    color: greenAccent, size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(
                    _selectedCustomer != null
                        ? _selectedCustomer!['full_name'] ?? ''
                        : (_isUrdu ? 'گاہک منتخب / واک-اِن' : 'Select customer / Walk-in'),
                    style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700,
                      color: _selectedCustomer != null ? textDark : textMuted,
                    ),
                  )),
                  if (_selectedCustomer != null)
                    GestureDetector(
                      onTap: () => setState(() => _selectedCustomer = null),
                      child: const Icon(Icons.close_rounded, size: 16, color: textMuted),
                    ),
                ]),
              ),
            ),

            // ── Items list header ─────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 4),
              child: Row(children: [
                Text(
                  _isUrdu ? 'آئٹم / قیمت' : 'Items & Prices',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: textMuted),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => setState(() => _priceList.add(_PriceEntry())),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: greenAccent.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.add_rounded, color: greenAccent, size: 15),
                      const SizedBox(width: 4),
                      Text(_isUrdu ? 'آئٹم' : 'Add Row',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: greenAccent)),
                    ]),
                  ),
                ),
              ]),
            ),

            // ── Scrollable price rows ─────────────────────────────
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 100),
                itemCount: _priceList.length,
                itemBuilder: (_, i) => _buildPriceRow(i),
              ),
            ),
          ]),
        ),

        // ── Cart bottom panel ─────────────────────────────────────
        bottomSheet: _buildCartPanel(),
      ),
    );
  }

  Widget _buildPriceRow(int index) {
    final entry = _priceList[index];
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8EFE9), width: 1.5),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 6)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Name + Price + Add button row
        Row(children: [
          // Item name
          Expanded(
            flex: 4,
            child: TextField(
              controller: entry.nameCtrl,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontSize: 13, color: textDark, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                hintText: _isUrdu ? 'سبزی نام' : 'Item name',
                hintStyle: TextStyle(fontSize: 12, color: textMuted.withOpacity(0.6)),
                prefixIcon: const Icon(Icons.eco_rounded, size: 15, color: textMuted),
                filled: true, fillColor: cream,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: greenAccent, width: 2)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Price per kg
          Expanded(
            flex: 3,
            child: TextField(
              controller: entry.priceCtrl,
              onChanged: (_) => setState(() {}),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))],
              style: const TextStyle(fontSize: 13, color: textDark, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                hintText: _isUrdu ? 'قیمت/کلو' : 'Rs/kg',
                hintStyle: TextStyle(fontSize: 12, color: textMuted.withOpacity(0.6)),
                prefixIcon: const Icon(Icons.currency_rupee_rounded, size: 14, color: textMuted),
                filled: true, fillColor: cream,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: greenAccent, width: 2)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Add to cart
          GestureDetector(
            onTap: () => _addToCart(entry),
            child: Container(
              width: 42, height: 42,
              decoration: BoxDecoration(
                color: entry.isValid ? greenAccent : const Color(0xFFE8EFE9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.add_shopping_cart_rounded,
                  color: entry.isValid ? Colors.white : textMuted, size: 20),
            ),
          ),
          const SizedBox(width: 6),
          // Delete row
          if (_priceList.length > 1)
            GestureDetector(
              onTap: () {
                entry.dispose();
                setState(() => _priceList.removeAt(index));
              },
              child: Container(
                width: 32, height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.close_rounded, color: Color(0xFFEF4444), size: 15),
              ),
            ),
        ]),
        const SizedBox(height: 8),
        // Vendor picker
        _InlineVendorPicker(
          isUrdu: _isUrdu,
          selectedVendor: entry.vendor,
          onSelected: (v) => setState(() => entry.vendor = v),
        ),
      ]),
    );
  }

  Widget _buildCartPanel() {
    final hasItems = _cart.isNotEmpty;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 20, offset: const Offset(0, -4))],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // ── Drag handle + summary bar ───────────────────────────
        GestureDetector(
          onTap: () => setState(() => _cartExpanded = !_cartExpanded),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Row(children: [
              // Cart count badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: hasItems ? greenAccent.withOpacity(0.12) : const Color(0xFFE8EFE9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.shopping_cart_rounded,
                      color: hasItems ? greenAccent : textMuted, size: 16),
                  const SizedBox(width: 5),
                  Text(
                    hasItems ? '$_cartCount ${_isUrdu ? 'آئٹم' : 'items'}' : (_isUrdu ? 'خالی' : 'Empty'),
                    style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700,
                      color: hasItems ? greenAccent : textMuted,
                    ),
                  ),
                ]),
              ),
              const Spacer(),
              if (hasItems) ...[
                Text(fmtRs(_grandTotal),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: greenAccent)),
                const SizedBox(width: 10),
              ],
              Icon(
                _cartExpanded ? Icons.keyboard_arrow_down_rounded : Icons.keyboard_arrow_up_rounded,
                color: textMuted, size: 22,
              ),
            ]),
          ),
        ),

        // ── Expanded cart content ───────────────────────────────
        if (_cartExpanded) ...[
          const Divider(height: 1, color: Color(0xFFE8EFE9)),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 220),
            child: _cart.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(20),
                    child: Center(child: Text(
                      _isUrdu ? 'کارٹ خالی ہے' : 'Cart is empty',
                      style: const TextStyle(color: textMuted, fontWeight: FontWeight.w600),
                    )),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                    shrinkWrap: true,
                    itemCount: _cart.length,
                    itemBuilder: (_, i) => _buildCartRow(i),
                  ),
          ),
          const Divider(height: 1, color: Color(0xFFE8EFE9)),

          // Payment type + due date
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Row(children: [
              Expanded(child: _payToggle('cash', _isUrdu ? 'نقد' : 'Cash', const Color(0xFF3B82F6))),
              const SizedBox(width: 8),
              Expanded(child: _payToggle('credit', _isUrdu ? 'ادھار' : 'Credit', const Color(0xFFF59E0B))),
              if (_paymentType == 'credit') ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now().add(const Duration(days: 7)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) setState(() => _dueDate = picked);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.4)),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.calendar_today_rounded, color: Color(0xFFF59E0B), size: 13),
                      const SizedBox(width: 4),
                      Text(
                        _dueDate != null ? _fmtDate(_dueDate!.toIso8601String()) : (_isUrdu ? 'تاریخ' : 'Due'),
                        style: const TextStyle(fontSize: 11, color: Color(0xFFF59E0B), fontWeight: FontWeight.w600),
                      ),
                    ]),
                  ),
                ),
              ],
            ]),
          ),
        ],

        // ── Confirm button ──────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
          child: Row(children: [
            if (hasItems)
              GestureDetector(
                onTap: () => setState(() { _cart.clear(); _cartExpanded = false; }),
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.3)),
                  ),
                  child: const Icon(Icons.delete_sweep_rounded, color: Color(0xFFEF4444), size: 20),
                ),
              ),
            Expanded(
              child: SizedBox(
                height: 46,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _confirmTransaction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: greenAccent, foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(width: 20, height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(
                          hasItems
                              ? '${_isUrdu ? 'تصدیق' : 'Confirm'} · ${fmtRs(_grandTotal)}'
                              : (_isUrdu ? 'کارٹ خالی' : 'Cart Empty'),
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _buildCartRow(int index) {
    final item = _cart[index];
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: cream,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE8EFE9)),
      ),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.itemName,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: textDark),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          Text('${fmtRs(item.pricePerKg)}/kg',
              style: const TextStyle(fontSize: 10, color: textMuted)),
        ])),
        const SizedBox(width: 8),
        // Qty stepper
        GestureDetector(
          onTap: () => setState(() => item.qty = (item.qty - 0.5).clamp(0.5, 999)),
          child: Container(width: 24, height: 24,
              decoration: BoxDecoration(color: greenAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
              child: const Icon(Icons.remove_rounded, size: 14, color: greenAccent)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text('${item.qty}kg',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textDark)),
        ),
        GestureDetector(
          onTap: () => setState(() => item.qty += 0.5),
          child: Container(width: 24, height: 24,
              decoration: BoxDecoration(color: greenAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
              child: const Icon(Icons.add_rounded, size: 14, color: greenAccent)),
        ),
        const SizedBox(width: 10),
        Text(fmtRs(item.lineTotal),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: greenAccent)),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: () => setState(() => _cart.removeAt(index)),
          child: const Icon(Icons.close_rounded, size: 15, color: Color(0xFFEF4444)),
        ),
      ]),
    );
  }

  Widget _payToggle(String type, String label, Color color) {
    final sel = _paymentType == type;
    return GestureDetector(
      onTap: () => setState(() => _paymentType = type),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: sel ? color.withOpacity(0.12) : cream,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: sel ? color : const Color(0xFFE8EFE9), width: sel ? 2 : 1.5),
        ),
        child: Center(child: Text(label,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
                color: sel ? color : textMuted))),
      ),
    );
  }

  void _showParkedSheet() {
    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        decoration: const BoxDecoration(color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(child: Text(_isUrdu ? 'پارک کردہ' : 'Parked Transactions',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: textDark))),
            GestureDetector(onTap: () => Navigator.pop(ctx),
                child: const Icon(Icons.close_rounded, color: textMuted)),
          ]),
          const SizedBox(height: 16),
          ..._parkedTxns.map((p) => ListTile(
            leading: Container(width: 40, height: 40,
              decoration: BoxDecoration(color: const Color(0xFFF59E0B).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.pause_circle_rounded, color: Color(0xFFF59E0B), size: 20)),
            title: Text(p['customer_name'] ?? (_isUrdu ? 'واک-اِن' : 'Walk-in'),
                style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(_fmtDateTime(p['parked_at'])),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              GestureDetector(
                onTap: () async {
                  Navigator.pop(ctx);
                  final d = p['cart_data'];
                  if (d is Map) {
                    setState(() {
                      _selectedCustomer = d['customer'];
                      _paymentType = d['paymentType'] ?? 'cash';
                      _cart = (d['items'] as List? ?? []).map((i) => _CartItem(
                        itemName:   i['itemName'] ?? '',
                        pricePerKg: _toDouble(i['pricePerKg']),
                        vendor:     i['selectedVendor'],
                        qty:        (_toDouble(i['qty'])).clamp(0.5, 999),
                      )).toList();
                      _cartExpanded = true;
                    });
                    await ApiService.deleteParkedTransaction(p['id'].toString());
                    _loadParked();
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: greenAccent, borderRadius: BorderRadius.circular(12)),
                  child: const Text('Resume', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () async {
                  await ApiService.deleteParkedTransaction(p['id'].toString());
                  _loadParked();
                  Navigator.pop(ctx);
                },
                child: const Icon(Icons.delete_rounded, color: Color(0xFFEF4444), size: 20),
              ),
            ]),
          )),
        ]),
      ),
    );
  }
}

// ============================================================
// SCREEN 27 — CUSTOMER SEARCH
// ============================================================
class CustomerSearchScreen extends StatefulWidget {
  final bool isUrdu;
  const CustomerSearchScreen({super.key, this.isUrdu = false});
  @override
  State<CustomerSearchScreen> createState() => _CustomerSearchScreenState();
}

class _CustomerSearchScreenState extends State<CustomerSearchScreen> {
  late bool _isUrdu;
  final _ctrl = TextEditingController();
  List<Map<String, dynamic>> _results = [];
  bool _isSearching = false;

  @override
  void initState() { super.initState(); _isUrdu = widget.isUrdu; }
  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  Future<void> _search(String q) async {
    if (q.length < 2) { setState(() => _results = []); return; }
    setState(() => _isSearching = true);
    final res = await ApiService.managerSearchCustomers(q);
    if (mounted) setState(() { _results = List<Map<String, dynamic>>.from(res['data'] ?? []); _isSearching = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'Select Customer', titleUr: 'گاہک منتخب کریں',
              isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _ctrl, autofocus: true, onChanged: _search,
              decoration: InputDecoration(
                hintText: _isUrdu ? 'نام، فون، آئی ڈی' : 'Search name, phone, ID...',
                prefixIcon: _isSearching
                    ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 16, height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: greenAccent)))
                    : const Icon(Icons.search_rounded, color: textMuted),
                filled: true, fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: greenAccent, width: 2)),
              ),
            ),
          ),
          Expanded(child: ListView(padding: const EdgeInsets.symmetric(horizontal: 16), children: [
            _cTile(Icons.directions_walk_rounded, _isUrdu ? 'واک-اِن' : 'Walk-in', '', textMuted,
                () => Navigator.pop(context, null)),
            const SizedBox(height: 8),
            ..._results.map((c) {
              final balance = _toDouble(c['outstandingBalance']);
              return _cTile(Icons.person_rounded, c['full_name'] ?? '', '${c['unique_id'] ?? ''} · ${c['phone'] ?? ''}',
                  greenAccent, () => Navigator.pop(context, c),
                  trailing: balance > 0
                      ? Text(fmtRs(balance), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFFEF4444)))
                      : null);
            }),
            const SizedBox(height: 8),
            _actionTile(Icons.person_off_rounded, _isUrdu ? 'بغیر ایپ ادھار' : 'Off-App Credit',
                const Color(0xFFF59E0B), () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => const OffAppEntryScreen())); }),
            const SizedBox(height: 8),
            _actionTile(Icons.person_add_rounded, _isUrdu ? 'نیا گاہک' : 'Register New Customer',
                const Color(0xFF3B82F6), () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => const AddRegisteredCustomerScreen())); }),
          ])),
        ]),
      ),
    );
  }

  Widget _cTile(IconData icon, String name, String sub, Color color, VoidCallback onTap, {Widget? trailing}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6)]),
        child: Row(children: [
          Container(width: 42, height: 42,
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
            child: Center(child: Icon(icon, color: color, size: 20))),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textDark)),
            if (sub.isNotEmpty) Text(sub, style: const TextStyle(fontSize: 11, color: textMuted)),
          ])),
          if (trailing != null) trailing,
        ]),
      ),
    );
  }

  Widget _actionTile(IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.3), width: 1.5)),
        child: Row(children: [
          Icon(icon, color: color, size: 22), const SizedBox(width: 12),
          Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: color)),
        ]),
      ),
    );
  }
}

// ============================================================
// SALE CONFIRM SCREEN  (renamed from TransactionConfirmScreen)
// ============================================================
class SaleConfirmScreen extends StatelessWidget {
  final Map<String, dynamic>? customer;
  final List<_CartItem> cart;
  final String paymentType;
  final DateTime? dueDate;
  final double grandTotal;
  final bool isUrdu;

  const SaleConfirmScreen({
    super.key, required this.customer, required this.cart,
    required this.paymentType, required this.dueDate,
    required this.grandTotal, required this.isUrdu,
  });

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'Confirm Sale', titleUr: 'فروخت کی تصدیق',
              isUrdu: isUrdu, onLangToggle: () {}),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                sectionCard(isUrdu ? 'گاہک' : 'Customer', [
                  rowItem(isUrdu ? 'نام' : 'Name',
                      customer?['full_name'] ?? (isUrdu ? 'واک-اِن' : 'Walk-in')),
                  if (customer?['unique_id'] != null) rowItem('ID', customer!['unique_id']),
                ]),
                const SizedBox(height: 12),
                sectionCard(isUrdu ? 'آئٹم' : 'Items',
                  cart.map((item) {
                    final vendorLabel = item.vendor == null
                        ? (isUrdu ? 'وینڈر نہیں' : 'No vendor')
                        : (item.vendor!['isAnonymous'] == true
                            ? (isUrdu ? 'گمنام' : 'Anonymous')
                            : (item.vendor!['full_name'] ?? item.vendor!['vendor_name'] ?? ''));
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(item.itemName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textDark)),
                            Text('${item.qty}kg × ${fmtRs(item.pricePerKg)}/kg',
                                style: const TextStyle(fontSize: 11, color: textMuted)),
                          ])),
                          Text(fmtRs(item.lineTotal),
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textDark)),
                        ]),
                        Row(children: [
                          Icon(Icons.local_shipping_rounded, size: 11, color: textMuted.withOpacity(0.6)),
                          const SizedBox(width: 4),
                          Text(vendorLabel, style: TextStyle(fontSize: 10, color: textMuted.withOpacity(0.8), fontWeight: FontWeight.w600)),
                        ]),
                      ]),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                sectionCard(isUrdu ? 'خلاصہ' : 'Summary', [
                  rowItem(isUrdu ? 'کل رقم' : 'Grand Total', fmtRs(grandTotal)),
                  rowItem(isUrdu ? 'قسم' : 'Type',
                      paymentType == 'cash' ? (isUrdu ? 'نقد' : 'Cash') : (isUrdu ? 'ادھار' : 'Credit')),
                  if (dueDate != null)
                    rowItem(isUrdu ? 'آخری تاریخ' : 'Due Date', _fmtDate(dueDate!.toIso8601String())),
                ]),
                const SizedBox(height: 24),
                Row(children: [
                  Expanded(child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(side: const BorderSide(color: textMuted), foregroundColor: textMuted,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 14)),
                    child: Text(isUrdu ? 'واپس' : 'Back',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  )),
                  const SizedBox(width: 12),
                  Expanded(flex: 2, child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 14)),
                    child: Text(isUrdu ? 'تصدیق کریں' : 'Confirm & Save',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  )),
                ]),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

// ============================================================
// TRANSACTION SUCCESS SCREEN
// ============================================================
class TransactionSuccessScreen extends StatefulWidget {
  final int? txnId;
  final bool isUrdu;
  const TransactionSuccessScreen({super.key, this.txnId, this.isUrdu = false});
  @override
  State<TransactionSuccessScreen> createState() => _TransactionSuccessScreenState();
}

class _TransactionSuccessScreenState extends State<TransactionSuccessScreen> {
  Map<String, dynamic>? _receipt;
  @override
  void initState() { super.initState(); if (widget.txnId != null) _loadReceipt(); }
  Future<void> _loadReceipt() async {
    final res = await ApiService.getTransactionReceipt(widget.txnId!);
    if (res['success'] == true && mounted) setState(() => _receipt = res['data']);
  }
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: widget.isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              const SizedBox(height: 20),
              Container(width: 80, height: 80,
                decoration: BoxDecoration(color: greenAccent.withOpacity(0.15), shape: BoxShape.circle),
                child: const Center(child: Icon(Icons.check_circle_rounded, color: greenAccent, size: 48))),
              const SizedBox(height: 16),
              Text(widget.isUrdu ? 'فروخت محفوظ!' : 'Sale Saved!',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: textDark),
                  textAlign: TextAlign.center),
              const SizedBox(height: 24),
              if (_receipt != null) ...[
                sectionCard(widget.isUrdu ? 'رسید' : 'Receipt', [
                  rowItem('Ref', _receipt!['txn_ref'] ?? '—'),
                  rowItem(widget.isUrdu ? 'کل' : 'Total', fmtRs(_toDouble(_receipt!['total_amount']))),
                  rowItem(widget.isUrdu ? 'قسم' : 'Type', _receipt!['type'] ?? '—'),
                ]),
                const SizedBox(height: 16),
              ],
              const Spacer(),
              Row(children: [
                Expanded(child: OutlinedButton.icon(onPressed: () {},
                  icon: const Icon(Icons.share_rounded, size: 18), label: const Text('WhatsApp'),
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFF25D366)),
                      foregroundColor: const Color(0xFF25D366),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 12)))),
                const SizedBox(width: 10),
                Expanded(child: OutlinedButton.icon(onPressed: () {},
                  icon: const Icon(Icons.picture_as_pdf_rounded, size: 18), label: const Text('PDF'),
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFFEF4444)),
                      foregroundColor: const Color(0xFFEF4444),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 12)))),
              ]),
              const SizedBox(height: 10),
              SizedBox(width: double.infinity,
                child: ElevatedButton(
onPressed: () => Navigator.pop(context),                  style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 14)),
                  child: Text(widget.isUrdu ? 'بند کریں' : 'Close',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                )),
            ]),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// PART 3 of 8: Screens 30-34
// Customer List, Customer Detail, Dues Receipt, Add Customer
// ============================================================

// ============================================================
// SCREEN 30 — MANAGER CUSTOMER LIST
// ============================================================
class ManagerCustomerListScreen extends StatefulWidget {
  final bool isUrdu;
  const ManagerCustomerListScreen({super.key, this.isUrdu = false});
  @override
  State<ManagerCustomerListScreen> createState() => _ManagerCustomerListScreenState();
}

class _ManagerCustomerListScreenState extends State<ManagerCustomerListScreen> {
  late bool _isUrdu;
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _customers = [];
 List<Map<String, dynamic>> _offAppCustomers = [];
  List<Map<String, dynamic>> _walkinSales = [];
  String _search = '';
  String _filter = 'All';
  final _ctrl = TextEditingController();

  @override
  void initState() { super.initState(); _isUrdu = widget.isUrdu; _fetch(); }
  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  Future<void> _fetch() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final res = await ApiService.getManagerCustomers(
        search: _search.isEmpty ? null : _search,
        filter: _filter == 'Inactive' ? 'Inactive' : null,
      );
      final offRes = await ApiService.getManagerOffAppCustomers(search: _search.isEmpty ? null : _search);
      final walkRes = await ApiService.getWalkinSales(search: _search.isEmpty ? null : _search);
      if (!mounted) return;
      setState(() {
        _customers = List<Map<String, dynamic>>.from(res['data'] ?? []);
        _offAppCustomers = List<Map<String, dynamic>>.from(offRes['data'] ?? []);
        _walkinSales     = List<Map<String, dynamic>>.from(walkRes['data'] ?? []);
        _isLoading = false;
        if (res['success'] != true) _error = res['message'];
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _isLoading = false; _error = 'Failed to load'; });
    }
  }

  List<Map<String, dynamic>> get _filtered {
    switch (_filter) {
      case 'Inactive': return _customers.where((c) => c['is_active'] == 0).toList();
      case 'Overdue':  return _customers.where((c) {
        final v = c['isOverdue'];
        return v == 1 || v == true || v?.toString() == '1' || _toDouble(c['outstandingBalance']) > 0;
      }).toList();
      case 'Clear':    return _customers.where((c) => _toDouble(c['outstandingBalance']) <= 0).toList();
      default:         return _customers;
    }
  }

List<Map<String, dynamic>> get _filteredWalkin {
  if (_filter == 'Overdue' || _filter == 'Inactive' || _filter == 'Clear') return [];
  return _walkinSales;
}

  List<Map<String, dynamic>> get _filteredOffApp {
    switch (_filter) {
      case 'Inactive': return [];
      case 'Overdue':  return _offAppCustomers.where((o) =>
          _toDouble(o['balance_due']) > 0 && o['status']?.toString() != 'settled').toList();
      case 'Clear':    return _offAppCustomers.where((o) => _toDouble(o['balance_due']) <= 0).toList();
      default:         return _offAppCustomers;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'Customers', titleUr: 'گاہک',
              isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
              action: GestureDetector(
                onTap: () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddRegisteredCustomerScreen())); _fetch(); },
                child: Container(padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5)),
                  child: const Icon(Icons.person_add_rounded, color: Colors.white, size: 20)),
              )),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              controller: _ctrl, onChanged: (v) { _search = v; _fetch(); },
              decoration: InputDecoration(
                hintText: _isUrdu ? 'تلاش کریں...' : 'Search...',
                prefixIcon: const Icon(Icons.search_rounded, color: textMuted, size: 20),
                filled: true, fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              children: ['All', 'Overdue', 'Clear', 'Inactive', 'Walk-in'].map((f) {
                final sel = _filter == f;
                return GestureDetector(
                  onTap: () { setState(() => _filter = f); _fetch(); },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: sel ? greenAccent : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: sel ? greenAccent : const Color(0xFFE8EFE9), width: 1.5),
                    ),
                    child: Center(child: Text(f, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: sel ? Colors.white : textMuted))),
                  ),
                );
              }).toList()),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: greenAccent))
                : _error != null
                    ? Center(child: Text(_error!, style: const TextStyle(color: textMuted)))
                    : RefreshIndicator(
                        color: greenAccent, onRefresh: _fetch,
                        child: (_filtered.isEmpty && _filteredOffApp.isEmpty)
                            ? Center(child: Text(_isUrdu ? 'کوئی گاہک نہیں' : 'No customers found',
                                style: const TextStyle(color: textMuted, fontWeight: FontWeight.w600)))
                            : ListView.builder(
                                padding: const EdgeInsets.all(16),
                                itemCount: _filtered.length + _filteredOffApp.length + _filteredWalkin.length,                                itemBuilder: (_, i) {
                                  if (i >= _filtered.length + _filteredOffApp.length) {
  final w = _filteredWalkin[i - _filtered.length - _filteredOffApp.length];
  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE8EFE9), width: 1.5),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)],
    ),
    child: Row(children: [
      Container(
        width: 44, height: 44,
        decoration: BoxDecoration(
          color: textMuted.withOpacity(0.1),
          borderRadius: BorderRadius.circular(13),
        ),
        child: const Center(child: Icon(Icons.directions_walk_rounded, color: textMuted, size: 22)),
      ),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(w['txn_ref'] ?? '',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark)),
        Text(w['itemsSummary'] ?? '',
            style: const TextStyle(fontSize: 11, color: textMuted),
            maxLines: 1, overflow: TextOverflow.ellipsis),
        Text(_fmtDateTime(w['created_at']),
            style: const TextStyle(fontSize: 10, color: textMuted)),
      ])),
      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(fmtRs(_toDouble(w['total_amount'])),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textDark)),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: textMuted.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            w['type'] == 'cash' ? 'Cash' : 'Credit',
            style: const TextStyle(fontSize: 9, color: textMuted, fontWeight: FontWeight.w700),
          ),
        ),
      ]),
    ]),
  );
}
if (i >= _filtered.length) {
  final o = _filteredOffApp[i - _filtered.length];
                                    final balance = _toDouble(o['balance_due']);
                                    return GestureDetector(
                                      onTap: () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => OffAppCustomerDetailScreen(offAppId: o['id'] as int, isUrdu: _isUrdu))); _fetch(); },
                                      child: Container(
                                        margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14),
                                        decoration: BoxDecoration(color: const Color(0xFFFFF3CD), borderRadius: BorderRadius.circular(16),
                                            border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.4), width: 1.5),
                                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)]),
                                        child: Row(children: [
                                          Container(width: 44, height: 44,
                                            decoration: BoxDecoration(color: const Color(0xFFF59E0B).withOpacity(0.15), borderRadius: BorderRadius.circular(13)),
                                            child: Center(child: Text((o['full_name'] ?? '?').toString().substring(0, 1).toUpperCase(),
                                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFFF59E0B))))),
                                          const SizedBox(width: 12),
                                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                            Row(children: [
                                              Text(o['full_name'] ?? '', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark)),
                                              const SizedBox(width: 6),
                                              Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(color: const Color(0xFFF59E0B).withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                                                child: const Text('Off-App', style: TextStyle(fontSize: 9, color: Color(0xFFB45309), fontWeight: FontWeight.w700))),
                                            ]),
                                            Text('${o['phone'] ?? 'No phone'} · ${o['area_reference'] ?? ''}',
                                                style: const TextStyle(fontSize: 11, color: textMuted)),
                                          ])),
                                          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                                            Text(fmtRs(balance), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800,
                                                color: balance > 0 ? const Color(0xFFEF4444) : greenAccent)),
                                            const Icon(Icons.chevron_right_rounded, color: textMuted, size: 16),
                                          ]),
                                        ]),
                                      ),
                                    );
                                  }
                                  final c = _filtered[i];
                                  final balance = _toDouble(c['outstandingBalance']);
                                  final overdue = c['isOverdue'] == 1 || c['isOverdue'] == true;
                                  return GestureDetector(
                                    onTap: () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => ManagerCustomerDetailScreen(customerId: c['id'] as int, isUrdu: _isUrdu))); _fetch(); },
                                    child: Container(
                                      margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: overdue ? const Color(0xFFFEF2F2) : Colors.white,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(color: overdue ? const Color(0xFFEF4444).withOpacity(0.3) : const Color(0xFFE8EFE9), width: 1.5),
                                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)],
                                      ),
                                      child: Row(children: [
                                        Container(width: 44, height: 44,
                                          decoration: BoxDecoration(color: (overdue ? const Color(0xFFEF4444) : greenAccent).withOpacity(0.12), borderRadius: BorderRadius.circular(13)),
                                          child: Center(child: Text((c['full_name'] ?? '?').toString().substring(0, 1).toUpperCase(),
                                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: overdue ? const Color(0xFFEF4444) : greenAccent)))),
                                        const SizedBox(width: 12),
                                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                          Row(children: [
                                            Text(c['full_name'] ?? '', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark)),
                                            if (overdue) ...[
                                              const SizedBox(width: 6),
                                              Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(color: const Color(0xFFEF4444).withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
                                                child: const Text('Overdue', style: TextStyle(fontSize: 9, color: Color(0xFFEF4444), fontWeight: FontWeight.w700))),
                                            ],
                                          ]),
                                          Text('${c['unique_id'] ?? ''} · Last: ${_fmtDate(c['lastTxnDate'])}', style: const TextStyle(fontSize: 11, color: textMuted)),
                                        ])),
                                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                                          Text(fmtRs(balance), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: balance > 0 ? const Color(0xFFEF4444) : greenAccent)),
                                          const Icon(Icons.chevron_right_rounded, color: textMuted, size: 16),
                                        ]),
                                      ]),
                                    ),
                                  );
                                },
                              ),
                      ),
          ),
        ]),
      ),
    );
  }
}

// ============================================================
// SCREEN 31 — MANAGER CUSTOMER DETAIL
// ============================================================
class ManagerCustomerDetailScreen extends StatefulWidget {
  final int customerId;
  final bool isUrdu;
  const ManagerCustomerDetailScreen({super.key, required this.customerId, this.isUrdu = false});
  @override
  State<ManagerCustomerDetailScreen> createState() => _ManagerCustomerDetailScreenState();
}

class _ManagerCustomerDetailScreenState extends State<ManagerCustomerDetailScreen> {
  late bool _isUrdu;
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic>? _customer;
  List<Map<String, dynamic>> _purchases = [];
  List<Map<String, dynamic>> _payments  = [];
  int _tabIndex = 0;

  @override
  void initState() { super.initState(); _isUrdu = widget.isUrdu; _fetch(); }

  Future<void> _fetch() async {
    setState(() { _isLoading = true; _error = null; });
    final res = await ApiService.getManagerCustomerDetail(widget.customerId);
    if (!mounted) return;
    if (res['success'] == true) {
      final d = res['data'];
      setState(() {
        _customer  = d['customer'];
        _purchases = List<Map<String, dynamic>>.from(d['purchases'] ?? []);
        _payments  = List<Map<String, dynamic>>.from(d['payments']  ?? []);
        _isLoading = false;
      });
    } else { setState(() { _error = res['message']; _isLoading = false; }); }
  }

  @override
  Widget build(BuildContext context) {
    final balance = _toDouble(_customer?['outstandingBalance']);
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context,
              titleEn: _customer?['full_name'] ?? 'Customer', titleUr: _customer?['full_name'] ?? 'گاہک',
              isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          if (_isLoading) const Expanded(child: Center(child: CircularProgressIndicator(color: greenAccent)))
          else if (_error != null) Expanded(child: Center(child: Text(_error!)))
          else ...[
            Container(
              margin: const EdgeInsets.all(16), padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [greenDark, greenMid], begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(20)),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_customer!['full_name'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                  Text(_customer!['unique_id'] ?? '', style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12)),
                  const SizedBox(height: 8),
                  Text(fmtRs(balance), style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
                  Text(_isUrdu ? 'بقایا' : 'Outstanding', style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 11)),
                ])),
                Column(children: [
                  _actionBtn(Icons.payments_rounded, _isUrdu ? 'ادائیگی' : 'Payment', greenAccent, () => _showPaymentSheet()),
                  const SizedBox(height: 8),
                  _actionBtn(Icons.receipt_long_rounded, _isUrdu ? 'رسید' : 'Receipt', const Color(0xFF3B82F6),
                      () => Navigator.push(context, MaterialPageRoute(builder: (_) => DuesReceiptScreen(customerId: widget.customerId, isUrdu: _isUrdu)))),
                ]),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                _tab(0, _isUrdu ? 'خریداری' : 'Purchases'), const SizedBox(width: 8),
                _tab(1, _isUrdu ? 'ادائیگیاں' : 'Payments'),
              ]),
            ),
            const SizedBox(height: 12),
            Expanded(child: RefreshIndicator(color: greenAccent, onRefresh: _fetch,
              child: _tabIndex == 0 ? _buildPurchasesList() : _buildPaymentsList())),
          ],
        ]),
      ),
    );
  }

  Widget _tab(int index, String label) {
    final sel = _tabIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _tabIndex = index),
      child: AnimatedContainer(duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: sel ? greenAccent : Colors.white, borderRadius: BorderRadius.circular(20),
          border: Border.all(color: sel ? greenAccent : const Color(0xFFE8EFE9), width: 1.5)),
        child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: sel ? Colors.white : textMuted))),
    );
  }

  Widget _actionBtn(IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: Colors.white, size: 16), const SizedBox(width: 4),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
      ));
  }

  Widget _buildPurchasesList() {
    if (_purchases.isEmpty) return Center(child: Text(_isUrdu ? 'کوئی خریداری نہیں' : 'No purchases', style: const TextStyle(color: textMuted, fontWeight: FontWeight.w600)));
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), itemCount: _purchases.length,
      itemBuilder: (_, i) {
        final t = _purchases[i]; final amt = _toDouble(t['total_amount']); final isPaid = t['status'] == 'paid';
        return Container(
          margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6)]),
          child: Row(children: [
            Container(width: 40, height: 40, decoration: BoxDecoration(color: (isPaid ? greenAccent : const Color(0xFFF59E0B)).withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
              child: Icon(isPaid ? Icons.check_circle_rounded : Icons.pending_rounded, color: isPaid ? greenAccent : const Color(0xFFF59E0B), size: 20)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t['txn_ref'] ?? '', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textDark)),
              Text(t['itemsSummary'] ?? '', style: const TextStyle(fontSize: 10, color: textMuted), maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(_fmtDateTime(t['created_at']), style: const TextStyle(fontSize: 10, color: textMuted)),
            ])),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(fmtRs(amt), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: isPaid ? textDark : const Color(0xFFEF4444))),
              Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: (isPaid ? greenAccent : const Color(0xFFF59E0B)).withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
                child: Text(t['status'] ?? '', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: isPaid ? greenAccent : const Color(0xFFF59E0B)))),
            ]),
          ]),
        );
      });
  }

  Widget _buildPaymentsList() {
    if (_payments.isEmpty) return Center(child: Text(_isUrdu ? 'کوئی ادائیگی نہیں' : 'No payments', style: const TextStyle(color: textMuted, fontWeight: FontWeight.w600)));
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), itemCount: _payments.length,
      itemBuilder: (_, i) {
        final p = _payments[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6)]),
          child: Row(children: [
            Container(width: 40, height: 40, decoration: BoxDecoration(color: greenAccent.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.payments_rounded, color: greenAccent, size: 20)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(fmtRs(_toDouble(p['amount'])), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textDark)),
              Text('By: ${p['receivedByName'] ?? '—'}', style: const TextStyle(fontSize: 10, color: textMuted)),
              Text(_fmtDateTime(p['paid_at']), style: const TextStyle(fontSize: 10, color: textMuted)),
            ])),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('Before: ${fmtRs(_toDouble(p['balance_before']))}', style: const TextStyle(fontSize: 10, color: textMuted)),
              Text('After: ${fmtRs(_toDouble(p['balance_after']))}', style: const TextStyle(fontSize: 10, color: greenAccent, fontWeight: FontWeight.w700)),
            ]),
          ]),
        );
      });
  }

  void _showPaymentSheet() {
    final amtCtrl = TextEditingController(); final notesCtrl = TextEditingController();
    bool saving = false; final balance = _toDouble(_customer?['outstandingBalance']);
    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(builder: (ctx, set) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(child: Text(_isUrdu ? 'ادائیگی درج کریں' : 'Record Payment', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: textDark))),
              GestureDetector(onTap: () => Navigator.pop(ctx), child: const Icon(Icons.close_rounded, color: textMuted)),
            ]),
            const SizedBox(height: 8),
            Container(padding: const EdgeInsets.all(10), margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(10)),
              child: Row(children: [
                const Icon(Icons.info_outline_rounded, color: Color(0xFFEF4444), size: 16), const SizedBox(width: 8),
                Text('${_isUrdu ? 'بقایا:' : 'Outstanding:'} ${fmtRs(balance)}',
                    style: const TextStyle(fontSize: 13, color: Color(0xFFEF4444), fontWeight: FontWeight.w700)),
              ])),
            _sheetField(amtCtrl, _isUrdu ? 'رقم' : 'Amount (Rs)', Icons.currency_rupee_rounded, keyboard: TextInputType.number),
            const SizedBox(height: 10),
            _sheetField(notesCtrl, _isUrdu ? 'نوٹ' : 'Notes (optional)', Icons.notes_rounded),
            const SizedBox(height: 16),
            SizedBox(width: double.infinity, height: 52,
              child: ElevatedButton(
                onPressed: saving ? null : () async {
                  final amt = double.tryParse(amtCtrl.text.trim()); if (amt == null || amt <= 0) return;
                  set(() => saving = true);
                  final res = await ApiService.managerRecordPayment(customerId: widget.customerId, amount: amt, notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim());
                  set(() => saving = false); if (!mounted) return;
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['success'] == true ? (_isUrdu ? 'ادائیگی محفوظ!' : 'Payment recorded!') : res['message'] ?? 'Error'), backgroundColor: res['success'] == true ? greenAccent : const Color(0xFFEF4444)));
                  if (res['success'] == true) _fetch();
                },
                style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                child: saving ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                    : Text(_isUrdu ? 'محفوظ کریں' : 'Save Payment', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              )),
          ]),
        ),
      )));
  }

  Widget _sheetField(TextEditingController ctrl, String label, IconData icon, {TextInputType keyboard = TextInputType.text}) {
    return TextField(controller: ctrl, keyboardType: keyboard,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon, size: 18, color: textMuted), filled: true, fillColor: cream,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: greenAccent, width: 2))));
  }
}

// ============================================================
// SCREEN 33 — DUES RECEIPT SCREEN
// ============================================================
class DuesReceiptScreen extends StatefulWidget {
  final int customerId; final bool isUrdu;
  const DuesReceiptScreen({super.key, required this.customerId, this.isUrdu = false});
  @override State<DuesReceiptScreen> createState() => _DuesReceiptScreenState();
}
class _DuesReceiptScreenState extends State<DuesReceiptScreen> {
  late bool _isUrdu; bool _isLoading = true; Map<String, dynamic>? _data;
  @override void initState() { super.initState(); _isUrdu = widget.isUrdu; _fetch(); }
  Future<void> _fetch() async {
    final res = await ApiService.getManagerCustomerReceipt(widget.customerId);
    if (mounted && res['success'] == true) setState(() { _data = res['data']; _isLoading = false; });
  }
  @override
  Widget build(BuildContext context) {
    return Directionality(textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'Dues Receipt', titleUr: 'بقایا رسید', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          _isLoading ? const Expanded(child: Center(child: CircularProgressIndicator(color: greenAccent)))
              : Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(children: [
                  if (_data != null) ...[
                    sectionCard(_isUrdu ? 'گاہک' : 'Customer', [
                      rowItem(_isUrdu ? 'نام' : 'Name', _data!['customer']?['full_name'] ?? ''),
                      rowItem('ID', _data!['customer']?['unique_id'] ?? ''),
                      rowItem(_isUrdu ? 'بقایا' : 'Outstanding', fmtRs(_toDouble(_data!['customer']?['outstandingBalance']))),
                    ]),
                    const SizedBox(height: 12),
                    sectionCard(_isUrdu ? 'غیر ادا' : 'Unpaid Transactions',
                      (_data!['unpaid_transactions'] as List? ?? []).map((t) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(children: [
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(t['txn_ref'] ?? '', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textDark)),
                            Text(_fmtDate(t['created_at']), style: const TextStyle(fontSize: 10, color: textMuted)),
                          ])),
                          Text(fmtRs(_toDouble(t['balance_due'])), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFFEF4444))),
                        ]),
                      )).toList()),
                    const SizedBox(height: 20),
                    Row(children: [
                      Expanded(child: OutlinedButton.icon(onPressed: () {}, icon: const Icon(Icons.share_rounded, size: 18), label: const Text('WhatsApp'),
                          style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFF25D366)), foregroundColor: const Color(0xFF25D366), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))))),
                      const SizedBox(width: 10),
                      Expanded(child: OutlinedButton.icon(onPressed: () {}, icon: const Icon(Icons.picture_as_pdf_rounded, size: 18), label: const Text('PDF'),
                          style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFFEF4444)), foregroundColor: const Color(0xFFEF4444), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))))),
                    ]),
                  ],
                ]))),
        ])));
  }
}

// ============================================================
// SCREEN 34 — ADD REGISTERED CUSTOMER
// ============================================================
class AddRegisteredCustomerScreen extends StatefulWidget {
  const AddRegisteredCustomerScreen({super.key});
  @override State<AddRegisteredCustomerScreen> createState() => _AddRegisteredCustomerScreenState();
}
class _AddRegisteredCustomerScreenState extends State<AddRegisteredCustomerScreen> {
  bool _isUrdu = false; bool _isSaving = false;
  final _nameCtrl = TextEditingController(); final _phoneCtrl = TextEditingController();
  final _nickCtrl = TextEditingController(); final _noteCtrl  = TextEditingController();
  @override void dispose() { _nameCtrl.dispose(); _phoneCtrl.dispose(); _nickCtrl.dispose(); _noteCtrl.dispose(); super.dispose(); }
  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty || _phoneCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_isUrdu ? 'نام اور فون ضروری' : 'Name and phone required'), backgroundColor: const Color(0xFFEF4444)));
      return;
    }
    setState(() => _isSaving = true);
    final res = await ApiService.addRegisteredCustomer(fullName: _nameCtrl.text.trim(), phone: _phoneCtrl.text.trim(),
        nickname: _nickCtrl.text.trim().isEmpty ? null : _nickCtrl.text.trim(),
        referenceNote: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim());
    setState(() => _isSaving = false); if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['success'] == true ? (_isUrdu ? 'گاہک شامل!' : 'Customer added!') : res['message'] ?? 'Error'), backgroundColor: res['success'] == true ? greenAccent : const Color(0xFFEF4444)));
    if (res['success'] == true) Navigator.pop(context);
  }
  @override
  Widget build(BuildContext context) {
    return Directionality(textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'Add Customer', titleUr: 'گاہک شامل', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(children: [
            _f(_nameCtrl, _isUrdu ? 'پورا نام *' : 'Full Name *', Icons.person_rounded),
            const SizedBox(height: 10),
            _f(_phoneCtrl, _isUrdu ? 'فون *' : 'Phone *', Icons.phone_rounded, keyboard: TextInputType.phone),
            const SizedBox(height: 10),
            _f(_nickCtrl, _isUrdu ? 'عرف نام' : 'Nickname', Icons.store_rounded),
            const SizedBox(height: 10),
            _f(_noteCtrl, _isUrdu ? 'نوٹ' : 'Reference Note', Icons.notes_rounded),
            const SizedBox(height: 24),
            SizedBox(width: double.infinity, height: 52, child: ElevatedButton(
              onPressed: _isSaving ? null : _save,
              style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              child: _isSaving ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                  : Text(_isUrdu ? 'شامل کریں' : 'Add Customer', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            )),
          ]))),
        ])));
  }
  Widget _f(TextEditingController ctrl, String label, IconData icon, {TextInputType keyboard = TextInputType.text}) =>
    TextField(controller: ctrl, keyboardType: keyboard,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon, size: 18, color: textMuted), filled: true, fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: greenAccent, width: 2))));
}

// ============================================================
// PART 4 of 8: Screens 35-37
// Off-App Entry, Off-App Customer Detail, Link Off-App
// ============================================================

// ============================================================
// SCREEN 35 — OFF-APP CREDIT ENTRY
// (Uses its own _OffCartItem model with vegetable dropdown)
// ============================================================
class _OffItemRow {
  final nameCtrl  = TextEditingController();
  final qtyCtrl   = TextEditingController();
  final priceCtrl = TextEditingController();
  double get qty       => double.tryParse(qtyCtrl.text.trim())   ?? 0;
  double get price     => double.tryParse(priceCtrl.text.trim())  ?? 0;
  double get lineTotal => qty * price;
  bool   get isValid   => nameCtrl.text.trim().isNotEmpty && qty > 0 && price > 0;
}

class OffAppEntryScreen extends StatefulWidget {
  const OffAppEntryScreen({super.key});
  @override State<OffAppEntryScreen> createState() => _OffAppEntryScreenState();
}

class _OffAppEntryScreenState extends State<OffAppEntryScreen> {
  bool _isUrdu = false;
  bool _isSaving = false;
  final _nameCtrl  = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _nickCtrl  = TextEditingController();
  final _areaCtrl  = TextEditingController();
  final _notesCtrl = TextEditingController();
  List<_OffItemRow> _items = [];
  DateTime? _dueDate;

  // Vendor for the whole sale (applies to all items)
  Map<String, dynamic>? _selectedVendor;

  @override
  void initState() {
    super.initState();
    _items.add(_OffItemRow());
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _phoneCtrl.dispose(); _nickCtrl.dispose();
    _areaCtrl.dispose(); _notesCtrl.dispose();
    super.dispose();
  }

  double get _total => _items.fold(0, (s, i) => s + i.lineTotal);

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_isUrdu ? 'نام ضروری' : 'Name required'),
        backgroundColor: const Color(0xFFEF4444),
      ));
      return;
    }
    setState(() => _isSaving = true);
    final res = await ApiService.addOffAppCustomer(
      fullName:      _nameCtrl.text.trim(),
      phone:         _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
      nickname:      _nickCtrl.text.trim().isEmpty  ? null : _nickCtrl.text.trim(),
      areaReference: _areaCtrl.text.trim().isEmpty  ? null : _areaCtrl.text.trim(),
      items: _items.where((r) => r.isValid).map((r) => {
        'itemName':   r.nameCtrl.text.trim(),
        'qty':        r.qty,
        'pricePerKg': r.price,
        'lineTotal':  r.lineTotal,
        if (_selectedVendor != null && _selectedVendor!['isAnonymous'] != true)
          'vendorId': _selectedVendor!['id'],
        'vendorName': _selectedVendor == null
            ? 'Anonymous'
            : (_selectedVendor!['isAnonymous'] == true
                ? 'Anonymous'
                : (_selectedVendor!['full_name'] ?? _selectedVendor!['vendor_name'] ?? 'Anonymous')),
      }).toList(),
      totalAmount: _total,
      dueDate:     _dueDate?.toIso8601String().split('T')[0],
      notes:       _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    );
    setState(() => _isSaving = false);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(res['success'] == true
          ? (_isUrdu ? 'محفوظ!' : 'Saved!')
          : res['message'] ?? 'Error'),
      backgroundColor: res['success'] == true ? greenAccent : const Color(0xFFEF4444),
    ));
    if (res['success'] == true) Navigator.pop(context);
  }

  Widget _card(String title, List<Widget> children) => Container(
    width: double.infinity, padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)]),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textDark)),
      const SizedBox(height: 12),
      ...children,
    ]));

  Widget _f(TextEditingController ctrl, String label, IconData icon,
      {TextInputType keyboard = TextInputType.text}) =>
    TextField(controller: ctrl, keyboardType: keyboard,
      decoration: InputDecoration(labelText: label,
        prefixIcon: Icon(icon, size: 18, color: textMuted),
        filled: true, fillColor: cream,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: greenAccent, width: 2))));

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'Off-App Credit Entry',
              titleUr: 'بغیر ایپ ادھار', isUrdu: _isUrdu,
              onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          Expanded(child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(children: [

              // ── Customer Info ────────────────────────────────
              _card(_isUrdu ? 'گاہک معلومات' : 'Customer Info', [
                _f(_nameCtrl, _isUrdu ? 'پورا نام *' : 'Full Name *', Icons.person_rounded),
                const SizedBox(height: 10),
                _f(_phoneCtrl, _isUrdu ? 'فون' : 'Phone (optional)', Icons.phone_rounded, keyboard: TextInputType.phone),
                const SizedBox(height: 10),
                _f(_nickCtrl, _isUrdu ? 'عرف نام' : 'Nickname', Icons.store_rounded),
                const SizedBox(height: 10),
                _f(_areaCtrl, _isUrdu ? 'علاقہ' : 'Area / Reference', Icons.location_on_rounded),
              ]),
              const SizedBox(height: 12),

              // ── Vendor for this sale ─────────────────────────
              _card(_isUrdu ? 'وینڈر (اختیاری)' : 'Vendor (optional)', [
                Text(
                  _isUrdu
                      ? 'اس فروخت کا وینڈر منتخب کریں'
                      : 'Select which vendor\'s stock you\'re selling',
                  style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                _InlineVendorPicker(
                  isUrdu: _isUrdu,
                  selectedVendor: _selectedVendor,
                  onSelected: (v) => setState(() => _selectedVendor = v),
                ),
              ]),
              const SizedBox(height: 12),

              // ── Purchase Items ───────────────────────────────
              _card(_isUrdu ? 'خریداری' : 'Purchase Items', [
                ..._items.asMap().entries.map((entry) {
                  final i   = entry.key;
                  final row = entry.value;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: cream, borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE8EFE9)),
                    ),
                    child: Row(children: [
                      // Item name
                      Expanded(flex: 3, child: TextField(
                        controller: row.nameCtrl,
                        style: const TextStyle(fontSize: 13),
                        decoration: InputDecoration(
                          hintText: _isUrdu ? 'آئٹم نام' : 'Item name',
                          border: InputBorder.none, isDense: true,
                        ),
                        onChanged: (_) => setState(() {}),
                      )),
                      Container(width: 1, height: 30, color: const Color(0xFFE8EFE9)),
                      // Qty
                      Expanded(flex: 2, child: TextField(
                        controller: row.qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        style: const TextStyle(fontSize: 13),
                        textAlign: TextAlign.center,
                        decoration: InputDecoration(
                          hintText: _isUrdu ? 'کلو' : 'Qty kg',
                          border: InputBorder.none, isDense: true,
                        ),
                        onChanged: (_) => setState(() {}),
                      )),
                      Container(width: 1, height: 30, color: const Color(0xFFE8EFE9)),
                      // Price
                      Expanded(flex: 2, child: TextField(
                        controller: row.priceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        style: const TextStyle(fontSize: 13),
                        textAlign: TextAlign.center,
                        decoration: InputDecoration(
                          hintText: _isUrdu ? 'قیمت' : 'Rs/kg',
                          border: InputBorder.none, isDense: true,
                        ),
                        onChanged: (_) => setState(() {}),
                      )),
                      // Line total label
                      if (row.isValid) ...[
                        Container(width: 1, height: 30, color: const Color(0xFFE8EFE9)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(fmtRs(row.lineTotal),
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: greenAccent)),
                        ),
                      ],
                      GestureDetector(
                        onTap: _items.length > 1 ? () => setState(() => _items.removeAt(i)) : null,
                        child: Icon(Icons.remove_circle_rounded,
                          color: _items.length > 1 ? const Color(0xFFEF4444) : const Color(0xFFE8EFE9),
                          size: 20),
                      ),
                    ]),
                  );
                }).toList(),

                // Column headers hint
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(children: [
                    Expanded(flex: 3, child: Text(_isUrdu ? 'آئٹم' : 'Item',
                        style: const TextStyle(fontSize: 9, color: textMuted), textAlign: TextAlign.center)),
                    Expanded(flex: 2, child: Text(_isUrdu ? 'کلو' : 'Qty kg',
                        style: const TextStyle(fontSize: 9, color: textMuted), textAlign: TextAlign.center)),
                    Expanded(flex: 2, child: Text(_isUrdu ? 'قیمت' : 'Rs/kg',
                        style: const TextStyle(fontSize: 9, color: textMuted), textAlign: TextAlign.center)),
                    const SizedBox(width: 24),
                  ]),
                ),

                GestureDetector(
                  onTap: () => setState(() => _items.add(_OffItemRow())),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: greenAccent.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: greenAccent.withOpacity(0.3), width: 1.5),
                    ),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Icon(Icons.add_rounded, color: greenAccent, size: 18),
                      const SizedBox(width: 6),
                      Text(_isUrdu ? 'آئٹم شامل' : 'Add Item',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: greenAccent)),
                    ]),
                  ),
                ),
                const SizedBox(height: 10),
                Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Text(_isUrdu ? 'کل: ' : 'Total: ',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textDark)),
                  Text(fmtRs(_total),
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: greenAccent)),
                ]),
              ]),
              const SizedBox(height: 12),

              // ── Additional Details ───────────────────────────
              _card(_isUrdu ? 'اضافی تفصیل' : 'Additional Details', [
                GestureDetector(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now().add(const Duration(days: 7)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) setState(() => _dueDate = picked);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB), borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.4)),
                    ),
                    child: Row(children: [
                      const Icon(Icons.calendar_today_rounded, color: Color(0xFFF59E0B), size: 18),
                      const SizedBox(width: 8),
                      Text(
                        _dueDate != null
                            ? '${_isUrdu ? 'تاریخ:' : 'Due:'} ${_fmtDate(_dueDate!.toIso8601String())}'
                            : (_isUrdu ? 'آخری تاریخ' : 'Set due date (optional)'),
                        style: const TextStyle(fontSize: 13, color: Color(0xFFF59E0B), fontWeight: FontWeight.w600),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 10),
                _f(_notesCtrl, _isUrdu ? 'نوٹ' : 'Notes', Icons.notes_rounded),
              ]),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity, height: 52,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: greenAccent, foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _isSaving
                      ? const SizedBox(width: 22, height: 22,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                      : Text(_isUrdu ? 'محفوظ کریں' : 'Save Record',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 30),
            ]),
          )),
        ]),
      ),
    );
  }
}

// ============================================================
// SCREEN 36 — OFF-APP CUSTOMER DETAIL
// ============================================================
class OffAppCustomerDetailScreen extends StatefulWidget {
  final int offAppId; final bool isUrdu;
  const OffAppCustomerDetailScreen({super.key, required this.offAppId, this.isUrdu = false});
  @override State<OffAppCustomerDetailScreen> createState() => _OffAppCustomerDetailScreenState();
}
class _OffAppCustomerDetailScreenState extends State<OffAppCustomerDetailScreen> {
  late bool _isUrdu; bool _isLoading = true; Map<String, dynamic>? _data;
  @override void initState() { super.initState(); _isUrdu = widget.isUrdu; _fetch(); }
  Future<void> _fetch() async {
    setState(() => _isLoading = true);
    final res = await ApiService.getOffAppCustomerDetail(widget.offAppId);
    if (mounted && res['success'] == true) setState(() { _data = res['data']; _isLoading = false; });
    else setState(() => _isLoading = false);
  }
  void _showPaymentSheet() {
    final amtCtrl = TextEditingController(); bool saving = false;
    final balance = _toDouble(_data?['balance_due']);
    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(builder: (ctx, set) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [Expanded(child: Text(_isUrdu ? 'ادائیگی' : 'Record Payment', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: textDark))),
              GestureDetector(onTap: () => Navigator.pop(ctx), child: const Icon(Icons.close_rounded, color: textMuted))]),
            const SizedBox(height: 8),
            Container(padding: const EdgeInsets.all(10), margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(10)),
              child: Row(children: [const Icon(Icons.info_outline_rounded, color: Color(0xFFEF4444), size: 16), const SizedBox(width: 8),
                Text('${_isUrdu ? 'بقایا:' : 'Outstanding:'} ${fmtRs(balance)}', style: const TextStyle(fontSize: 13, color: Color(0xFFEF4444), fontWeight: FontWeight.w700))])),
            TextField(controller: amtCtrl, keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: _isUrdu ? 'رقم' : 'Amount (Rs)', prefixIcon: const Icon(Icons.currency_rupee_rounded, size: 18, color: textMuted), filled: true, fillColor: cream,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: greenAccent, width: 2)))),
            const SizedBox(height: 16),
            SizedBox(width: double.infinity, height: 52, child: ElevatedButton(
              onPressed: saving ? null : () async {
                final amt = double.tryParse(amtCtrl.text.trim()); if (amt == null || amt <= 0) return;
                set(() => saving = true);
                final res = await ApiService.addOffAppPayment(offAppId: widget.offAppId, amount: amt);
                set(() => saving = false); if (!mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['success'] == true ? (_isUrdu ? 'محفوظ!' : 'Payment recorded!') : res['message'] ?? 'Error'), backgroundColor: res['success'] == true ? greenAccent : const Color(0xFFEF4444)));
                if (res['success'] == true) _fetch();
              },
              style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              child: saving ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                  : Text(_isUrdu ? 'محفوظ' : 'Save Payment', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)))),
          ])))));
  }
  @override
  Widget build(BuildContext context) {
    final balance = _toDouble(_data?['balance_due']); final status = _data?['status']?.toString() ?? 'active';
    return Directionality(textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: _data?['full_name'] ?? 'Off-App Customer', titleUr: _data?['full_name'] ?? 'گاہک', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          _isLoading ? const Expanded(child: Center(child: CircularProgressIndicator(color: greenAccent)))
              : Expanded(child: RefreshIndicator(color: greenAccent, onRefresh: _fetch,
                  child: SingleChildScrollView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(16),
                    child: Column(children: [
                      Container(padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: const Color(0xFFFFF3CD), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.5))),
                        child: Row(children: [
                          const Icon(Icons.person_off_rounded, color: Color(0xFFF59E0B), size: 22), const SizedBox(width: 10),
                          Expanded(child: Text(_isUrdu ? '⚠ ایپ پر رجسٹرڈ نہیں' : '⚠ Not on the app', style: const TextStyle(color: Color(0xFFB45309), fontSize: 13, fontWeight: FontWeight.w700))),
                          GestureDetector(onTap: () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => LinkOffAppCustomerScreen(offAppId: widget.offAppId, isUrdu: _isUrdu))); _fetch(); },
                            child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(color: const Color(0xFFF59E0B), borderRadius: BorderRadius.circular(10)),
                              child: Text(_isUrdu ? 'لنک' : 'Link', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)))),
                        ])),
                      const SizedBox(height: 14),
                      Container(padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFEF4444), Color(0xFFDC2626)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(20)),
                        child: Row(children: [
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(_data!['full_name'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                            if (_data!['phone'] != null) Text(_data!['phone'], style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12)),
                            const SizedBox(height: 8),
                            Text(fmtRs(balance), style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
                            Text(_isUrdu ? 'بقایا' : 'Outstanding', style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 11)),
                          ])),
                          Column(children: [
                            ElevatedButton(onPressed: _showPaymentSheet, style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFFEF4444), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                              child: Text(_isUrdu ? 'ادائیگی' : 'Payment', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
                            if (status == 'active') ...[
                              const SizedBox(height: 8),
                              GestureDetector(onTap: () async { await ApiService.markOffAppSettled(widget.offAppId); _fetch(); },
                                child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white.withOpacity(0.4))),
                                  child: Text(_isUrdu ? 'ادا' : 'Settled', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)))),
                            ],
                          ]),
                        ])),
                      const SizedBox(height: 14),
                      sectionCard(_isUrdu ? 'خلاصہ' : 'Summary', [
                        rowItem(_isUrdu ? 'کل ادھار' : 'Total Credit', fmtRs(_toDouble(_data!['total_credit']))),
                        rowItem(_isUrdu ? 'کل ادا' : 'Total Paid', fmtRs(_toDouble(_data!['total_paid']))),
                        rowItem(_isUrdu ? 'بقایا' : 'Balance Due', fmtRs(balance)),
                        rowItem(_isUrdu ? 'حیثیت' : 'Status', status.toUpperCase()),
                        if (_data!['due_date'] != null) rowItem(_isUrdu ? 'تاریخ' : 'Due Date', _fmtDate(_data!['due_date'])),
                        if (_data!['notes'] != null && _data!['notes'].toString().isNotEmpty) rowItem(_isUrdu ? 'نوٹ' : 'Notes', _data!['notes']),
                      ]),
                      const SizedBox(height: 14),
                      Align(alignment: Alignment.centerLeft, child: Text(_isUrdu ? 'خریداری' : 'Purchase History', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark))),
                      const SizedBox(height: 8),
                      ...(_data!['purchases'] as List? ?? []).map((p) => Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6)]),
                        child: Row(children: [
                          Container(width: 38, height: 38, decoration: BoxDecoration(color: const Color(0xFFF59E0B).withOpacity(0.12), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.shopping_basket_rounded, color: Color(0xFFF59E0B), size: 18)),
                          const SizedBox(width: 10),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(p['items_summary'] ?? '', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textDark)),
                            Text(_fmtDate(p['created_at']), style: const TextStyle(fontSize: 10, color: textMuted)),
                          ])),
                          Text(fmtRs(_toDouble(p['total_amount'])), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFFEF4444))),
                        ]))),
                      const SizedBox(height: 14),
                      Align(alignment: Alignment.centerLeft, child: Text(_isUrdu ? 'ادائیگی تاریخ' : 'Payment History', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark))),
                      const SizedBox(height: 8),
                      ...(_data!['payments'] as List? ?? []).isEmpty
                          ? [Center(child: Padding(padding: const EdgeInsets.all(12), child: Text(_isUrdu ? 'کوئی ادائیگی نہیں' : 'No payments yet', style: const TextStyle(color: textMuted))))]
                          : (_data!['payments'] as List).map((p) => Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6)]),
                              child: Row(children: [
                                Container(width: 38, height: 38, decoration: BoxDecoration(color: greenAccent.withOpacity(0.12), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.payments_rounded, color: greenAccent, size: 18)),
                                const SizedBox(width: 10),
                                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(fmtRs(_toDouble(p['amount'])), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textDark)),
                                  Text(_fmtDateTime(p['paid_at']), style: const TextStyle(fontSize: 10, color: textMuted)),
                                ])),
                                Text('After: ${fmtRs(_toDouble(p['balance_after']))}', style: const TextStyle(fontSize: 10, color: greenAccent, fontWeight: FontWeight.w700)),
                              ]))),
                      const SizedBox(height: 30),
                    ])))),
        ])));
  }
}

// ============================================================
// SCREEN 37 — LINK OFF-APP TO APP ACCOUNT
// ============================================================
class LinkOffAppCustomerScreen extends StatefulWidget {
  final int offAppId; final bool isUrdu;
  const LinkOffAppCustomerScreen({super.key, required this.offAppId, this.isUrdu = false});
  @override State<LinkOffAppCustomerScreen> createState() => _LinkOffAppCustomerScreenState();
}
class _LinkOffAppCustomerScreenState extends State<LinkOffAppCustomerScreen> {
  late bool _isUrdu;
  final _ctrl = TextEditingController();
  List<Map<String, dynamic>> _results = [];
  Map<String, dynamic>? _selected;
  bool _isLinking = false; bool _isSearching = false;
  @override void initState() { super.initState(); _isUrdu = widget.isUrdu; }
  @override void dispose() { _ctrl.dispose(); super.dispose(); }
  Future<void> _search(String q) async {
    if (q.length < 2) { setState(() => _results = []); return; }
    setState(() => _isSearching = true);
    final res = await ApiService.managerSearchCustomers(q);
    if (mounted) setState(() { _results = List<Map<String, dynamic>>.from(res['data'] ?? []); _isSearching = false; });
  }
  Future<void> _link() async {
    if (_selected == null) return;
    setState(() => _isLinking = true);
    final res = await ApiService.linkOffAppToRegistered(offAppId: widget.offAppId, registeredCustomerId: _selected!['id'] as int);
    setState(() => _isLinking = false); if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['success'] == true ? (_isUrdu ? 'لنک ہو گیا!' : 'Linked successfully!') : res['message'] ?? 'Error'), backgroundColor: res['success'] == true ? greenAccent : const Color(0xFFEF4444)));
    if (res['success'] == true) Navigator.pop(context);
  }
  @override
  Widget build(BuildContext context) {
    return Directionality(textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'Link to App Account', titleUr: 'اکاؤنٹ لنک', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          Expanded(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
            Container(padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF3B82F6).withOpacity(0.3))),
              child: Text(_isUrdu ? 'رجسٹرڈ گاہک تلاش کریں تاکہ پرانا ریکارڈ منتقل ہو' : 'Search the registered customer to migrate all old records.',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF1D4ED8), fontWeight: FontWeight.w600))),
            const SizedBox(height: 14),
            TextField(controller: _ctrl, autofocus: true, onChanged: _search,
              decoration: InputDecoration(hintText: _isUrdu ? 'نام، فون یا آئی ڈی' : 'Search name, phone or ID...',
                prefixIcon: _isSearching ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: greenAccent))) : const Icon(Icons.search_rounded, color: textMuted),
                filled: true, fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: greenAccent, width: 2)))),
            const SizedBox(height: 12),
            if (_selected != null) ...[
              Container(padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: greenAccent.withOpacity(0.08), borderRadius: BorderRadius.circular(14), border: Border.all(color: greenAccent.withOpacity(0.4), width: 2)),
                child: Column(children: [
                  Row(children: [
                    Container(width: 42, height: 42, decoration: BoxDecoration(color: greenAccent.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                      child: Center(child: Text((_selected!['full_name'] ?? '?').toString().substring(0, 1).toUpperCase(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: greenAccent)))),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_selected!['full_name'] ?? '', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark)),
                      Text('${_selected!['unique_id'] ?? ''} · ${_selected!['phone'] ?? ''}', style: const TextStyle(fontSize: 11, color: textMuted)),
                    ])),
                    GestureDetector(onTap: () => setState(() => _selected = null), child: const Icon(Icons.close_rounded, color: textMuted)),
                  ]),
                  const SizedBox(height: 14),
                  SizedBox(width: double.infinity, height: 48, child: ElevatedButton(
                    onPressed: _isLinking ? null : _link,
                    style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                    child: _isLinking ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                        : Text(_isUrdu ? 'لنک اور منتقلی' : 'Link & Migrate Records', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  )),
                ])),
              const SizedBox(height: 12),
            ],
            Expanded(child: ListView.builder(itemCount: _results.length, itemBuilder: (_, i) {
              final c = _results[i]; final sel = _selected?['id'] == c['id'];
              return GestureDetector(onTap: () => setState(() => _selected = c),
                child: Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(color: sel ? greenAccent.withOpacity(0.06) : Colors.white, borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: sel ? greenAccent : const Color(0xFFE8EFE9), width: sel ? 2 : 1.5),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6)]),
                  child: Row(children: [
                    Container(width: 40, height: 40, decoration: BoxDecoration(color: (sel ? greenAccent : const Color(0xFF3B82F6)).withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
                      child: Center(child: Text((c['full_name'] ?? '?').toString().substring(0, 1).toUpperCase(), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: sel ? greenAccent : const Color(0xFF3B82F6))))),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(c['full_name'] ?? '', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textDark)),
                      Text('${c['unique_id'] ?? ''} · ${c['phone'] ?? ''}', style: const TextStyle(fontSize: 11, color: textMuted)),
                    ])),
                    if (sel) const Icon(Icons.check_circle_rounded, color: greenAccent, size: 22),
                  ])));
            })),
          ]))),
        ])));
  }
}

// ============================================================
// PART 5 of 8: Screens 38-40
// Return Processing, Vendor List, Add Vendor Stock
// ============================================================

// ============================================================
// SCREEN 38 — RETURN PROCESSING
// ============================================================
class ReturnProcessingScreen extends StatefulWidget {
  const ReturnProcessingScreen({super.key});
  @override State<ReturnProcessingScreen> createState() => _ReturnProcessingScreenState();
}
class _ReturnProcessingScreenState extends State<ReturnProcessingScreen> {
  bool _isUrdu = false; int _step = 1;
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _searchResults = [];
  Map<String, dynamic>? _selectedTxn;
  List<Map<String, dynamic>> _items = [];
  Map<int, double> _returnQty = {};
  bool _isSubmitting = false;

  Future<void> _searchTxn(String q) async {
    if (q.length < 2) { setState(() => _searchResults = []); return; }
    final res = await ApiService.searchTransactionForReturn(q);
    if (mounted) setState(() => _searchResults = List<Map<String, dynamic>>.from(res['data'] ?? []));
  }
  Future<void> _loadTxn(int txnId) async {
    final res = await ApiService.getTransactionForReturn(txnId);
    if (res['success'] == true && mounted) setState(() { _selectedTxn = res['data']; _items = List<Map<String, dynamic>>.from(res['data']?['items'] ?? []); _step = 2; });
  }
  double get _refundTotal => _returnQty.entries.fold(0, (s, e) {
    final item = _items.firstWhere((i) => i['id'] == e.key, orElse: () => {});
    return s + (e.value * _toDouble(item['price_per_kg']));
  });
  Future<void> _submitReturn() async {
    final returnItems = _returnQty.entries.where((e) => e.value > 0).map((e) => {'txnItemId': e.key, 'returnQty': e.value}).toList();
    if (returnItems.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_isUrdu ? 'مقدار درج کریں' : 'Enter return quantities'), backgroundColor: const Color(0xFFEF4444))); return; }
    setState(() => _isSubmitting = true);
    final res = await ApiService.submitReturn({'txnId': _selectedTxn!['id'], 'items': returnItems});
    setState(() => _isSubmitting = false); if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['success'] == true ? (_isUrdu ? 'واپسی محفوظ!' : 'Return processed!') : res['message'] ?? 'Error'), backgroundColor: res['success'] == true ? greenAccent : const Color(0xFFEF4444)));
    if (res['success'] == true) Navigator.pop(context);
  }
  @override
  Widget build(BuildContext context) {
    return Directionality(textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'Process Return', titleUr: 'واپسی', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          Padding(padding: const EdgeInsets.all(16),
            child: Row(children: [
              _stepDot(1, _isUrdu ? 'تلاش' : 'Search'),
              Expanded(child: Container(height: 2, color: _step >= 2 ? greenAccent : const Color(0xFFE8EFE9))),
              _stepDot(2, _isUrdu ? 'منتخب' : 'Select'),
              Expanded(child: Container(height: 2, color: _step >= 3 ? greenAccent : const Color(0xFFE8EFE9))),
              _stepDot(3, _isUrdu ? 'تصدیق' : 'Confirm'),
            ])),
          Expanded(child: _step == 1 ? _buildStep1() : _buildStep2()),
        ])));
  }
  Widget _stepDot(int n, String label) => Column(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 32, height: 32, decoration: BoxDecoration(color: _step >= n ? greenAccent : const Color(0xFFE8EFE9), shape: BoxShape.circle),
      child: Center(child: Text('$n', style: TextStyle(color: _step >= n ? Colors.white : textMuted, fontWeight: FontWeight.w800, fontSize: 13)))),
    const SizedBox(height: 4), Text(label, style: const TextStyle(fontSize: 10, color: textMuted, fontWeight: FontWeight.w600)),
  ]);
  Widget _buildStep1() {
    return Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Column(children: [
      TextField(controller: _searchCtrl, onChanged: _searchTxn,
        decoration: InputDecoration(hintText: _isUrdu ? 'TXN ref یا گاہک نام' : 'TXN ref or customer name',
          prefixIcon: const Icon(Icons.search_rounded, color: textMuted), filled: true, fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: greenAccent, width: 2)))),
      const SizedBox(height: 12),
      Expanded(child: ListView.builder(itemCount: _searchResults.length, itemBuilder: (_, i) {
        final t = _searchResults[i];
        return GestureDetector(onTap: () => _loadTxn(t['id'] as int),
          child: Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6)]),
            child: Row(children: [
              const Icon(Icons.receipt_rounded, color: greenAccent, size: 22), const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t['txn_ref'] ?? '', style: const TextStyle(fontWeight: FontWeight.w700, color: textDark)),
                Text('${t['customerName'] ?? 'Walk-in'} · ${_fmtDate(t['created_at'])}', style: const TextStyle(fontSize: 11, color: textMuted)),
              ])),
              Text(fmtRs(_toDouble(t['total_amount'])), style: const TextStyle(fontWeight: FontWeight.w800, color: textDark)),
            ])));
      })),
    ]));
  }
  Widget _buildStep2() {
    return SingleChildScrollView(padding: const EdgeInsets.symmetric(horizontal: 16), child: Column(children: [
      sectionCard(_isUrdu ? 'ٹرانزیکشن' : 'Transaction', [
        rowItem('Ref', _selectedTxn?['txn_ref'] ?? ''),
        rowItem(_isUrdu ? 'گاہک' : 'Customer', _selectedTxn?['customerName'] ?? 'Walk-in'),
        rowItem(_isUrdu ? 'تاریخ' : 'Date', _fmtDate(_selectedTxn?['created_at'])),
      ]),
      const SizedBox(height: 12),
      sectionCard(_isUrdu ? 'واپس کریں' : 'Select Items to Return',
        _items.map((item) {
          final id = item['id'] as int;
          return Padding(padding: const EdgeInsets.only(bottom: 12), child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item['vegetable_name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w700, color: textDark)),
              Text('${item['quantity_kg']}kg @ ${fmtRs(_toDouble(item['price_per_kg']))}/kg', style: const TextStyle(fontSize: 11, color: textMuted)),
            ])),
            SizedBox(width: 100, child: TextField(
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (v) => setState(() => _returnQty[id] = double.tryParse(v) ?? 0),
              decoration: InputDecoration(hintText: 'kg', filled: true, fillColor: cream,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8)))),
          ]));
        }).toList()),
      const SizedBox(height: 12),
      if (_refundTotal > 0) Container(padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: greenAccent.withOpacity(0.08), borderRadius: BorderRadius.circular(16), border: Border.all(color: greenAccent.withOpacity(0.3))),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(_isUrdu ? 'واپسی رقم' : 'Refund', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textDark)),
          Text(fmtRs(_refundTotal), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: greenAccent)),
        ])),
      const SizedBox(height: 20),
      SizedBox(width: double.infinity, height: 52, child: ElevatedButton(
        onPressed: _isSubmitting ? null : _submitReturn,
        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
        child: _isSubmitting ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
            : Text(_isUrdu ? 'تصدیق' : 'Confirm Return', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      )),
      const SizedBox(height: 30),
    ]));
  }
}

// ============================================================
// SCREEN 39 — MANAGER VENDOR LIST
// ============================================================
class ManagerVendorListScreen extends StatefulWidget {
  final bool isUrdu;
  const ManagerVendorListScreen({super.key, this.isUrdu = false});
  @override State<ManagerVendorListScreen> createState() => _ManagerVendorListScreenState();
}
class _ManagerVendorListScreenState extends State<ManagerVendorListScreen> {
  late bool _isUrdu; bool _isLoading = true; List<Map<String, dynamic>> _vendors = [];
  @override void initState() { super.initState(); _isUrdu = widget.isUrdu; _fetch(); }
  Future<void> _fetch() async {
    setState(() => _isLoading = true);
    final res = await ApiService.getManagerVendors();
    // REPLACE WITH:
if (mounted && res['success'] == true) setState(() {
  _vendors = List<Map<String, dynamic>>.from(res['data'] ?? [])
      .where((v) =>
          _toDouble(v['totalBrought']) > 0 ||
          _toDouble(v['totalNetEarned']) > 0 ||
          _toDouble(v['totalPayout']) > 0)
      .toList();
  _isLoading = false;
});
  }
  @override
  Widget build(BuildContext context) {
    return Directionality(textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'Vendors', titleUr: 'وینڈرز', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
              action: GestureDetector(onTap: () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddVendorStockScreen())); _fetch(); },
                child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5)),
                  child: const Icon(Icons.add_rounded, color: Colors.white, size: 20)))),
          Expanded(child: _isLoading ? const Center(child: CircularProgressIndicator(color: greenAccent))
              : RefreshIndicator(color: greenAccent, onRefresh: _fetch,
                  child: _vendors.isEmpty ? Center(child: Text(_isUrdu ? 'کوئی وینڈر نہیں' : 'No vendors', style: const TextStyle(color: textMuted)))
                      : ListView.builder(padding: const EdgeInsets.all(16), itemCount: _vendors.length, itemBuilder: (_, i) {
                          final v = _vendors[i]; final remaining = _toDouble(v['totalRemaining']);
                          return GestureDetector(onTap: () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => ManagerVendorDetailScreen(vendorId: v['id'] as int, isUrdu: _isUrdu))); _fetch(); },
                            child: Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)]),
                              child: Row(children: [
                                Container(width: 44, height: 44, decoration: BoxDecoration(color: const Color(0xFF8B5CF6).withOpacity(0.12), borderRadius: BorderRadius.circular(13)),
                                  child: Center(child: Text((v['full_name'] ?? v['vendor_name'] ?? '?').toString().substring(0, 1).toUpperCase(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF8B5CF6))))),
                                const SizedBox(width: 12),
                                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(v['full_name'] ?? v['vendor_name'] ?? '', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark)),
                                  Text('${_isUrdu ? 'باقی:' : 'Remaining:'} ${remaining.toStringAsFixed(1)}kg', style: const TextStyle(fontSize: 11, color: textMuted)),
                                ])),
                                // REPLACE WITH:
Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
  Builder(builder: (_) {
    final netOwed = (_toDouble(v['totalNetEarned']) - _toDouble(v['totalPayout'])).clamp(0.0, double.infinity);
    return Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Text(
        fmtRs(netOwed),
        style: TextStyle(
          fontSize: 12, fontWeight: FontWeight.w800,
          color: netOwed > 0 ? const Color(0xFFEF4444) : greenAccent,
        ),
      ),
      Text(
        netOwed > 0 ? 'Net Owed' : 'Settled',
        style: const TextStyle(fontSize: 9, color: textMuted),
      ),
    ]);
  }),
  const Icon(Icons.chevron_right_rounded, color: textMuted, size: 16),
]),
                              ])));
                        }))),
        ])));
  }
}

// ============================================================
// SCREEN 40 — ADD VENDOR STOCK INTAKE
// ============================================================
class AddVendorStockScreen extends StatefulWidget {
  const AddVendorStockScreen({super.key});
  @override State<AddVendorStockScreen> createState() => _AddVendorStockScreenState();
}
class _StockRow { int? vegetableId; double qty = 0; double price = 0; }
class _AddVendorStockScreenState extends State<AddVendorStockScreen> {
  bool _isUrdu = false; bool _isSaving = false;
  final _searchCtrl = TextEditingController();
  Map<String, dynamic>? _selectedVendor;
  List<Map<String, dynamic>> _searchResults = [];
  List<Map<String, dynamic>> _vegetables = [];
  List<_StockRow> _rows = [];
  @override void initState() { super.initState(); _rows.add(_StockRow()); _loadVegetables(); }
  @override void dispose() { _searchCtrl.dispose(); super.dispose(); }

  Future<void> _loadVegetables() async {
    final res = await ApiService.getVegetables();
    if (mounted && res['success'] == true) {
      setState(() => _vegetables = List<Map<String, dynamic>>.from(res['data'] ?? []));
    }
  }

  Future<void> _searchVendor(String q) async {
    if (q.length < 2) { setState(() => _searchResults = []); return; }
    final res = await ApiService.searchVendors(q);
    if (mounted) setState(() => _searchResults = List<Map<String, dynamic>>.from(res['data'] ?? []));
  }
  Future<void> _save() async {
    if (_selectedVendor == null) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_isUrdu ? 'وینڈر منتخب کریں' : 'Select a vendor'), backgroundColor: const Color(0xFFEF4444))); return; }
    setState(() => _isSaving = true);
    final res = await ApiService.addVendorStockIntake({'vendorId': _selectedVendor!['id'], 'items': _rows.where((r) => r.vegetableId != null && r.qty > 0).map((r) => {'vegetableId': r.vegetableId, 'qtyKg': r.qty, 'sellingPricePerKg': r.price}).toList()});
    setState(() => _isSaving = false); if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['success'] == true ? (_isUrdu ? 'محفوظ!' : 'Stock saved!') : res['message'] ?? 'Error'), backgroundColor: res['success'] == true ? greenAccent : const Color(0xFFEF4444)));
    if (res['success'] == true) Navigator.pop(context);
  }
  Widget _card(String title, List<Widget> children) => Container(width: double.infinity, padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)]),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textDark)), const SizedBox(height: 12), ...children]));
  @override
  Widget build(BuildContext context) {
    return Directionality(textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'Add Stock Intake', titleUr: 'اسٹاک شامل', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(children: [
            _card(_isUrdu ? 'وینڈر' : 'Vendor', [
              if (_selectedVendor == null) ...[
                TextField(controller: _searchCtrl, onChanged: _searchVendor,
                  decoration: InputDecoration(hintText: _isUrdu ? 'وینڈر تلاش' : 'Search vendor...', prefixIcon: const Icon(Icons.search_rounded, color: textMuted), filled: true, fillColor: cream,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: greenAccent, width: 2)))),
                ..._searchResults.take(5).map((v) => ListTile(
                  leading: CircleAvatar(backgroundColor: const Color(0xFF8B5CF6).withOpacity(0.1), child: Text((v['full_name'] ?? '?').toString().substring(0, 1), style: const TextStyle(color: Color(0xFF8B5CF6), fontWeight: FontWeight.w800))),
                  title: Text(v['full_name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(v['unique_id'] ?? ''),
                  onTap: () => setState(() { _selectedVendor = v; _searchResults = []; }))),
              ] else Row(children: [
                CircleAvatar(backgroundColor: const Color(0xFF8B5CF6).withOpacity(0.1), child: Text((_selectedVendor!['full_name'] ?? '?').toString().substring(0, 1), style: const TextStyle(color: Color(0xFF8B5CF6), fontWeight: FontWeight.w800))),
                const SizedBox(width: 12),
                Expanded(child: Text(_selectedVendor!['full_name'] ?? '', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark))),
                GestureDetector(onTap: () => setState(() => _selectedVendor = null), child: const Icon(Icons.close_rounded, color: textMuted)),
              ]),
            ]),
            const SizedBox(height: 12),
            _card(_isUrdu ? 'سبزیاں' : 'Vegetables', [
              ..._rows.asMap().entries.map((e) {
                final i = e.key; final row = e.value;
                return Padding(padding: const EdgeInsets.only(bottom: 12), child: Column(children: [
                  Row(children: [
                    Expanded(child: DropdownButtonFormField<int>(value: row.vegetableId,
                      decoration: InputDecoration(labelText: _isUrdu ? 'سبزی' : 'Vegetable', filled: true, fillColor: cream,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                      items: _vegetables.map((v) => DropdownMenuItem<int>(value: v['id'] as int, child: Text(v['name'] ?? '', style: const TextStyle(fontSize: 13)))).toList(),
                      onChanged: (val) => setState(() { row.vegetableId = val; final veg = _vegetables.firstWhere((v) => v['id'] == val, orElse: () => {}); row.price = _toDouble(veg['current_price']); }))),
                    if (_rows.length > 1) ...[const SizedBox(width: 8), GestureDetector(onTap: () => setState(() => _rows.removeAt(i)), child: const Icon(Icons.delete_rounded, color: Color(0xFFEF4444), size: 20))],
                  ]),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: TextField(keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (v) => setState(() => row.qty = double.tryParse(v) ?? 0),
                      decoration: InputDecoration(labelText: _isUrdu ? 'کلو' : 'Qty (kg)', filled: true, fillColor: cream,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE8EFE9)))))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(keyboardType: const TextInputType.numberWithOptions(decimal: true), controller: TextEditingController(text: row.price > 0 ? row.price.toString() : ''), onChanged: (v) => setState(() => row.price = double.tryParse(v) ?? 0),
                      decoration: InputDecoration(labelText: _isUrdu ? 'قیمت' : 'Price/kg', filled: true, fillColor: cream,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE8EFE9)))))),
                  ]),
                ]));
              }).toList(),
              GestureDetector(onTap: () => setState(() => _rows.add(_StockRow())),
                child: Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(color: greenAccent.withOpacity(0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: greenAccent.withOpacity(0.3), width: 1.5)),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.add_rounded, color: greenAccent, size: 18), const SizedBox(width: 6), Text(_isUrdu ? 'سبزی شامل' : 'Add Row', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: greenAccent))]))),
            ]),
            const SizedBox(height: 20),
            SizedBox(width: double.infinity, height: 52, child: ElevatedButton(
              onPressed: _isSaving ? null : _save,
              style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              child: _isSaving ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                  : Text(_isUrdu ? 'محفوظ' : 'Save Intake', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)))),
            const SizedBox(height: 30),
          ]))),
        ])));
  }
}

// ============================================================
// PART 6 of 8: Screens 41-42
// Vendor Detail, Vendor Payout
// ============================================================

// ============================================================
// SCREEN 41 — MANAGER VENDOR DETAIL
// ============================================================
class ManagerVendorDetailScreen extends StatefulWidget {
  final int vendorId; final bool isUrdu;
  const ManagerVendorDetailScreen({super.key, required this.vendorId, this.isUrdu = false});
  @override State<ManagerVendorDetailScreen> createState() => _ManagerVendorDetailScreenState();
}
class _ManagerVendorDetailScreenState extends State<ManagerVendorDetailScreen> {
  late bool _isUrdu; bool _isLoading = true;
  Map<String, dynamic>? _vendor; List<Map<String, dynamic>> _stock = []; 
  List<Map<String, dynamic>> _payouts = [];
  List<Map<String, dynamic>> _sales = [];
  Map<String, dynamic>? _summary; Map<String, dynamic>? _financials;
  @override void initState() { super.initState(); _isUrdu = widget.isUrdu; _fetch(); }
  Future<void> _fetch() async {
    setState(() => _isLoading = true);
    final res = await ApiService.getManagerVendorDetail(widget.vendorId);
    if (res['success'] == true && mounted) {
      final d = res['data'];
      setState(() { _vendor = d['vendor']; _stock = List<Map<String, dynamic>>.from(d['stockHistory'] ?? []); 
      _payouts = List<Map<String, dynamic>>.from(d['payoutHistory'] ?? []); _summary = d['summary']; _financials = d['financials']; _isLoading = false; });
      _sales = List<Map<String, dynamic>>.from(d['salesHistory'] ?? []);
    } else setState(() => _isLoading = false);
  }
  @override
  Widget build(BuildContext context) {
    return Directionality(textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: _vendor?['full_name'] ?? 'Vendor', titleUr: _vendor?['full_name'] ?? 'وینڈر', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          _isLoading ? const Expanded(child: Center(child: CircularProgressIndicator(color: greenAccent)))
              : Expanded(child: RefreshIndicator(color: greenAccent, onRefresh: _fetch,
                  child: SingleChildScrollView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(16),
                    child: Column(children: [
                      Container(padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(gradient: const LinearGradient(colors: [greenDark, greenMid], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(20)),
                        child: Column(children: [
                          Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                            _mini(_isUrdu ? 'لایا' : 'Brought', '${_toDouble(_summary?['totalBrought']).toStringAsFixed(1)}kg'),
                            _mini(_isUrdu ? 'بیچا' : 'Sold', '${_toDouble(_summary?['totalSold']).toStringAsFixed(1)}kg'),
                            _mini(_isUrdu ? 'باقی' : 'Remaining', '${_toDouble(_summary?['totalRemaining']).toStringAsFixed(1)}kg'),
                          ]),
                          const SizedBox(height: 14),
                          Row(children: [
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              const Text('Net Earned', style: TextStyle(color: Colors.white60, fontSize: 11)),
                              Text(fmtRs(_toDouble(_financials?['totalNetEarned'])), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                            ])),
                            ElevatedButton(
                              // REPLACE WITH:
onPressed: () async {
  final netOwed = (_toDouble(_financials?['totalNetEarned']) - _toDouble(_financials?['totalPaidOut'])).clamp(0.0, double.infinity);
  await Navigator.push(context, MaterialPageRoute(
      builder: (_) => VendorPayoutScreen(
        vendorId: widget.vendorId,
        netOwed: netOwed,
        isUrdu: _isUrdu,
      )));
  _fetch();
},
                              style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                              child: Text(_isUrdu ? 'ادائیگی' : 'Payout', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
                          ]),
                        ])),
                      const SizedBox(height: 16),
                      Align(alignment: Alignment.centerLeft, child: Text(_isUrdu ? 'اسٹاک تاریخ' : 'Stock History', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark))),
                      const SizedBox(height: 8),
                      ..._stock.map((s) => Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6)]),
                        child: Row(children: [
                          Container(width: 38, height: 38, decoration: BoxDecoration(color: const Color(0xFF8B5CF6).withOpacity(0.12), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.inventory_2_rounded, color: Color(0xFF8B5CF6), size: 18)),
                          const SizedBox(width: 10),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(s['vegetable_name'] ?? '', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textDark)),
                            Text('${s['quantity_kg']}kg → Sold: ${s['sold_kg']}kg | Rem: ${s['remaining_kg']}kg', style: const TextStyle(fontSize: 10, color: textMuted)),
                            Text(_fmtDate(s['intake_date']), style: const TextStyle(fontSize: 10, color: textMuted)),
                          ])),
                          Text(fmtRs(_toDouble(s['selling_price'])), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: textDark)),
                        ]))),
                        Align(
  alignment: Alignment.centerLeft,
  child: Text(
    _isUrdu ? 'فروخت تاریخ' : 'Sales History',
    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark),
  ),
),
const SizedBox(height: 8),
_sales.isEmpty
    ? Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
        child: Center(child: Text(
          _isUrdu ? 'کوئی فروخت نہیں' : 'No sales yet',
          style: const TextStyle(color: textMuted),
        )),
      )
    : Column(
        children: _sales.map((s) => Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6)],
          ),
          child: Row(children: [
            Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                color: greenAccent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.shopping_bag_rounded, color: greenAccent, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                '${s['itemName'] ?? '—'}  ×  ${s['quantity_kg']} kg',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textDark),
              ),
              Text(
                '${s['customerName'] ?? (_isUrdu ? 'نقد گاہک' : 'Cash Customer')}  ·  ${_fmtDateTime(s['created_at'])}',
                style: const TextStyle(fontSize: 10, color: textMuted),
              ),
              Text(
                '${_isUrdu ? 'کمیشن' : 'Commission'}: ${fmtRs(_toDouble(s['commission_amt']))}  ·  ${_isUrdu ? 'نیٹ' : 'Net'}: ${fmtRs(_toDouble(s['vendor_net']))}',
                style: const TextStyle(fontSize: 10, color: textMuted),
              ),
            ])),
            Text(
              fmtRs(_toDouble(s['line_total'])),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textDark),
            ),
          ]),
        )).toList(),
      ),
const SizedBox(height: 16),
                      const SizedBox(height: 12),
                      Align(alignment: Alignment.centerLeft, child: Text(_isUrdu ? 'ادائیگی تاریخ' : 'Payout History', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark))),
                      const SizedBox(height: 8),
                      _payouts.isEmpty
                          ? Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)), child: Center(child: Text(_isUrdu ? 'کوئی ادائیگی نہیں' : 'No payouts yet', style: const TextStyle(color: textMuted))))
                          : Column(children: _payouts.map((p) => Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6)]),
                              child: Row(children: [
                                Container(width: 38, height: 38, decoration: BoxDecoration(color: greenAccent.withOpacity(0.12), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.payments_rounded, color: greenAccent, size: 18)),
                                const SizedBox(width: 10),
                                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(fmtRs(_toDouble(p['amount_paid'])), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textDark)),
                                  Text('${_fmtDateTime(p['paid_at'])} · By: ${p['paidByName'] ?? '—'}', style: const TextStyle(fontSize: 10, color: textMuted)),
                                ])),
                                Text(fmtRs(_toDouble(p['balance_after'])), style: const TextStyle(fontSize: 11, color: textMuted)),
                              ]))).toList()),
                      const SizedBox(height: 30),
                    ]))))],
        )));
  }
  Widget _mini(String label, String value) => Column(children: [
    Text(value, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800)),
    Text(label, style: const TextStyle(color: Colors.white60, fontSize: 10)),
  ]);
}

// ============================================================
// SCREEN 42 — VENDOR PAYOUT
// ============================================================
class VendorPayoutScreen extends StatefulWidget {
  final int vendorId; final double netOwed; final bool isUrdu;
  const VendorPayoutScreen({super.key, required this.vendorId, required this.netOwed, this.isUrdu = false});
  @override State<VendorPayoutScreen> createState() => _VendorPayoutScreenState();
}
class _VendorPayoutScreenState extends State<VendorPayoutScreen> {
  late bool _isUrdu; bool _isSaving = false;
  final _amtCtrl = TextEditingController(); final _notesCtrl = TextEditingController();
  @override void initState() { super.initState(); _isUrdu = widget.isUrdu; _amtCtrl.text = widget.netOwed > 0 ? widget.netOwed.toStringAsFixed(0) : ''; }
  @override void dispose() { _amtCtrl.dispose(); _notesCtrl.dispose(); super.dispose(); }
  Future<void> _save() async {
    final amt = double.tryParse(_amtCtrl.text.trim());
    if (amt == null || amt <= 0) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_isUrdu ? 'رقم درج کریں' : 'Enter valid amount'), backgroundColor: const Color(0xFFEF4444))); return; }
    setState(() => _isSaving = true);
    final res = await ApiService.processVendorPayout(vendorId: widget.vendorId, amount: amt, notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim());
    setState(() => _isSaving = false); if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['success'] == true ? (_isUrdu ? 'محفوظ!' : 'Payout recorded!') : res['message'] ?? 'Error'), backgroundColor: res['success'] == true ? greenAccent : const Color(0xFFEF4444)));
    if (res['success'] == true) Navigator.pop(context);
  }
  @override
  Widget build(BuildContext context) {
    return Directionality(textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'Vendor Payout', titleUr: 'وینڈر ادائیگی', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(children: [
            Container(width: double.infinity, padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(gradient: const LinearGradient(colors: [greenDark, greenMid], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(20)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_isUrdu ? 'واجب الادا' : 'Net Amount Owed', style: const TextStyle(color: Colors.white60, fontSize: 12)),
                Text(fmtRs(widget.netOwed), style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w900)),
              ])),
            const SizedBox(height: 20),
            sectionCard(_isUrdu ? 'ادائیگی' : 'Payment Details', [
              _f(_amtCtrl, _isUrdu ? 'رقم' : 'Amount to Pay (Rs)', Icons.currency_rupee_rounded, keyboard: TextInputType.number),
              const SizedBox(height: 10),
              _f(_notesCtrl, _isUrdu ? 'نوٹ' : 'Notes (optional)', Icons.notes_rounded),
            ]),
            const SizedBox(height: 24),
            SizedBox(width: double.infinity, height: 52, child: ElevatedButton(
              onPressed: _isSaving ? null : _save,
              style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              child: _isSaving ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                  : Text(_isUrdu ? 'ادائیگی محفوظ' : 'Process Payout', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)))),
          ]))),
        ])));
  }
  Widget _f(TextEditingController ctrl, String label, IconData icon, {TextInputType keyboard = TextInputType.text}) =>
    TextField(controller: ctrl, keyboardType: keyboard,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon, size: 18, color: textMuted), filled: true, fillColor: cream,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: greenAccent, width: 2))));
}

// ============================================================
// PART 7 of 8: Screens 43-45
// My Employees, Add/Edit Employee, Employee Detail
// ============================================================

// ============================================================
// SCREEN 43 — MY EMPLOYEES
// ============================================================
class MyEmployeesScreen extends StatefulWidget {
  const MyEmployeesScreen({super.key});
  @override State<MyEmployeesScreen> createState() => _MyEmployeesScreenState();
}
class _MyEmployeesScreenState extends State<MyEmployeesScreen> {
  bool _isUrdu = false; bool _isLoading = true; List<Map<String, dynamic>> _employees = [];
  @override void initState() { super.initState(); _fetch(); }
  Future<void> _fetch() async {
    setState(() => _isLoading = true);
    final res = await ApiService.getMyEmployees();
    if (mounted && res['success'] == true) setState(() { _employees = List<Map<String, dynamic>>.from(res['data'] ?? []); _isLoading = false; });
    else setState(() => _isLoading = false);
  }
  @override
  Widget build(BuildContext context) {
    return Directionality(textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'My Employees', titleUr: 'میرے ملازمین', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
              action: GestureDetector(onTap: () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddEditEmployeeScreen())); _fetch(); },
                child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5)),
                  child: const Icon(Icons.person_add_rounded, color: Colors.white, size: 20)))),
          Expanded(child: _isLoading ? const Center(child: CircularProgressIndicator(color: greenAccent))
              : RefreshIndicator(color: greenAccent, onRefresh: _fetch,
                  child: _employees.isEmpty ? Center(child: Text(_isUrdu ? 'کوئی ملازم نہیں' : 'No employees', style: const TextStyle(color: textMuted, fontWeight: FontWeight.w600)))
                      : ListView.builder(padding: const EdgeInsets.all(16), itemCount: _employees.length, itemBuilder: (_, i) {
                          final e = _employees[i]; final active = e['is_active'] == 1;
                          return GestureDetector(onTap: () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => ManagerEmployeeDetailScreen(employeeId: e['id'] as int, isUrdu: _isUrdu))); _fetch(); },
                            child: Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)]),
                              child: Row(children: [
                                Container(width: 44, height: 44, decoration: BoxDecoration(color: (active ? const Color(0xFF3B82F6) : textMuted).withOpacity(0.12), borderRadius: BorderRadius.circular(13)),
                                  child: Center(child: Text((e['full_name'] ?? '?').toString().substring(0, 1).toUpperCase(), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: active ? const Color(0xFF3B82F6) : textMuted)))),
                                const SizedBox(width: 12),
                                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(e['full_name'] ?? '', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark)),
                                  Text('${e['unique_id'] ?? ''} · ${fmtRs(_toDouble(e['currentSalary']))}/${_isUrdu ? 'ماہ' : 'mo'}', style: const TextStyle(fontSize: 11, color: textMuted)),
                                ])),
                                statusBadge(active ? 'active' : 'removed', isUrdu: _isUrdu),
                              ])));
                        }))),
        ])));
  }
}

// ============================================================
// SCREEN 44 — ADD / EDIT EMPLOYEE
// ============================================================
class AddEditEmployeeScreen extends StatefulWidget {
  final Map<String, dynamic>? employee;
  const AddEditEmployeeScreen({super.key, this.employee});
  @override State<AddEditEmployeeScreen> createState() => _AddEditEmployeeScreenState();
}
class _AddEditEmployeeScreenState extends State<AddEditEmployeeScreen> {
  bool _isUrdu = false; bool _isSaving = false;
  late TextEditingController _nameCtrl, _phoneCtrl, _passCtrl, _salaryCtrl, _nickCtrl;
  bool get _isEdit => widget.employee != null;
  @override
  void initState() {
    super.initState();
    final e = widget.employee;
    _nameCtrl   = TextEditingController(text: e?['full_name'] ?? '');
    _phoneCtrl  = TextEditingController(text: e?['phone'] ?? '');
    _passCtrl   = TextEditingController();
    _salaryCtrl = TextEditingController(text: e?['currentSalary']?.toString() ?? '');
    _nickCtrl   = TextEditingController(text: e?['nickname'] ?? '');
  }
  @override void dispose() { _nameCtrl.dispose(); _phoneCtrl.dispose(); _passCtrl.dispose(); _salaryCtrl.dispose(); _nickCtrl.dispose(); super.dispose(); }
  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty || (!_isEdit && _phoneCtrl.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_isUrdu ? 'نام اور فون ضروری' : 'Name and phone required'), backgroundColor: const Color(0xFFEF4444)));
      return;
    }
    setState(() => _isSaving = true);
    Map<String, dynamic> res;
    if (_isEdit) {
      res = await ApiService.updateEmployee(widget.employee!['id'] as int, {'fullName': _nameCtrl.text.trim(), 'nickname': _nickCtrl.text.trim(), if (_salaryCtrl.text.trim().isNotEmpty) 'salary': double.tryParse(_salaryCtrl.text.trim())});
    } else {
      res = await ApiService.addEmployee(fullName: _nameCtrl.text.trim(), phone: _phoneCtrl.text.trim(), password: _passCtrl.text.trim().isEmpty ? 'sabzi1234' : _passCtrl.text.trim(), nickname: _nickCtrl.text.trim().isEmpty ? null : _nickCtrl.text.trim(), salary: double.tryParse(_salaryCtrl.text.trim()));
    }
    setState(() => _isSaving = false); if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['success'] == true ? (_isUrdu ? (_isEdit ? 'اپ ڈیٹ!' : 'شامل!') : (_isEdit ? 'Updated!' : 'Employee added!')) : res['message'] ?? 'Error'), backgroundColor: res['success'] == true ? greenAccent : const Color(0xFFEF4444)));
    if (res['success'] == true) Navigator.pop(context);
  }
  @override
  Widget build(BuildContext context) {
    return Directionality(textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: _isEdit ? 'Edit Employee' : 'Add Employee', titleUr: _isEdit ? 'ترمیم' : 'ملازم شامل', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(children: [
            _f(_nameCtrl, _isUrdu ? 'پورا نام *' : 'Full Name *', Icons.person_rounded),
            const SizedBox(height: 10),
            if (!_isEdit) ...[
              _f(_phoneCtrl, _isUrdu ? 'فون *' : 'Phone *', Icons.phone_rounded, keyboard: TextInputType.phone),
              const SizedBox(height: 10),
              _f(_passCtrl, _isUrdu ? 'پاس ورڈ (ڈیفالٹ: sabzi1234)' : 'Password (default: sabzi1234)', Icons.lock_rounded, obscure: true),
              const SizedBox(height: 10),
            ],
            _f(_nickCtrl, _isUrdu ? 'عرف نام' : 'Nickname', Icons.badge_rounded),
            const SizedBox(height: 10),
            _f(_salaryCtrl, _isUrdu ? 'ماہانہ تنخواہ' : 'Monthly Salary (Rs)', Icons.payments_rounded, keyboard: TextInputType.number),
            const SizedBox(height: 24),
            SizedBox(width: double.infinity, height: 52, child: ElevatedButton(
              onPressed: _isSaving ? null : _save,
              style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              child: _isSaving ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                  : Text(_isEdit ? (_isUrdu ? 'اپ ڈیٹ' : 'Update') : (_isUrdu ? 'شامل' : 'Add Employee'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)))),
          ]))),
        ])));
  }
  Widget _f(TextEditingController ctrl, String label, IconData icon, {TextInputType keyboard = TextInputType.text, bool obscure = false}) =>
    TextField(controller: ctrl, keyboardType: keyboard, obscureText: obscure,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon, size: 18, color: textMuted), filled: true, fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: greenAccent, width: 2))));
}

// ============================================================
// PART 8 of 8: Screen 45 + Notifications + Profile
// ============================================================

// ============================================================
// SCREEN 45 — MANAGER EMPLOYEE DETAIL
// ============================================================
class ManagerEmployeeDetailScreen extends StatefulWidget {
  final int employeeId;
  final bool isUrdu;
  const ManagerEmployeeDetailScreen({super.key, required this.employeeId, this.isUrdu = false});
  @override
  State<ManagerEmployeeDetailScreen> createState() => _ManagerEmployeeDetailScreenState();
}

class _ManagerEmployeeDetailScreenState extends State<ManagerEmployeeDetailScreen> {
  late bool _isUrdu;
  bool _isLoading = true;
  Map<String, dynamic>? _employee;
  Map<String, dynamic>? _currentSalary;
  Map<String, dynamic>? _paymentSummary;
  List<Map<String, dynamic>> _salaryHistory = [];

  @override
  void initState() { super.initState(); _isUrdu = widget.isUrdu; _fetch(); }

  Future<void> _fetch() async {
    setState(() => _isLoading = true);
    final res = await ApiService.getManagerEmployeeDetail(widget.employeeId);
    if (res['success'] == true && mounted) {
      final d = res['data'];
      setState(() {
        _employee       = d['employee'];
        _currentSalary  = d['currentSalary'];
        _paymentSummary = d['paymentSummary'];
        _salaryHistory  = List<Map<String, dynamic>>.from(d['salaryHistory'] ?? []);
        _isLoading      = false;
      });
    } else { setState(() => _isLoading = false); }
  }

  void _showPaySalarySheet() {
    final amtCtrl   = TextEditingController(text: _currentSalary?['monthly_amount']?.toString() ?? '');
    final notesCtrl = TextEditingController();
    String type = 'salary';
    bool saving = false;

    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            decoration: const BoxDecoration(color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Expanded(child: Text(_isUrdu ? 'تنخواہ ادا کریں' : 'Pay Salary',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: textDark))),
                GestureDetector(onTap: () => Navigator.pop(ctx),
                    child: const Icon(Icons.close_rounded, color: textMuted)),
              ]),
              const SizedBox(height: 8),
              if (_currentSalary?['monthly_amount'] != null)
                Container(
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(color: greenAccent.withOpacity(0.08), borderRadius: BorderRadius.circular(10)),
                  child: Row(children: [
                    const Icon(Icons.info_outline_rounded, color: greenAccent, size: 16),
                    const SizedBox(width: 8),
                    Text(
                      '${_isUrdu ? 'ماہانہ:' : 'Monthly:'} ${fmtRs(_toDouble(_currentSalary?['monthly_amount']))}',
                      style: const TextStyle(fontSize: 13, color: greenAccent, fontWeight: FontWeight.w700),
                    ),
                  ]),
                ),
              // Type selector
              Row(children: ['salary', 'advance', 'deduction'].map((t) {
                final sel = type == t;
                final labels = {'salary': 'Salary', 'advance': 'Advance', 'deduction': 'Deduction'};
                final colors = {
                  'salary':    greenAccent,
                  'advance':   const Color(0xFF3B82F6),
                  'deduction': const Color(0xFFEF4444),
                };
                return Expanded(child: GestureDetector(
                  onTap: () => set(() => type = t),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(right: 6),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: sel ? (colors[t]!).withOpacity(0.12) : cream,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: sel ? colors[t]! : const Color(0xFFE8EFE9), width: sel ? 2 : 1.5),
                    ),
                    child: Center(child: Text(labels[t]!, style: TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w700,
                      color: sel ? colors[t]! : textMuted))),
                  ),
                ));
              }).toList()),
              const SizedBox(height: 12),
              _sheetField(amtCtrl, _isUrdu ? 'رقم' : 'Amount (Rs)', Icons.currency_rupee_rounded, keyboard: TextInputType.number),
              const SizedBox(height: 10),
              _sheetField(notesCtrl, _isUrdu ? 'نوٹ' : 'Notes (optional)', Icons.notes_rounded),
              const SizedBox(height: 16),
              SizedBox(width: double.infinity, height: 52,
                child: ElevatedButton(
                  onPressed: saving ? null : () async {
                    final amt = double.tryParse(amtCtrl.text.trim());
                    if (amt == null || amt <= 0) return;
                    set(() => saving = true);
                    final res = await ApiService.managerPaySalary(
                      employeeId: widget.employeeId, amount: amt, type: type,
                      notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
                    );
                    set(() => saving = false);
                    if (!mounted) return;
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(res['success'] == true
                          ? (_isUrdu ? 'ادا ہو گئی!' : 'Payment recorded!')
                          : res['message'] ?? 'Error'),
                      backgroundColor: res['success'] == true ? greenAccent : const Color(0xFFEF4444),
                    ));
                    if (res['success'] == true) _fetch();
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  child: saving
                      ? const SizedBox(width: 22, height: 22,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                      : Text(_isUrdu ? 'ادا کریں' : 'Pay Now',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                )),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _sheetField(TextEditingController ctrl, String label, IconData icon,
      {TextInputType keyboard = TextInputType.text}) {
    return TextField(controller: ctrl, keyboardType: keyboard,
      decoration: InputDecoration(
        labelText: label, prefixIcon: Icon(icon, size: 18, color: textMuted),
        filled: true, fillColor: cream,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: greenAccent, width: 2))));
  }

  @override
  Widget build(BuildContext context) {
    final totalPaid       = _toDouble(_paymentSummary?['totalPaid']);
    final totalDeductions = _toDouble(_paymentSummary?['totalDeductions']);
    final monthlySalary   = _toDouble(_currentSalary?['monthly_amount']);

    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context,
              titleEn: _employee?['full_name'] ?? 'Employee',
              titleUr: _employee?['full_name'] ?? 'ملازم',
              isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          _isLoading
              ? const Expanded(child: Center(child: CircularProgressIndicator(color: greenAccent)))
              : Expanded(
                  child: RefreshIndicator(
                    color: greenAccent, onRefresh: _fetch,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      child: Column(children: [
                        // Hero card
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [greenDark, greenMid],
                                begin: Alignment.topLeft, end: Alignment.bottomRight),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(children: [
                            Row(children: [
                              Container(width: 56, height: 56,
                                decoration: BoxDecoration(color: greenAccent.withOpacity(0.2), borderRadius: BorderRadius.circular(16)),
                                child: Center(child: Text(
                                  (_employee?['full_name'] ?? '?').toString().substring(0, 1).toUpperCase(),
                                  style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900),
                                ))),
                              const SizedBox(width: 14),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(_employee?['full_name'] ?? '',
                                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                                Text(_employee?['unique_id'] ?? '',
                                    style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12)),
                                Text(_employee?['phone'] ?? '',
                                    style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 11)),
                              ])),
                              ElevatedButton(
                                onPressed: _showPaySalarySheet,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: greenAccent, foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                                child: Text(_isUrdu ? 'ادا' : 'Pay',
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                              ),
                            ]),
                            const SizedBox(height: 14),
                            Row(children: [
                              Expanded(child: _miniStat(_isUrdu ? 'ماہانہ' : 'Monthly',
                                  fmtRs(monthlySalary), Colors.white.withOpacity(0.15))),
                              const SizedBox(width: 8),
                              Expanded(child: _miniStat(_isUrdu ? 'کل ادا' : 'Total Paid',
                                  fmtRs(totalPaid), greenAccent.withOpacity(0.3))),
                              const SizedBox(width: 8),
                              Expanded(child: _miniStat(_isUrdu ? 'کٹوتی' : 'Deductions',
                                  fmtRs(totalDeductions), const Color(0xFFEF4444).withOpacity(0.3))),
                            ]),
                          ]),
                        ),
                        const SizedBox(height: 16),

                        // Info
                        sectionCard(_isUrdu ? 'تفصیل' : 'Details', [
                          rowItem(_isUrdu ? 'فون' : 'Phone', _employee?['phone'] ?? '—'),
                          rowItem(_isUrdu ? 'عرف نام' : 'Nickname', _employee?['nickname'] ?? '—'),
                          rowItem(_isUrdu ? 'حیثیت' : 'Status',
                              _employee?['is_active'] == 1
                                  ? (_isUrdu ? 'فعال' : 'Active')
                                  : (_isUrdu ? 'غیر فعال' : 'Inactive')),
                          rowItem(_isUrdu ? 'شمولیت' : 'Joined', _fmtDate(_employee?['created_at'])),
                        ]),
                        const SizedBox(height: 12),

                        // Edit button
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              await Navigator.push(context, MaterialPageRoute(
                                builder: (_) => AddEditEmployeeScreen(employee: _employee)));
                              _fetch();
                            },
                            icon: const Icon(Icons.edit_rounded, size: 18),
                            label: Text(_isUrdu ? 'ترمیم کریں' : 'Edit Employee'),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Color(0xFF3B82F6)),
                              foregroundColor: const Color(0xFF3B82F6),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Salary history
                        Align(alignment: Alignment.centerLeft,
                          child: Text(_isUrdu ? 'تنخواہ تاریخ' : 'Salary History',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark))),
                        const SizedBox(height: 8),

                        if (_salaryHistory.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                            child: Center(child: Text(
                              _isUrdu ? 'کوئی ریکارڈ نہیں' : 'No salary records yet',
                              style: const TextStyle(color: textMuted),
                            )),
                          )
                        else
                          ...(_salaryHistory.map((s) {
                            final type = s['payment_type']?.toString() ?? 'salary';
                            final Color typeColor;
                            final IconData typeIcon;
                            switch (type) {
                              case 'advance':
                                typeColor = const Color(0xFF3B82F6);
                                typeIcon  = Icons.arrow_forward_rounded;
                                break;
                              case 'deduction':
                                typeColor = const Color(0xFFEF4444);
                                typeIcon  = Icons.remove_circle_rounded;
                                break;
                              default:
                                typeColor = greenAccent;
                                typeIcon  = Icons.payments_rounded;
                            }
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(
                                color: Colors.white, borderRadius: BorderRadius.circular(14),
                                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6)],
                              ),
                              child: Row(children: [
                                Container(width: 38, height: 38,
                                  decoration: BoxDecoration(color: typeColor.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
                                  child: Icon(typeIcon, color: typeColor, size: 18)),
                                const SizedBox(width: 10),
                                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(fmtRs(_toDouble(s['amount'])),
                                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: typeColor)),
                                  if (s['notes'] != null && s['notes'].toString().isNotEmpty)
                                    Text(s['notes'], style: const TextStyle(fontSize: 10, color: textMuted)),
                                  Text(_fmtDateTime(s['paid_at']), style: const TextStyle(fontSize: 10, color: textMuted)),
                                ])),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(color: typeColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                                  child: Text(type.toUpperCase(),
                                      style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: typeColor)),
                                ),
                              ]),
                            );
                          })),
                        const SizedBox(height: 30),
                      ]),
                    ),
                  ),
                ),
        ]),
      ),
    );
  }

  Widget _miniStat(String label, String value, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Column(children: [
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800),
            textAlign: TextAlign.center),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 9, fontWeight: FontWeight.w600),
            textAlign: TextAlign.center),
      ]),
    );
  }
}

// ============================================================
// SCREEN 46 — MANAGER NOTIFICATIONS
// ============================================================
class ManagerNotificationScreen extends StatefulWidget {
  const ManagerNotificationScreen({super.key});
  @override
  State<ManagerNotificationScreen> createState() => _ManagerNotificationScreenState();
}

class _ManagerNotificationScreenState extends State<ManagerNotificationScreen> {
  bool _isUrdu = false;
  bool _isLoading = true;
  List<Map<String, dynamic>> _notifications = [];

  @override
  void initState() { super.initState(); _fetch(); }

  Future<void> _fetch() async {
    setState(() => _isLoading = true);
    final res = await ApiService.getManagerNotifications();
    if (mounted && res['success'] == true) {
      setState(() {
        _notifications = List<Map<String, dynamic>>.from(res['data'] ?? []);
        _isLoading = false;
      });
      ApiService.markAllManagerNotificationsRead();
    } else {
      setState(() => _isLoading = false);
    }
  }

  IconData _iconFor(String? type) {
    switch (type) {
      case 'overdue':      return Icons.warning_amber_rounded;
      case 'payment':      return Icons.payments_rounded;
      case 'stock_low':    return Icons.inventory_2_rounded;
      case 'new_employee': return Icons.badge_rounded;
      case 'return':       return Icons.assignment_return_rounded;
      default:             return Icons.notifications_rounded;
    }
  }

  Color _colorFor(String? type) {
    switch (type) {
      case 'overdue':      return const Color(0xFFEF4444);
      case 'payment':      return greenAccent;
      case 'stock_low':    return const Color(0xFFF59E0B);
      case 'new_employee': return const Color(0xFF3B82F6);
      case 'return':       return const Color(0xFF8B5CF6);
      default:             return textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(
            context: context,
            titleEn: 'Notifications',
            titleUr: 'اطلاعات',
            isUrdu: _isUrdu,
            onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
          ),
          _isLoading
              ? const Expanded(child: Center(child: CircularProgressIndicator(color: greenAccent)))
              : _notifications.isEmpty
                  ? Expanded(
                      child: Center(
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.notifications_off_rounded, size: 56, color: textMuted.withOpacity(0.4)),
                          const SizedBox(height: 12),
                          Text(
                            _isUrdu ? 'کوئی اطلاع نہیں' : 'No notifications',
                            style: const TextStyle(color: textMuted, fontWeight: FontWeight.w600, fontSize: 15),
                          ),
                        ]),
                      ),
                    )
                  : Expanded(
                      child: RefreshIndicator(
                        color: greenAccent,
                        onRefresh: _fetch,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _notifications.length,
                          itemBuilder: (_, i) {
                            final n     = _notifications[i];
                            final type  = n['type']?.toString();
                            final read  = n['is_read'] == 1 || n['is_read'] == true;
                            final color = _colorFor(type);
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: read ? Colors.white : color.withOpacity(0.04),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: read ? const Color(0xFFE8EFE9) : color.withOpacity(0.25),
                                  width: 1.5,
                                ),
                                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)],
                              ),
                              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Container(width: 40, height: 40,
                                  decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
                                  child: Center(child: Icon(_iconFor(type), color: color, size: 20))),
                                const SizedBox(width: 12),
                                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(n['title'] ?? '',
                                    style: TextStyle(fontSize: 13,
                                      fontWeight: read ? FontWeight.w600 : FontWeight.w800,
                                      color: textDark)),
                                  if (n['body'] != null && n['body'].toString().isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(n['body'], style: const TextStyle(fontSize: 11, color: textMuted),
                                        maxLines: 2, overflow: TextOverflow.ellipsis),
                                  ],
                                  const SizedBox(height: 4),
                                  Text(_relTime(n['created_at']), style: const TextStyle(fontSize: 10, color: textMuted)),
                                ])),
                                if (!read)
                                  Container(
                                    width: 8, height: 8,
                                    margin: const EdgeInsets.only(top: 4),
                                    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                                  ),
                              ]),
                            );
                          },
                        ),
                      ),
                    ),
        ]),
      ),
    );
  }
}

// ============================================================
// MANAGER PROFILE SCREEN
// ============================================================
class ManagerProfileScreen extends StatefulWidget {
  const ManagerProfileScreen({super.key});
  @override
  State<ManagerProfileScreen> createState() => _ManagerProfileScreenState();
}

class _ManagerProfileScreenState extends State<ManagerProfileScreen> {
  bool _isUrdu = false;
  bool _isLoading = true;
  Map<String, dynamic>? _profile;

  @override
  void initState() { super.initState(); _fetch(); }

  Future<void> _fetch() async {
    setState(() => _isLoading = true);
    final res = await ApiService.getManagerProfile();
    if (mounted && res['success'] == true) {
      setState(() { _profile = res['data']; _isLoading = false; });
    } else {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_isUrdu ? 'لاگ آؤٹ' : 'Log Out',
            style: const TextStyle(fontWeight: FontWeight.w800)),
        content: Text(_isUrdu ? 'کیا آپ لاگ آؤٹ کرنا چاہتے ہیں؟' : 'Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(_isUrdu ? 'نہیں' : 'Cancel',
                style: const TextStyle(color: textMuted, fontWeight: FontWeight.w700)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444), foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(_isUrdu ? 'لاگ آؤٹ' : 'Log Out',
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await AuthStorage.clearAll();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    }
  }

  void _showChangePasswordSheet() {
    final currentCtrl = TextEditingController();
    final newCtrl     = TextEditingController();
    final confirmCtrl = TextEditingController();
    bool saving = false;
    bool obscure = true;

    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            decoration: const BoxDecoration(color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Expanded(child: Text(_isUrdu ? 'پاسورڈ تبدیل کریں' : 'Change Password',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: textDark))),
                GestureDetector(onTap: () => Navigator.pop(ctx),
                    child: const Icon(Icons.close_rounded, color: textMuted)),
              ]),
              const SizedBox(height: 16),
              _passField(currentCtrl, _isUrdu ? 'موجودہ پاسورڈ' : 'Current Password', obscure,
                  onToggle: () => set(() => obscure = !obscure)),
              const SizedBox(height: 10),
              _passField(newCtrl, _isUrdu ? 'نیا پاسورڈ' : 'New Password', obscure),
              const SizedBox(height: 10),
              _passField(confirmCtrl, _isUrdu ? 'تصدیق' : 'Confirm New Password', obscure),
              const SizedBox(height: 16),
              SizedBox(width: double.infinity, height: 52,
                child: ElevatedButton(
                  onPressed: saving ? null : () async {
                    if (newCtrl.text.trim() != confirmCtrl.text.trim()) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('Passwords do not match'),
                          backgroundColor: Color(0xFFEF4444)));
                      return;
                    }
                    if (newCtrl.text.trim().length < 6) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(_isUrdu ? 'کم از کم 6 حروف' : 'Min 6 characters'),
                          backgroundColor: const Color(0xFFEF4444)));
                      return;
                    }
                    set(() => saving = true);
                    final res = await ApiService.changePassword(
                      currentPassword: currentCtrl.text.trim(),
                      newPassword:     newCtrl.text.trim(),
                    );
                    set(() => saving = false);
                    if (!mounted) return;
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(res['success'] == true
                          ? (_isUrdu ? 'پاسورڈ تبدیل!' : 'Password changed!')
                          : res['message'] ?? 'Error'),
                      backgroundColor: res['success'] == true ? greenAccent : const Color(0xFFEF4444),
                    ));
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  child: saving
                      ? const SizedBox(width: 22, height: 22,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                      : Text(_isUrdu ? 'تبدیل کریں' : 'Update Password',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                )),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _passField(TextEditingController ctrl, String label, bool obscure,
      {VoidCallback? onToggle}) {
    return TextField(
      controller: ctrl, obscureText: obscure,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_rounded, size: 18, color: textMuted),
        suffixIcon: onToggle != null
            ? GestureDetector(onTap: onToggle,
                child: Icon(obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                    color: textMuted, size: 18))
            : null,
        filled: true, fillColor: cream,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: greenAccent, width: 2)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'Profile', titleUr: 'پروفائل',
              isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          _isLoading
              ? const Expanded(child: Center(child: CircularProgressIndicator(color: greenAccent)))
              : Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(children: [
                      // Avatar
                      Container(
                        width: double.infinity, padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [greenDark, greenMid],
                              begin: Alignment.topLeft, end: Alignment.bottomRight),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(children: [
                          Container(
                            width: 72, height: 72,
                            decoration: BoxDecoration(
                              color: greenAccent.withOpacity(0.2), shape: BoxShape.circle,
                              border: Border.all(color: Colors.white.withOpacity(0.3), width: 2),
                            ),
                            child: Center(child: Text(
                              (_profile?['full_name'] ?? 'M').toString().substring(0, 1).toUpperCase(),
                              style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900),
                            )),
                          ),
                          const SizedBox(height: 12),
                          Text(_profile?['full_name'] ?? '',
                              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                          Text(_profile?['unique_id'] ?? '',
                              style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13)),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: greenAccent.withOpacity(0.2), borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: greenAccent.withOpacity(0.4)),
                            ),
                            child: const Text('Manager',
                                style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 16),

                      // Info
                      sectionCard(_isUrdu ? 'معلومات' : 'Account Info', [
                        rowItem(_isUrdu ? 'فون' : 'Phone',       _profile?['phone']    ?? '—'),
                        rowItem(_isUrdu ? 'عرف نام' : 'Nickname', _profile?['nickname'] ?? '—'),
                        rowItem(_isUrdu ? 'شمولیت' : 'Joined',   _fmtDate(_profile?['created_at'])),
                      ]),
                      const SizedBox(height: 12),

                      // Actions
                      _profileAction(
                        icon: Icons.lock_rounded,
                        label: _isUrdu ? 'پاسورڈ تبدیل کریں' : 'Change Password',
                        color: const Color(0xFF3B82F6),
                        onTap: _showChangePasswordSheet,
                      ),
                      _profileAction(
                        icon: Icons.logout_rounded,
                        label: _isUrdu ? 'لاگ آؤٹ' : 'Log Out',
                        color: const Color(0xFFEF4444),
                        onTap: _logout,
                      ),
                      const SizedBox(height: 30),
                    ]),
                  ),
                ),
        ]),
      ),
    );
  }

  Widget _profileAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)],
        ),
        child: Row(children: [
          Container(width: 44, height: 44,
            decoration: BoxDecoration(color: color.withOpacity(0.10), borderRadius: BorderRadius.circular(13)),
            child: Center(child: Icon(icon, color: color, size: 22))),
          const SizedBox(width: 14),
          Expanded(child: Text(label,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark))),
          Icon(Icons.chevron_right_rounded, color: color.withOpacity(0.5)),
        ]),
      ),
    );
  }
}
// ── END OF FILE ───────────────────────────────────────────────