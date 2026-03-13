// ============================================================
// SABZIDUKAN — VENDOR SCREENS (60–65)
// Screens: Dashboard, My Stock, Stock Detail,
//          My Earnings, Payout History, Vendor Profile
// Requirements: Section 7 (Vendor Consignment Module)
// CRITICAL: Commission NEVER shown to vendor (FR-12)
//
// FIXES APPLIED:
//   • _VendorStockTab now calls ApiService.getVendorStock()
//     (was calling a non-existent wrapper name)
//   • VendorStockDetailScreen now calls ApiService.getVendorStockDetail()
//     (was calling getVendorStockDetail which conflicted with owner overload)
//   • _VendorEarningsTab now calls ApiService.getVendorEarnings()
//   • _VendorProfileTab now calls ApiService.getVendorProfile()
//   • _CustomerSwitchPlaceholder: replaced bare `greenPrimary` with
//     local `_vendorPrimary` (greenPrimary lives in owner_constants and
//     is not re-exported; using it here caused a compile error)
// ============================================================

import 'package:flutter/material.dart';
import 'package:sabzidukan/Screens/Login_Screen.dart';
import '../../services/api_service.dart';
import '../../services/auth_storage.dart';
import '../Owner/owner_constants.dart' hide statusBadge, sectionCard, rowItem;
import '../Customer_Screen/Customer_Dashboard_Screen.dart'
    show
        toDouble,
        toInt,
        fmtDate,
        fmtDateTime,
        relTime,
        rowItem,
        statusBadge,
        fmtRs,
        CustomerDashboardScreen;

// ─────────────────────────────────────────────────────────────
// COLOUR PALETTE (vendor theme — teal/amber)
// ─────────────────────────────────────────────────────────────
const Color _vendorPrimary = Color(0xFF0D9488);   // teal-600
const Color _vendorDark    = Color(0xFF0F766E);   // teal-700
const Color _vendorLight   = Color(0xFF99F6E4);   // teal-200
const Color _earningsGold  = Color(0xFFF59E0B);   // amber-400
const Color _pendingRed    = Color(0xFFEF4444);
const Color _paidGreen     = Color(0xFF22C55E);
const Color _cardBg        = Color(0xFFF8FAFC);
const Color _textDark      = Color(0xFF1E293B);
const Color _textMid       = Color(0xFF64748B);
const Color _divider       = Color(0xFFE2E8F0);

// ─────────────────────────────────────────────────────────────
// LOCAL sectionCard — uses `child:` parameter.
// Defined here so vendor_screens.dart never relies on the
// Customer_Dashboard_Screen export whose signature may differ.
// ─────────────────────────────────────────────────────────────
Widget sectionCard({required String title, required Widget child}) {
  return Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 4),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2)),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Text(
            title,
            style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: _textDark),
          ),
        ),
        const Divider(height: 16, color: _divider),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
          child: child,
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────
// SHARED VENDOR WIDGETS
// ─────────────────────────────────────────────────────────────

Widget _statCard(String label, String value, IconData icon, Color color,
    {Color? bg}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    decoration: BoxDecoration(
      color: bg ?? Colors.white,
      borderRadius: BorderRadius.circular(14),
      boxShadow: [
        BoxShadow(
            color: color.withOpacity(0.12),
            blurRadius: 10,
            offset: const Offset(0, 4))
      ],
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: color, size: 18),
        ),
        const Spacer(),
      ]),
      const SizedBox(height: 10),
      Text(value,
          style: TextStyle(
              fontSize: 18, fontWeight: FontWeight.w900, color: color)),
      const SizedBox(height: 2),
      Text(label, style: const TextStyle(fontSize: 11, color: _textMid)),
    ]),
  );
}

Widget _errorRetry(bool isUrdu, VoidCallback onRetry) {
  return Center(
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.wifi_off_rounded, size: 52, color: Colors.grey.shade400),
      const SizedBox(height: 10),
      Text(isUrdu ? 'سرور ایرر' : 'Server error',
          style: const TextStyle(color: _textMid)),
      const SizedBox(height: 14),
      ElevatedButton(
        onPressed: onRetry,
        style: ElevatedButton.styleFrom(
            backgroundColor: _vendorPrimary,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10))),
        child: Text(isUrdu ? 'دوبارہ کوشش' : 'Retry',
            style: const TextStyle(color: Colors.white)),
      ),
    ]),
  );
}

// ─────────────────────────────────────────────────────────────
// SCREEN 60 — VENDOR DASHBOARD SHELL + TABS
// ─────────────────────────────────────────────────────────────
class VendorDashboardScreen extends StatefulWidget {
  final bool isUrdu;
  final bool isAlsoCustomer;
  const VendorDashboardScreen(
      {super.key, this.isUrdu = false, this.isAlsoCustomer = false});

  @override
  State<VendorDashboardScreen> createState() => _VendorDashboardScreenState();
}

class _VendorDashboardScreenState extends State<VendorDashboardScreen> {
  int _tab = 0;
  late bool _isUrdu;

  @override
  void initState() {
    super.initState();
    _isUrdu = widget.isUrdu;
  }

  void _toggleLang() => setState(() => _isUrdu = !_isUrdu);

  @override
  Widget build(BuildContext context) {
    final tabs = [
      _VendorHomeTab(isUrdu: _isUrdu),
      _VendorStockTab(isUrdu: _isUrdu),
      _VendorEarningsTab(isUrdu: _isUrdu),
      _VendorProfileTab(
        isUrdu: _isUrdu,
        isAlsoCustomer: widget.isAlsoCustomer,
        onLangToggle: _toggleLang,
      ),
    ];

    final navItems = [
      BottomNavigationBarItem(
          icon: const Icon(Icons.dashboard_rounded),
          label: _isUrdu ? 'ڈیش بورڈ' : 'Home'),
      BottomNavigationBarItem(
          icon: const Icon(Icons.inventory_2_rounded),
          label: _isUrdu ? 'اسٹاک' : 'Stock'),
      BottomNavigationBarItem(
          icon: const Icon(Icons.payments_rounded),
          label: _isUrdu ? 'آمدنی' : 'Earnings'),
      BottomNavigationBarItem(
          icon: const Icon(Icons.person_rounded),
          label: _isUrdu ? 'پروفائل' : 'Profile'),
    ];

    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F5F9),
        body: IndexedStack(index: _tab, children: tabs),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _tab,
          onTap: (i) => setState(() => _tab = i),
          type: BottomNavigationBarType.fixed,
          selectedItemColor: _vendorPrimary,
          unselectedItemColor: _textMid,
          selectedLabelStyle:
              const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
          unselectedLabelStyle: const TextStyle(fontSize: 11),
          items: navItems,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// SCREEN 60 — VENDOR HOME TAB (Dashboard summary)
// ─────────────────────────────────────────────────────────────
class _VendorHomeTab extends StatefulWidget {
  final bool isUrdu;
  const _VendorHomeTab({required this.isUrdu});
  @override
  State<_VendorHomeTab> createState() => _VendorHomeTabState();
}

class _VendorHomeTabState extends State<_VendorHomeTab> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      // FIX: ApiService.getVendorDashboard() — single definition, correct path
      final res = await ApiService.getVendorDashboard();
      if (res['success'] == true) {
        setState(() {
          _data = res['data'];
          _loading = false;
        });
      } else {
        setState(() {
          _error = true;
          _loading = false;
        });
      }
    } catch (_) {
      setState(() {
        _error = true;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.isUrdu;
    return RefreshIndicator(
      color: _vendorPrimary,
      onRefresh: _load,
      child: CustomScrollView(slivers: [
        SliverAppBar(
          expandedHeight: 160,
          pinned: true,
          backgroundColor: _vendorPrimary,
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [_vendorDark, _vendorPrimary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.storefront_rounded,
                              color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Text(u ? 'وینڈر پینل' : 'Vendor Panel',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700)),
                      ]),
                      const SizedBox(height: 12),
                      Text(
                        _data?['vendorName'] ??
                            (u ? 'لوڈ ہو رہا ہے...' : 'Loading...'),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w900),
                      ),
                      Text(
                        _data?['vendorId'] ?? '',
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.75),
                            fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_loading)
          const SliverFillRemaining(
              child: Center(
                  child:
                      CircularProgressIndicator(color: _vendorPrimary)))
        else if (_error)
          SliverFillRemaining(child: _errorRetry(u, _load))
        else
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // 4 stat cards
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.5,
                  children: [
                    _statCard(
                      u ? 'موجودہ اسٹاک' : 'Stock in Shop',
                      '${toDouble(_data!['totalRemainingKg']).toStringAsFixed(1)} kg',
                      Icons.inventory_2_rounded,
                      _vendorPrimary,
                    ),
                    _statCard(
                      u ? 'آج فروخت' : 'Sold Today',
                      '${toDouble(_data!['todaySoldKg']).toStringAsFixed(1)} kg',
                      Icons.trending_up_rounded,
                      _earningsGold,
                    ),
                    _statCard(
                      u ? 'باقی آمدنی' : 'Pending Earnings',
                      fmtRs(toDouble(_data!['pendingPayout'])),
                      Icons.account_balance_wallet_rounded,
                      _pendingRed,
                    ),
                    _statCard(
                      u ? 'کل وصول' : 'Total Received',
                      fmtRs(toDouble(_data!['totalReceived'])),
                      Icons.check_circle_rounded,
                      _paidGreen,
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Active stock summary
                if ((_data!['activeStock'] as List? ?? []).isNotEmpty) ...[
                  sectionCard(
                    title: u ? 'فعال اسٹاک' : 'Active Stock',
                    child: Column(
                      children:
                          (_data!['activeStock'] as List).map((s) {
                        final rem = toDouble(s['remaining_kg']);
                        final total = toDouble(s['quantity_kg']);
                        final sold = toDouble(s['sold_kg']);
                        final pct = total > 0 ? sold / total : 0.0;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Expanded(
                                  child: Text(s['vegetable_name'] ?? '',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: _textDark)),
                                ),
                                Text(
                                  '${rem.toStringAsFixed(1)} kg ${u ? 'باقی' : 'left'}',
                                  style: const TextStyle(
                                      fontSize: 12, color: _textMid),
                                ),
                              ]),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: pct.clamp(0.0, 1.0),
                                  backgroundColor: _divider,
                                  color: _vendorPrimary,
                                  minHeight: 6,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${sold.toStringAsFixed(1)} kg ${u ? 'فروخت' : 'sold'} / ${total.toStringAsFixed(1)} kg ${u ? 'لایا' : 'brought'}',
                                style: const TextStyle(
                                    fontSize: 11, color: _textMid),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ]),
            ),
          ),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// SCREEN 61 — MY STOCK LIST
// FIX: was referencing ApiService.getVendorStock() which had a
//      signature clash with owner overload. Now calls the unified
//      vendor-only getVendorStock() defined in api_service.dart.
// ─────────────────────────────────────────────────────────────
class _VendorStockTab extends StatefulWidget {
  final bool isUrdu;
  const _VendorStockTab({required this.isUrdu});
  @override
  State<_VendorStockTab> createState() => _VendorStockTabState();
}

class _VendorStockTabState extends State<_VendorStockTab> {
  List _items = [];
  bool _loading = true;
  bool _error = false;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      // FIX: getVendorStock() — no int param, optional status string
      final res = await ApiService.getVendorStock(
          status: _filter == 'all' ? null : _filter);
      if (res['success'] == true) {
        setState(() {
          _items = res['data'] ?? [];
          _loading = false;
        });
      } else {
        setState(() {
          _error = true;
          _loading = false;
        });
      }
    } catch (_) {
      setState(() {
        _error = true;
        _loading = false;
      });
    }
  }

  List get _filtered {
    if (_filter == 'all') return _items;
    return _items.where((i) => (i['status'] ?? '') == _filter).toList();
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.isUrdu;
    final filters = [
      ('all', u ? 'سب' : 'All'),
      ('active', u ? 'فعال' : 'Active'),
      ('closed', u ? 'بند' : 'Closed'),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: _vendorPrimary,
        title: Text(u ? 'میرا اسٹاک' : 'My Stock',
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w800)),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: Row(
              children: filters
                  .map((f) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(f.$2),
                          selected: _filter == f.$1,
                          onSelected: (_) =>
                              setState(() => _filter = f.$1),
                          selectedColor: Colors.white,
                          backgroundColor:
                              Colors.white.withOpacity(0.2),
                          labelStyle: TextStyle(
                            color: _filter == f.$1
                                ? _vendorPrimary
                                : Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                          showCheckmark: false,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20)),
                        ),
                      ))
                  .toList(),
            ),
          ),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: _vendorPrimary))
          : _error
              ? _errorRetry(u, _load)
              : RefreshIndicator(
                  color: _vendorPrimary,
                  onRefresh: _load,
                  child: _filtered.isEmpty
                      ? Center(
                          child: Text(
                              u ? 'کوئی اسٹاک نہیں' : 'No stock records',
                              style:
                                  const TextStyle(color: _textMid)))
                      : ListView.builder(
                          padding: const EdgeInsets.all(14),
                          itemCount: _filtered.length,
                          itemBuilder: (ctx, i) =>
                              _StockTile(item: _filtered[i], isUrdu: u),
                        ),
                ),
    );
  }
}

class _StockTile extends StatelessWidget {
  final Map item;
  final bool isUrdu;
  const _StockTile({required this.item, required this.isUrdu});

  @override
  Widget build(BuildContext context) {
    final u = isUrdu;
    final isActive = (item['status'] ?? '') == 'active';
    final qty = toDouble(item['quantity_kg']);
    final sold = toDouble(item['sold_kg']);
    final rem = toDouble(item['remaining_kg'] ?? (qty - sold));
    final ret = toDouble(item['returned_kg']);
    final pct = qty > 0 ? sold / qty : 0.0;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VendorStockDetailScreen(
            stockId: toInt(item['id']),
            vegetableName: item['vegetable_name'] ?? '',
            isUrdu: u,
          ),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: isActive
                  ? _vendorPrimary.withOpacity(0.3)
                  : _divider),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 2))
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: (isActive ? _vendorPrimary : _textMid)
                        .withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.eco_rounded,
                      color: isActive ? _vendorPrimary : _textMid,
                      size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(item['vegetable_name'] ?? '',
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: _textDark)),
                    Text(fmtDate(item['intake_date']),
                        style: const TextStyle(
                            fontSize: 12, color: _textMid)),
                  ]),
                ),
                statusBadge(
                  isActive
                      ? (u ? 'فعال' : 'Active')
                      : (u ? 'بند' : 'Closed'),
                  isActive ? _paidGreen : _textMid,
                ),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                _kgChip(u ? 'لایا' : 'Brought', qty, _vendorPrimary),
                const SizedBox(width: 8),
                _kgChip(u ? 'فروخت' : 'Sold', sold, _earningsGold),
                const SizedBox(width: 8),
                _kgChip(u ? 'باقی' : 'Remaining', rem, _pendingRed),
                if (ret > 0) ...[
                  const SizedBox(width: 8),
                  _kgChip(u ? 'واپس' : 'Returned', ret, _textMid),
                ],
              ]),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: pct.clamp(0.0, 1.0),
                  backgroundColor: _divider,
                  color: _vendorPrimary,
                  minHeight: 6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kgChip(String label, double val, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(children: [
          Text('${val.toStringAsFixed(1)}',
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: color)),
          Text(label,
              style: const TextStyle(fontSize: 10, color: _textMid)),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// SCREEN 62 — STOCK DETAIL
// FIX: now calls ApiService.getVendorStockDetail(stockId)
//      (previously name-clashed with owner overload getVendorStock(int))
// ─────────────────────────────────────────────────────────────
class VendorStockDetailScreen extends StatefulWidget {
  final int stockId;
  final String vegetableName;
  final bool isUrdu;
  const VendorStockDetailScreen({
    super.key,
    required this.stockId,
    required this.vegetableName,
    this.isUrdu = false,
  });

  @override
  State<VendorStockDetailScreen> createState() =>
      _VendorStockDetailScreenState();
}

class _VendorStockDetailScreenState extends State<VendorStockDetailScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      // FIX: getVendorStockDetail(int) — correct vendor self-service endpoint
      final res = await ApiService.getVendorStockDetail(widget.stockId);
      if (res['success'] == true) {
        setState(() {
          _data = res['data'];
          _loading = false;
        });
      } else {
        setState(() {
          _error = true;
          _loading = false;
        });
      }
    } catch (_) {
      setState(() {
        _error = true;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.isUrdu;
    return Directionality(
      textDirection: u ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F5F9),
        appBar: AppBar(
          backgroundColor: _vendorPrimary,
          title: Text(widget.vegetableName,
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w800)),
          iconTheme: const IconThemeData(color: Colors.white),
          elevation: 0,
        ),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(color: _vendorPrimary))
            : _error
                ? _errorRetry(u, _load)
                : RefreshIndicator(
                    color: _vendorPrimary,
                    onRefresh: _load,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      child: Column(children: [
                        _summaryCard(u),
                        const SizedBox(height: 16),
                        _dailySalesCard(u),
                        const SizedBox(height: 16),
                        if (toDouble(_data!['returned_kg']) > 0)
                          _returnCard(u),
                      ]),
                    ),
                  ),
      ),
    );
  }

  Widget _summaryCard(bool u) {
    final d = _data!;
    final qty = toDouble(d['quantity_kg']);
    final sold = toDouble(d['sold_kg']);
    final rem = toDouble(d['remaining_kg'] ?? (qty - sold));
    final ret = toDouble(d['returned_kg']);
    final isActive = (d['status'] ?? '') == 'active';

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [_vendorDark, _vendorPrimary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(18),
      child:
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(d['vegetable_name'] ?? '',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w900)),
          const Spacer(),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isActive
                  ? Colors.white.withOpacity(0.25)
                  : Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
                isActive
                    ? (u ? 'فعال' : 'Active')
                    : (u ? 'بند' : 'Closed'),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700)),
          ),
        ]),
        const SizedBox(height: 4),
        Text(fmtDateTime(d['intake_date']),
            style: TextStyle(
                color: Colors.white.withOpacity(0.75), fontSize: 12)),
        const SizedBox(height: 16),
        Row(children: [
          _glassChip(u ? 'لایا' : 'Brought', '${qty.toStringAsFixed(1)} kg'),
          const SizedBox(width: 10),
          _glassChip(u ? 'فروخت' : 'Sold', '${sold.toStringAsFixed(1)} kg'),
          const SizedBox(width: 10),
          _glassChip(u ? 'باقی' : 'Left', '${rem.toStringAsFixed(1)} kg'),
          if (ret > 0) ...[
            const SizedBox(width: 10),
            _glassChip(
                u ? 'واپس' : 'Returned', '${ret.toStringAsFixed(1)} kg'),
          ],
        ]),
        const SizedBox(height: 12),
        // Net earnings shown — commission NEVER shown (FR-12)
        Row(children: [
          Icon(Icons.payments_rounded,
              color: Colors.white.withOpacity(0.8), size: 16),
          const SizedBox(width: 6),
          Text(
            u
                ? 'کل آمدنی: ${fmtRs(toDouble(d['netEarnings']))}'
                : 'Net Earnings: ${fmtRs(toDouble(d['netEarnings']))}',
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 14),
          ),
        ]),
      ]),
    );
  }

  Widget _glassChip(String label, String val) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(children: [
          Text(val,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 13)),
          Text(label,
              style: TextStyle(
                  color: Colors.white.withOpacity(0.75), fontSize: 10)),
        ]),
      ),
    );
  }

  Widget _dailySalesCard(bool u) {
    final sales = (_data!['dailySales'] as List? ?? []);
    if (sales.isEmpty) {
      return sectionCard(
        title: u ? 'یومیہ فروخت' : 'Daily Sales',
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
                u ? 'ابھی کوئی فروخت نہیں' : 'No sales yet',
                style: const TextStyle(color: _textMid)),
          ),
        ),
      );
    }

    return sectionCard(
      title: u ? 'یومیہ فروخت کی تفصیل' : 'Daily Sales Breakdown',
      child: Column(
        children: sales.map((s) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _vendorPrimary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.calendar_today_rounded,
                    color: _vendorPrimary, size: 16),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(fmtDate(s['sale_date']),
                      style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: _textDark)),
                  Text(
                    '${toDouble(s['sold_kg']).toStringAsFixed(2)} kg',
                    style:
                        const TextStyle(fontSize: 12, color: _textMid),
                  ),
                ]),
              ),
              Text(
                fmtRs(toDouble(s['net_amount'])),
                style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _vendorPrimary,
                    fontSize: 13),
              ),
            ]),
          );
        }).toList(),
      ),
    );
  }

  Widget _returnCard(bool u) {
    final d = _data!;
    return sectionCard(
      title: u ? 'اسٹاک واپسی' : 'Stock Returned to Vendor',
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _earningsGold.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.undo_rounded,
              color: _earningsGold, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Text(
              '${toDouble(d['returned_kg']).toStringAsFixed(2)} kg ${u ? 'واپس کیا' : 'returned'}',
              style: const TextStyle(
                  fontWeight: FontWeight.w700, color: _textDark),
            ),
            if (d['return_date'] != null)
              Text(fmtDateTime(d['return_date']),
                  style:
                      const TextStyle(fontSize: 12, color: _textMid)),
          ]),
        ),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// SCREEN 63 — MY EARNINGS + Screen 64 (Payout History)
// FIX: calls ApiService.getVendorEarnings() (unified, no duplicate)
// ─────────────────────────────────────────────────────────────
class _VendorEarningsTab extends StatefulWidget {
  final bool isUrdu;
  const _VendorEarningsTab({required this.isUrdu});
  @override
  State<_VendorEarningsTab> createState() => _VendorEarningsTabState();
}

class _VendorEarningsTabState extends State<_VendorEarningsTab>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  Map<String, dynamic>? _data;
  bool _loading = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      // FIX: getVendorEarnings() — single definition, correct path
      final res = await ApiService.getVendorEarnings();
      if (res['success'] == true) {
        setState(() {
          _data = res['data'];
          _loading = false;
        });
      } else {
        setState(() {
          _error = true;
          _loading = false;
        });
      }
    } catch (_) {
      setState(() {
        _error = true;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.isUrdu;
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: _vendorPrimary,
        title: Text(u ? 'میری آمدنی' : 'My Earnings',
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w800)),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle: const TextStyle(
              fontWeight: FontWeight.w700, fontSize: 13),
          tabs: [
            Tab(text: u ? 'آمدنی' : 'Earnings'),
            Tab(text: u ? 'ادائیگی' : 'Payouts'),
          ],
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: _vendorPrimary))
          : _error
              ? _errorRetry(u, _load)
              : TabBarView(
                  controller: _tabs,
                  children: [
                    _EarningsView(
                        data: _data!, isUrdu: u, onRefresh: _load),
                    _PayoutsView(
                        data: _data!, isUrdu: u, onRefresh: _load),
                  ],
                ),
    );
  }
}

// Screen 63 — Earnings breakdown
class _EarningsView extends StatelessWidget {
  final Map<String, dynamic> data;
  final bool isUrdu;
  final Future<void> Function() onRefresh;
  const _EarningsView(
      {required this.data,
      required this.isUrdu,
      required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final u = isUrdu;
    final totalNet = toDouble(data['totalNetEarnings']);
    final pending = toDouble(data['pendingPayout']);
    final totalPaid = toDouble(data['totalPaid']);
    final breakdown = (data['earningsByVegetable'] as List? ?? []);

    return RefreshIndicator(
      color: _vendorPrimary,
      onRefresh: onRefresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          // Pending payout — prominent banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: pending > 0
                    ? [const Color(0xFFDC2626), _pendingRed]
                    : [const Color(0xFF16A34A), _paidGreen],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(
                  pending > 0
                      ? Icons.account_balance_wallet_rounded
                      : Icons.check_circle_rounded,
                  color: Colors.white,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Text(
                  u ? 'باقی وصول کرنا ہے' : 'Pending Collection',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600),
                ),
              ]),
              const SizedBox(height: 8),
              Text(
                fmtRs(pending),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w900),
              ),
            ]),
          ),
          const SizedBox(height: 14),

          Row(children: [
            Expanded(
              child: _statCard(
                u ? 'کل آمدنی' : 'Total Earned',
                fmtRs(totalNet),
                Icons.trending_up_rounded,
                _vendorPrimary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _statCard(
                u ? 'کل وصول' : 'Total Received',
                fmtRs(totalPaid),
                Icons.check_circle_outline_rounded,
                _paidGreen,
              ),
            ),
          ]),
          const SizedBox(height: 16),

          sectionCard(
            title: u ? 'سبزی کے مطابق آمدنی' : 'Earnings by Vegetable',
            child: breakdown.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                          u ? 'ابھی کوئی فروخت نہیں' : 'No sales yet',
                          style: const TextStyle(color: _textMid)),
                    ),
                  )
                : Column(
                    children: breakdown.map((b) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Row(children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: _vendorPrimary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.eco_rounded,
                                color: _vendorPrimary, size: 16),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                              Text(b['vegetable_name'] ?? '',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: _textDark)),
                              Text(
                                '${toDouble(b['total_kg_sold']).toStringAsFixed(2)} kg ${u ? 'فروخت' : 'sold'}',
                                style: const TextStyle(
                                    fontSize: 11, color: _textMid),
                              ),
                            ]),
                          ),
                          Text(
                            fmtRs(toDouble(b['net_earnings'])),
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: _vendorPrimary,
                                fontSize: 14),
                          ),
                        ]),
                      );
                    }).toList(),
                  ),
          ),
        ]),
      ),
    );
  }
}

// Screen 64 — Payout history
class _PayoutsView extends StatelessWidget {
  final Map<String, dynamic> data;
  final bool isUrdu;
  final Future<void> Function() onRefresh;
  const _PayoutsView(
      {required this.data,
      required this.isUrdu,
      required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final u = isUrdu;
    final payouts = (data['payouts'] as List? ?? []);

    return RefreshIndicator(
      color: _vendorPrimary,
      onRefresh: onRefresh,
      child: payouts.isEmpty
          ? Center(
              child: Text(
                  u ? 'ابھی کوئی ادائیگی نہیں' : 'No payouts yet',
                  style: const TextStyle(color: _textMid)))
          : ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: payouts.length,
              itemBuilder: (ctx, i) {
                final p = payouts[i];
                final amount = toDouble(p['amount']);
                final balance = toDouble(p['balance_after'] ?? 0);

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 2))
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Row(children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _paidGreen.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.payments_rounded,
                              color: _paidGreen, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                            Text(
                                fmtDateTime(
                                    p['created_at'] ?? p['paid_at']),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                    color: _textDark)),
                            if (p['manager_name'] != null)
                              Text(
                                '${u ? 'مینجر' : 'By'}: ${p['manager_name']}',
                                style: const TextStyle(
                                    fontSize: 11, color: _textMid),
                              ),
                          ]),
                        ),
                        Text(
                          fmtRs(amount),
                          style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                              color: _paidGreen),
                        ),
                      ]),
                      if (balance > 0) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: _pendingRed.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(children: [
                            const Icon(Icons.info_outline_rounded,
                                color: _pendingRed, size: 14),
                            const SizedBox(width: 6),
                            Text(
                              '${u ? 'باقی بیلنس' : 'Balance after'}: ${fmtRs(balance)}',
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: _pendingRed,
                                  fontWeight: FontWeight.w600),
                            ),
                          ]),
                        ),
                      ],
                    ]),
                  ),
                );
              },
            ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// SCREEN 65 — VENDOR PROFILE
// FIX: calls ApiService.getVendorProfile() (correct path, no duplicate)
// ─────────────────────────────────────────────────────────────
class _VendorProfileTab extends StatefulWidget {
  final bool isUrdu;
  final bool isAlsoCustomer;
  final VoidCallback onLangToggle;
  const _VendorProfileTab(
      {required this.isUrdu,
      required this.isAlsoCustomer,
      required this.onLangToggle});
  @override
  State<_VendorProfileTab> createState() => _VendorProfileTabState();
}

class _VendorProfileTabState extends State<_VendorProfileTab> {
  Map<String, dynamic>? _profile;
  bool _loading = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      // FIX: getVendorProfile() — single definition, correct path
      final res = await ApiService.getVendorProfile();
      if (res['success'] == true) {
        setState(() {
          _profile = res['data'];
          _loading = false;
        });
      } else {
        setState(() {
          _error = true;
          _loading = false;
        });
      }
    } catch (_) {
      setState(() {
        _error = true;
        _loading = false;
      });
    }
  }

  void _onLogout() {
    final u = widget.isUrdu;
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: u ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18)),
          title: Text(u ? 'لاگ آؤٹ' : 'Logout'),
          content: Text(u
              ? 'کیا آپ واقعی لاگ آؤٹ کرنا چاہتے ہیں؟'
              : 'Are you sure you want to logout?'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(u ? 'نہیں' : 'Cancel')),
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await AuthStorage.clearAll();
                if (context.mounted) {
                  Navigator.of(context).pushAndRemoveUntil(
  MaterialPageRoute(builder: (_) => const LoginScreen()),
  (route) => false,
);
                }
              },
              child: Text(u ? 'ہاں' : 'Logout',
                  style: const TextStyle(color: _pendingRed)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.isUrdu;

    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: _vendorPrimary));
    }
    if (_error) {
      return _errorRetry(u, _load);
    }

    final name = _profile?['vendorName'] ?? '';
    final initials = name
        .trim()
        .split(' ')
        .take(2)
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
        .join();

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: CustomScrollView(slivers: [
        SliverAppBar(
          expandedHeight: 200,
          pinned: true,
          backgroundColor: _vendorPrimary,
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [_vendorDark, _vendorPrimary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: SafeArea(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: Colors.white.withOpacity(0.2),
                      child: Text(
                        initials.isEmpty ? 'V' : initials,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w900),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(name,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    if (widget.isAlsoCustomer)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          u ? 'کسٹمر + وینڈر' : 'Customer + Vendor',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              sectionCard(
                title: u ? 'وینڈر معلومات' : 'Vendor Info',
                child: Column(children: [
                  rowItem(u ? 'نام' : 'Vendor Name',
                      _profile?['vendorName'] ?? '—'),
                  rowItem(u ? 'وینڈر ID' : 'Vendor ID',
                      _profile?['vendorId'] ?? '—'),
                  rowItem(
                      u ? 'فون' : 'Phone', _profile?['phone'] ?? '—'),
                  rowItem(u ? 'رجسٹریشن' : 'Member Since',
                      fmtDate(_profile?['createdAt'])),
                ]),
              ),
              const SizedBox(height: 14),

              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2))
                  ],
                ),
                child: Column(children: [
                  _settingTile(
                    icon: Icons.language_rounded,
                    title: u ? 'زبان' : 'Language',
                    subtitle: u ? 'اردو ← English' : 'English → اردو',
                    iconColor: _vendorPrimary,
                    onTap: widget.onLangToggle,
                  ),
                  _dividerLine(),

                  if (widget.isAlsoCustomer) ...[
                    _settingTile(
                      icon: Icons.swap_horiz_rounded,
                      title: u
                          ? 'کسٹمر ویو پر جائیں'
                          : 'Switch to Customer View',
                      subtitle: u
                          ? 'آپ کا کسٹمر اکاؤنٹ'
                          : 'View your customer account',
                      iconColor: _earningsGold,
                      onTap: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                _CustomerSwitchPlaceholder(isUrdu: u),
                          ),
                        );
                      },
                    ),
                    _dividerLine(),
                  ],

                  _settingTile(
                    icon: Icons.logout_rounded,
                    title: u ? 'لاگ آؤٹ' : 'Logout',
                    iconColor: _pendingRed,
                    onTap: _onLogout,
                    titleColor: _pendingRed,
                  ),
                ]),
              ),
              const SizedBox(height: 20),
              Center(
                child: Text('SabziDukan v1.0.0',
                    style: TextStyle(
                        color: Colors.grey.shade400, fontSize: 11)),
              ),
              const SizedBox(height: 20),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _dividerLine() =>
      const Divider(height: 1, color: _divider, indent: 16, endIndent: 16);

  Widget _settingTile({
    required IconData icon,
    required String title,
    String? subtitle,
    required Color iconColor,
    required VoidCallback onTap,
    Color? titleColor,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(title,
          style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: titleColor ?? _textDark)),
      subtitle: subtitle != null
          ? Text(subtitle,
              style: const TextStyle(fontSize: 11, color: _textMid))
          : null,
      trailing:
          const Icon(Icons.chevron_right_rounded, color: _textMid),
      onTap: onTap,
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Switch back to Customer View from Vendor Profile (Screen 65)
// isAlsoVendor: true keeps the "Switch to Vendor View" button
// visible on the customer profile so the user can switch back.
// ─────────────────────────────────────────────────────────────
class _CustomerSwitchPlaceholder extends StatelessWidget {
  final bool isUrdu;
  const _CustomerSwitchPlaceholder({required this.isUrdu});

  @override
  Widget build(BuildContext context) {
    return CustomerDashboardScreen(
      isUrdu: isUrdu,
    );
  }
}