// ============================================================
// SABZIDUKAN — OWNER DASHBOARD (Screen 07)
// Integrates with: ApiService.getOwnerDashboard()
// Tabs: Dashboard | People | Reports | Vendors | Settings
// ============================================================

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../services/auth_storage.dart';
import '../../services/api_service.dart';
import 'settings_screens.dart';

// ── Colour constants ─────────────────────────────────────────
const Color greenDark   = Color(0xFF1A5C38);
const Color greenMid    = Color(0xFF2E7D52);
const Color greenAccent = Color(0xFF40C074);
const Color cream       = Color(0xFFF5F7F5);
const Color textDark    = Color(0xFF1A2E22);
const Color textMuted   = Color(0xFF7A9080);

// ── Placeholder screens — replace with real implementations ──
class _PlaceholderScreen extends StatelessWidget {
  final String title;
  const _PlaceholderScreen({required this.title});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(child: Text(title, style: const TextStyle(fontSize: 18))),
      );
}

class ManagerListScreen  extends StatelessWidget { const ManagerListScreen({super.key}); @override Widget build(BuildContext ctx) => const _PlaceholderScreen(title: 'Managers'); }
class EmployeeListScreen extends StatelessWidget { const EmployeeListScreen({super.key}); @override Widget build(BuildContext ctx) => const _PlaceholderScreen(title: 'Employees'); }
class CustomerListScreen extends StatelessWidget { const CustomerListScreen({super.key}); @override Widget build(BuildContext ctx) => const _PlaceholderScreen(title: 'Customers'); }
class AllSalesScreen     extends StatelessWidget { const AllSalesScreen({super.key}); @override Widget build(BuildContext ctx) => const _PlaceholderScreen(title: 'All Sales'); }
class ActivityLogScreen  extends StatelessWidget { const ActivityLogScreen({super.key}); @override Widget build(BuildContext ctx) => const _PlaceholderScreen(title: 'Activity Log'); }
class DailyReportScreen  extends StatelessWidget { const DailyReportScreen({super.key}); @override Widget build(BuildContext ctx) => const _PlaceholderScreen(title: 'Daily Report'); }
class VendorListScreen   extends StatelessWidget {
  final bool embedded;
  const VendorListScreen({super.key, this.embedded = false});
  @override Widget build(BuildContext ctx) => const _PlaceholderScreen(title: 'Vendors');
}

// ============================================================
// OWNER DASHBOARD SCREEN  (Screen 07)
// ============================================================

class OwnerDashboardScreen extends StatefulWidget {
  const OwnerDashboardScreen({super.key});

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  // ── State ────────────────────────────────────────────────
  bool   _isUrdu       = false;
  int    _selectedTab  = 0;
  bool   _isLoading    = true;
  String? _errorMsg;

  // Dashboard data from API
  double _todaySales        = 0;
  double _cashCollected     = 0;
  double _creditGiven       = 0;
  double _paymentsReceived  = 0;
  double _outstandingDues   = 0;
  double _commissionEarned  = 0;
  int    _overdueCustomers  = 0;
  int    _notificationCount = 0;
  List<Map<String, dynamic>> _recentActivity = [];

  // ── Lifecycle ────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _loadDashboard();
    _loadUnreadCount();
  }

  Future<void> _loadDashboard() async {
    setState(() { _isLoading = true; _errorMsg = null; });
    try {
      final res = await ApiService.getOwnerDashboard();
      if (res['success'] == true) {
        final d = res['data'] as Map<String, dynamic>;
        setState(() {
          _todaySales       = _toDouble(d['todaySales']);
          _cashCollected    = _toDouble(d['cashCollected']);
          _creditGiven      = _toDouble(d['creditGiven']);
          _paymentsReceived = _toDouble(d['paymentsReceived']);
          _outstandingDues  = _toDouble(d['outstandingDues']);
          _commissionEarned = _toDouble(d['commissionEarned']);
          _overdueCustomers = _toInt(d['overdueCustomers']);
          _recentActivity   = List<Map<String, dynamic>>.from(
              (d['recentActivity'] as List? ?? []));
          _isLoading = false;
        });
      } else {
        setState(() { _errorMsg = res['message'] ?? 'Failed to load dashboard'; _isLoading = false; });
      }
    } catch (e) {
      setState(() { _errorMsg = 'Connection failed. Check your internet.'; _isLoading = false; });
    }
  }

  Future<void> _loadUnreadCount() async {
    try {
      final res = await ApiService.getOwnerNotifications();
      if (res['success'] == true) {
        setState(() => _notificationCount = _toInt(res['unreadCount']));
      }
    } catch (_) {}
  }

  // ── Helpers ──────────────────────────────────────────────
  double _toDouble(dynamic v) => v == null ? 0.0 : double.tryParse(v.toString()) ?? 0.0;
  int    _toInt(dynamic v)    => v == null ? 0   : int.tryParse(v.toString()) ?? 0;

  String _fmt(double amount) {
    final s = amount.toStringAsFixed(0);
    final buf = StringBuffer();
    int start = s.length % 3;
    if (start > 0) buf.write(s.substring(0, start));
    for (int i = start; i < s.length; i += 3) {
      if (buf.isNotEmpty) buf.write(',');
      buf.write(s.substring(i, i + 3));
    }
    return 'Rs $buf';
  }

  String _todayLabel() {
    final now = DateTime.now();
    final months = _isUrdu
        ? ['جنوری','فروری','مارچ','اپریل','مئی','جون','جولائی','اگست','ستمبر','اکتوبر','نومبر','دسمبر']
        : ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${now.day} ${months[now.month - 1]} ${now.year}';
  }

  // ── Action type → display ────────────────────────────────
  Map<String, dynamic> _actionMeta(String? actionType) {
    switch (actionType) {
      case 'sale_recorded':       return {'icon': Icons.shopping_cart_rounded,   'color': greenAccent};
      case 'payment_received':    return {'icon': Icons.payments_rounded,         'color': const Color(0xFF3B82F6)};
      case 'credit_given':        return {'icon': Icons.credit_card_rounded,      'color': const Color(0xFFF59E0B)};
      case 'return_processed':    return {'icon': Icons.assignment_return_rounded,'color': const Color(0xFFEF4444)};
      case 'customer_added':
      case 'customer_edited':     return {'icon': Icons.person_rounded,           'color': const Color(0xFF3B82F6)};
      case 'manager_added':
      case 'manager_edited':      return {'icon': Icons.manage_accounts_rounded,  'color': const Color(0xFF8B5CF6)};
      case 'vendor_added':
      case 'vendor_stock_added':  return {'icon': Icons.inventory_2_rounded,      'color': const Color(0xFF8B5CF6)};
      case 'vendor_payout_given': return {'icon': Icons.account_balance_rounded,  'color': const Color(0xFFF59E0B)};
      case 'price_changed':       return {'icon': Icons.price_change_rounded,     'color': const Color(0xFFF59E0B)};
      case 'off_app_customer_added':
      case 'off_app_customer_updated': return {'icon': Icons.person_off_rounded,  'color': const Color(0xFFEF4444)};
      case 'salary_paid':         return {'icon': Icons.payments_rounded,         'color': greenAccent};
      case 'login':               return {'icon': Icons.login_rounded,            'color': const Color(0xFF3B82F6)};
      default:                    return {'icon': Icons.history_rounded,           'color': textMuted};
    }
  }

  String _relativeTime(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final dt   = DateTime.parse(dateStr).toLocal();
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 1)  return _isUrdu ? 'ابھی' : 'Just now';
      if (diff.inMinutes < 60) return _isUrdu ? '${diff.inMinutes} منٹ پہلے' : '${diff.inMinutes} min ago';
      if (diff.inHours   < 24) return _isUrdu ? '${diff.inHours} گھنٹے پہلے'  : '${diff.inHours} hr ago';
      return _isUrdu ? '${diff.inDays} دن پہلے' : '${diff.inDays}d ago';
    } catch (_) { return ''; }
  }

  // ── Build ────────────────────────────────────────────────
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

  // ── TOP BAR ──────────────────────────────────────────────
  Widget _buildTopBar() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [greenDark, greenMid],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Row(children: [
            // Logo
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
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('SabziDukan',
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                Text(
                  _isUrdu ? 'مالک' : 'Owner Dashboard',
                  style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ]),
            ),
            // Notification Bell
            GestureDetector(
              onTap: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationScreen()));
                _loadUnreadCount();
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
                if (_notificationCount > 0)
                  Positioned(
                    right: 4, top: 4,
                    child: Container(
                      width: 16, height: 16,
                      decoration: const BoxDecoration(color: Color(0xFFEF4444), shape: BoxShape.circle),
                      child: Center(
                        child: Text(
                          _notificationCount > 99 ? '99+' : '$_notificationCount',
                          style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ),
              ]),
            ),
            const SizedBox(width: 8),
            // Language Toggle
            GestureDetector(
              onTap: () => setState(() => _isUrdu = !_isUrdu),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5),
                ),
                child: Text(
                  _isUrdu ? 'EN' : 'اردو',
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  // ── TAB ROUTING ──────────────────────────────────────────
  Widget _getTabBody() {
    switch (_selectedTab) {
      case 0: return _buildDashboardTab();
      case 1: return _buildPeopleTab();
      case 2: return _buildReportsTab();
      case 3: return const VendorListScreen(embedded: true);
      case 4: return const OwnerProfileScreen(embedded: true);
      default: return _buildDashboardTab();
    }
  }

  // ── TAB 0 — DASHBOARD ────────────────────────────────────
  Widget _buildDashboardTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: greenAccent));
    }
    if (_errorMsg != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.wifi_off_rounded, size: 48, color: textMuted),
            const SizedBox(height: 12),
            Text(_errorMsg!, textAlign: TextAlign.center,
                style: const TextStyle(color: textMuted, fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _loadDashboard,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(_isUrdu ? 'دوبارہ کوشش' : 'Retry'),
              style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white),
            ),
          ]),
        ),
      );
    }

    return RefreshIndicator(
      color: greenAccent,
      onRefresh: _loadDashboard,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // ── Greeting Row ──
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  _isUrdu ? 'السلام علیکم 👋' : 'Good Day, Owner! 👋',
                  style: const TextStyle(color: textDark, fontSize: 14, fontWeight: FontWeight.w800),
                ),
                Text(
                  _isUrdu ? 'آج کی رپورٹ' : "Today's overview",
                  style: const TextStyle(color: textMuted, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ]),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: greenAccent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: greenAccent.withOpacity(0.3), width: 1.5),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.calendar_today_rounded, size: 11, color: greenAccent),
                const SizedBox(width: 4),
                Text(_todayLabel(),
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: greenAccent)),
              ]),
            ),
          ]),
          const SizedBox(height: 14),

          // ── Hero Sales Card ──
          _heroCard(),
          const SizedBox(height: 12),

          // ── Stats Grid ──
          Row(children: [
            Expanded(child: _statCard(
              Icons.payments_rounded,
              _isUrdu ? 'کیش' : 'Cash',
              _fmt(_cashCollected),
              const Color(0xFF3B82F6), const Color(0xFFEFF6FF),
            )),
            const SizedBox(width: 10),
            Expanded(child: _statCard(
              Icons.credit_card_rounded,
              _isUrdu ? 'ادھار' : 'Credit',
              _fmt(_creditGiven),
              const Color(0xFFF59E0B), const Color(0xFFFFFBEB),
            )),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _statCard(
              Icons.account_balance_wallet_rounded,
              _isUrdu ? 'واجبات' : 'Dues',
              _fmt(_outstandingDues),
              const Color(0xFFEF4444), const Color(0xFFFEF2F2),
            )),
            const SizedBox(width: 10),
            Expanded(child: _statCard(
              Icons.star_rounded,
              _isUrdu ? 'کمیشن' : 'Commission',
              _fmt(_commissionEarned),
              const Color(0xFF8B5CF6), const Color(0xFFF5F3FF),
            )),
          ]),
          const SizedBox(height: 10),

          // ── Payments Received Banner ──
          _infoTile(
            icon: Icons.moving_rounded,
            iconColor: const Color(0xFF3B82F6),
            bgColor: const Color(0xFFEFF6FF),
            borderColor: const Color(0xFF3B82F6),
            title: _isUrdu ? 'آج کی وصولی' : 'Payments Received Today',
            subtitle: _fmt(_paymentsReceived),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CustomerListScreen())),
          ),
          const SizedBox(height: 10),

          // ── Overdue Alert Banner ──
          if (_overdueCustomers > 0)
            _infoTile(
              icon: Icons.warning_amber_rounded,
              iconColor: const Color(0xFFEF4444),
              bgColor: const Color(0xFFFEF2F2),
              borderColor: const Color(0xFFEF4444),
              title: _isUrdu ? 'میعاد گزرے گاہک' : 'Overdue Customers',
              subtitle: _isUrdu
                  ? '$_overdueCustomers گاہک'
                  : '$_overdueCustomers customers overdue',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CustomerListScreen())),
              actionLabel: _isUrdu ? 'دیکھیں' : 'View',
              isAlert: true,
            ),
          if (_overdueCustomers > 0) const SizedBox(height: 18),
          if (_overdueCustomers == 0) const SizedBox(height: 8),

          // ── Quick Actions ──
          Text(
            _isUrdu ? 'فوری اقدامات' : 'Quick Actions',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textDark),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _quickAction(Icons.receipt_long_rounded, _isUrdu ? 'تمام فروخت' : 'All Sales',    greenAccent,             () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AllSalesScreen())))),
            const SizedBox(width: 10),
            Expanded(child: _quickAction(Icons.bar_chart_rounded,    _isUrdu ? 'روزانہ رپورٹ' : 'Daily Report', const Color(0xFF3B82F6), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DailyReportScreen())))),
            const SizedBox(width: 10),
            Expanded(child: _quickAction(Icons.history_rounded,      _isUrdu ? 'لاگ' : 'Activity',             const Color(0xFF8B5CF6), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ActivityLogScreen())))),
          ]),
          const SizedBox(height: 18),

          // ── Recent Activity ──
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(
              _isUrdu ? 'حالیہ سرگرمیاں' : 'Recent Activity',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark),
            ),
            GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ActivityLogScreen())),
              child: Text(
                _isUrdu ? 'سب دیکھیں' : 'See All',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: greenAccent),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          _recentActivity.isEmpty
              ? _emptyActivity()
              : _activityList(),
        ]),
      ),
    );
  }

  // ── Hero Sales Card ──────────────────────────────────────
  Widget _heroCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [greenDark, greenMid],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: greenDark.withOpacity(0.4), blurRadius: 18, offset: const Offset(0, 8))],
      ),
      child: Row(children: [
        Container(
          width: 48, height: 48,
          decoration: BoxDecoration(color: greenAccent.withOpacity(0.2), borderRadius: BorderRadius.circular(14)),
          child: const Center(child: Icon(Icons.trending_up_rounded, color: greenAccent, size: 24)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              _isUrdu ? 'آج کی کل فروخت' : "Today's Total Sales",
              style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 11, fontWeight: FontWeight.w600),
            ),
            Text(
              _fmt(_todaySales),
              style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900),
            ),
          ]),
        ),
        GestureDetector(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AllSalesScreen())),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: greenAccent.withOpacity(0.25), borderRadius: BorderRadius.circular(12)),
            child: Text(
              _isUrdu ? 'دیکھیں' : 'View',
              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ]),
    );
  }

  // ── Stat Card ────────────────────────────────────────────
  Widget _statCard(IconData icon, String label, String value, Color color, Color bg) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2), width: 1.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 34, height: 34,
          decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
          child: Center(child: Icon(icon, color: color, size: 17)),
        ),
        const SizedBox(height: 8),
        Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color.withOpacity(0.8))),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: color)),
      ]),
    );
  }

  // ── Info / Alert Tile ─────────────────────────────────────
  Widget _infoTile({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required Color borderColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    String? actionLabel,
    bool isAlert = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor.withOpacity(0.3), width: 1.5),
        ),
        child: Row(children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(color: iconColor.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
            child: Center(child: Icon(icon, color: iconColor, size: 20)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: iconColor)),
              Text(subtitle, style: TextStyle(fontSize: 11, color: iconColor.withOpacity(0.7), fontWeight: FontWeight.w600)),
            ]),
          ),
          if (actionLabel != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: iconColor, borderRadius: BorderRadius.circular(16)),
              child: Text(actionLabel, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
            )
          else
            Icon(Icons.chevron_right_rounded, color: iconColor.withOpacity(0.5)),
        ]),
      ),
    );
  }

  // ── Quick Action Button ───────────────────────────────────
  Widget _quickAction(IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.25), width: 1.5),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 5),
          Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color), textAlign: TextAlign.center),
        ]),
      ),
    );
  }

  // ── Activity Feed ─────────────────────────────────────────
  Widget _activityList() {
    final items = _recentActivity.take(10).toList();
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)],
      ),
      child: Column(
        children: items.asMap().entries.map((entry) {
          final i = entry.key;
          final a = entry.value;
          final actionType  = a['action_type']?.toString();
          final meta        = _actionMeta(actionType);
          final performedBy = a['performedByName']?.toString() ?? a['performed_by']?.toString() ?? '';
          final description = a['description']?.toString() ?? actionType ?? '';
          final timeStr     = a['performed_at']?.toString();

          return Column(children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: (meta['color'] as Color).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(child: Icon(meta['icon'] as IconData, color: meta['color'] as Color, size: 17)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      description,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textDark),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Row(children: [
                      if (performedBy.isNotEmpty) ...[
                        Text(performedBy,
                            style: const TextStyle(fontSize: 10, color: greenAccent, fontWeight: FontWeight.w600)),
                        const Text(' · ', style: TextStyle(fontSize: 10, color: textMuted)),
                      ],
                      Text(_relativeTime(timeStr),
                          style: const TextStyle(fontSize: 10, color: textMuted, fontWeight: FontWeight.w500)),
                    ]),
                  ]),
                ),
              ]),
            ),
            if (i < items.length - 1)
              const Divider(height: 1, color: Color(0xFFE8EFE9), indent: 60, endIndent: 14),
          ]);
        }).toList(),
      ),
    );
  }

  Widget _emptyActivity() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)],
      ),
      child: Center(
        child: Text(
          _isUrdu ? 'آج کوئی سرگرمی نہیں' : 'No activity today yet',
          style: const TextStyle(color: textMuted, fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  // ── TAB 1 — PEOPLE ───────────────────────────────────────
  Widget _buildPeopleTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          _isUrdu ? 'لوگوں کا انتظام' : 'People Management',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: textDark),
        ),
        const SizedBox(height: 4),
        Text(
          _isUrdu ? 'مینیجر، گاہک اور ملازمین' : 'Managers, customers & employees',
          style: const TextStyle(fontSize: 12, color: textMuted, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 16),
        _navCard(
          _isUrdu ? 'مینیجر' : 'Managers',
          _isUrdu ? 'تمام مینیجر دیکھیں، شامل کریں' : 'View, add & manage all managers',
          Icons.manage_accounts_rounded, greenAccent,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ManagerListScreen())),
        ),
        _navCard(
          _isUrdu ? 'گاہک' : 'Customers',
          _isUrdu ? 'تمام رجسٹرڈ گاہک' : 'All registered credit customers',
          Icons.people_rounded, const Color(0xFFF59E0B),
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CustomerListScreen())),
        ),
        _navCard(
          _isUrdu ? 'ملازمین' : 'Employees',
          _isUrdu ? 'تمام مینیجرز کے ملازمین' : 'Employees across all managers',
          Icons.badge_rounded, const Color(0xFF3B82F6),
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EmployeeListScreen())),
        ),
        _navCard(
          _isUrdu ? 'بغیر ایپ ادھار' : 'Off-App Credit',
          _isUrdu ? 'غیر رجسٹرڈ ادھار گاہک' : 'Unregistered credit customers',
          Icons.person_off_rounded, const Color(0xFFEF4444),
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OffAppCreditListScreen())),
        ),
      ]),
    );
  }

  // ── TAB 2 — REPORTS ──────────────────────────────────────
  Widget _buildReportsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          _isUrdu ? 'رپورٹس اور ریکارڈ' : 'Reports & Records',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: textDark),
        ),
        const SizedBox(height: 4),
        Text(
          _isUrdu ? 'تمام ٹرانزیکشن اور لاگ' : 'Transactions, logs & analytics',
          style: const TextStyle(fontSize: 12, color: textMuted, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 16),
        _navCard(
          _isUrdu ? 'تمام فروخت' : 'All Sales',
          _isUrdu ? 'مکمل فروخت تاریخ' : 'Filter & browse every transaction',
          Icons.receipt_long_rounded, const Color(0xFF3B82F6),
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AllSalesScreen())),
        ),
        _navCard(
          _isUrdu ? 'سرگرمی لاگ' : 'Activity Log',
          _isUrdu ? 'تمام مینیجر سرگرمیاں' : 'Every manager action, before & after',
          Icons.history_rounded, const Color(0xFF8B5CF6),
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ActivityLogScreen())),
        ),
        _navCard(
          _isUrdu ? 'روزانہ رپورٹ' : 'Daily Report',
          _isUrdu ? 'آج کی مکمل رپورٹ' : 'Full end-of-day report with PDF',
          Icons.bar_chart_rounded, greenAccent,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DailyReportScreen())),
        ),
        _navCard(
          _isUrdu ? 'کمیشن سیٹنگز' : 'Commission Settings',
          _isUrdu ? 'کمیشن ریٹ اور تاریخ' : 'View & update global commission rate',
          Icons.percent_rounded, const Color(0xFFF59E0B),
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CommissionSettingsScreen())),
        ),
      ]),
    );
  }

  // ── Nav Card ─────────────────────────────────────────────
  Widget _navCard(String title, String subtitle, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)],
        ),
        child: Row(children: [
          Container(
            width: 46, height: 46,
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(14)),
            child: Center(child: Icon(icon, color: color, size: 22)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark)),
              Text(subtitle, style: const TextStyle(fontSize: 12, color: textMuted, fontWeight: FontWeight.w600)),
            ]),
          ),
          Icon(Icons.chevron_right_rounded, color: color.withOpacity(0.5)),
        ]),
      ),
    );
  }

  // ── BOTTOM NAV ───────────────────────────────────────────
  Widget _buildBottomNav() {
    final tabs = _isUrdu
        ? ['ڈیش بورڈ', 'لوگ', 'رپورٹ', 'وینڈرز', 'سیٹنگز']
        : ['Dashboard', 'People', 'Reports', 'Vendors', 'Settings'];
    final icons = [
      Icons.dashboard_rounded,
      Icons.people_rounded,
      Icons.bar_chart_rounded,
      Icons.local_shipping_rounded,
      Icons.settings_rounded,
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
                  if (i == 0) _loadDashboard();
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
                    Text(
                      tabs[i],
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: selected ? greenAccent : textMuted,
                      ),
                    ),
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