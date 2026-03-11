// lib/screens/Owner/owner_customers_screen.dart
// ============================================================
// SCREEN 13 — Customer List  |  SCREEN 14 — Customer Detail
// Fully connected to DB — all features wired
// ============================================================

import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import 'owner_constants.dart';

// ─────────────────────────────────────────────────────────────
// HELPERS
// ─────────────────────────────────────────────────────────────
String fmtRs(double v) => 'Rs ${v.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';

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

// ─────────────────────────────────────────────────────────────
// SCREEN 13 — Customer List
// ─────────────────────────────────────────────────────────────
class CustomerListScreen extends StatefulWidget {
  const CustomerListScreen({super.key});
  @override State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen> {
  bool _isUrdu = false;
  final _searchCtrl = TextEditingController();
  String _search = '';
  String _filter = 'All';

  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _customers = [];

  // Summary stats derived from the list
  int    _overdueCount = 0;
  double _totalOutstanding = 0;

  @override
  void initState() {
    super.initState();
    _fetchCustomers();
    _searchCtrl.addListener(() {
      if (_search != _searchCtrl.text) {
        _search = _searchCtrl.text;
        Future.delayed(const Duration(milliseconds: 400), () {
          if (_search == _searchCtrl.text) _fetchCustomers();
        });
      }
    });
  }

  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  Future<void> _fetchCustomers() async {
    setState(() { _isLoading = true; _error = null; });

    // 'Inactive' filter is client-side — send no filter to API, filter locally
    final apiFilter = (_filter == 'Inactive' || _filter == 'All') ? null : _filter;

    final res = await ApiService.getCustomers(
      search: _search.isEmpty ? null : _search,
      filter: apiFilter,
    );
    if (!mounted) return;
    if (res['success'] == true) {
      List<Map<String, dynamic>> all = List<Map<String, dynamic>>.from(res['data']);

      // Client-side Inactive filter
      if (_filter == 'Inactive') {
        all = all.where((c) => c['is_active'] == 0 || c['is_active'] == false).toList();
      }

      final overdue     = all.where((c) => c['isOverdue'] == true || c['isOverdue'] == 1).length;
      final outstanding = all.fold<double>(0, (sum, c) =>
          sum + (double.tryParse(c['outstandingBalance']?.toString() ?? '0') ?? 0));

      setState(() {
        _customers       = all;
        _overdueCount    = overdue;
        _totalOutstanding = outstanding;
        _isLoading       = false;
      });
    } else {
      setState(() { _error = res['message'] ?? 'Failed to load'; _isLoading = false; });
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
            titleEn: 'All Customers',
            titleUr: 'تمام گاہک',
            isUrdu: _isUrdu,
            onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
          ),

          // ── Summary Bar ──
          if (!_isLoading && _customers.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE8EFE9)),
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                  _summaryChip(
                    icon: Icons.people_rounded,
                    label: _isUrdu ? 'گاہک' : 'Customers',
                    value: '${_customers.length}',
                    color: greenAccent,
                  ),
                  Container(width: 1, height: 32, color: const Color(0xFFE8EFE9)),
                  _summaryChip(
                    icon: Icons.warning_amber_rounded,
                    label: _isUrdu ? 'بقایا' : 'Overdue',
                    value: '$_overdueCount',
                    color: const Color(0xFFEF4444),
                  ),
                  Container(width: 1, height: 32, color: const Color(0xFFE8EFE9)),
                  _summaryChip(
                    icon: Icons.currency_rupee_rounded,
                    label: _isUrdu ? 'واجبات' : 'Outstanding',
                    value: fmtRs(_totalOutstanding),
                    color: const Color(0xFFF59E0B),
                  ),
                ]),
              ),
            ),

          // ── Overdue Banner ──
          if (!_isLoading && _overdueCount > 0)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.3)),
              ),
              child: Row(children: [
                const Icon(Icons.warning_amber_rounded, color: Color(0xFFEF4444), size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(
                  _isUrdu
                      ? '$_overdueCount گاہکوں کی ادائیگی میعاد گزر چکی ہے'
                      : '$_overdueCount customers have overdue payments',
                  style: const TextStyle(fontSize: 12, color: Color(0xFFEF4444), fontWeight: FontWeight.w700),
                )),
                GestureDetector(
                  onTap: () { setState(() => _filter = 'Overdue'); _fetchCustomers(); },
                  child: const Text('View', style: TextStyle(fontSize: 12, color: Color(0xFFEF4444),
                      fontWeight: FontWeight.w700, decoration: TextDecoration.underline)),
                ),
              ]),
            ),

          // ── Search ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: _isUrdu ? 'نام، فون، ID سے تلاش کریں' : 'Search by name, phone, ID...',
                prefixIcon: const Icon(Icons.search_rounded, color: textMuted, size: 20),
                suffixIcon: _search.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () { _searchCtrl.clear(); _search = ''; _fetchCustomers(); })
                    : null,
                filled: true, fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: greenAccent, width: 1.5)),
              ),
            ),
          ),

          // ── Filter Chips ──
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Row(children: [
              for (final f in ['All', 'Overdue', 'Clear', 'Inactive'])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () { setState(() => _filter = f); _fetchCustomers(); },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: _filter == f ? greenAccent : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _filter == f ? greenAccent : const Color(0xFFE8EFE9)),
                      ),
                      child: Text(
                        _isUrdu
                            ? const {'All': 'سب', 'Overdue': 'بقایا', 'Clear': 'کلیئر', 'Inactive': 'غیر فعال'}[f]!
                            : f,
                        style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700,
                          color: _filter == f ? Colors.white : textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
            ]),
          ),

          const SizedBox(height: 10),

          // ── List ──
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: greenAccent))
                : _error != null
                    ? _buildListError()
                    : _customers.isEmpty
                        ? _buildEmpty()
                        : RefreshIndicator(
                            color: greenAccent,
                            onRefresh: _fetchCustomers,
                            child: ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                              itemCount: _customers.length,
                              itemBuilder: (ctx, i) => _CustomerCard(
                                c: _customers[i],
                                isUrdu: _isUrdu,
                                onTap: () async {
                                  await Navigator.push(ctx, MaterialPageRoute(
                                    builder: (_) => CustomerDetailScreen(
                                      customerId: _customers[i]['id'] as int,
                                      isUrdu: _isUrdu,
                                    ),
                                  ));
                                  _fetchCustomers();
                                },
                              ),
                            ),
                          ),
          ),
        ]),
      ),
    );
  }

  Widget _summaryChip({required IconData icon, required String label, required String value, required Color color}) =>
    Column(mainAxisSize: MainAxisSize.min, children: [
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: color)),
      ]),
      const SizedBox(height: 2),
      Text(label, style: const TextStyle(fontSize: 10, color: textMuted)),
    ]);

  Widget _buildListError() => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Icon(Icons.wifi_off_rounded, size: 48, color: textMuted),
    const SizedBox(height: 12),
    Text(_error!, style: const TextStyle(color: textMuted)),
    const SizedBox(height: 12),
    ElevatedButton(
      onPressed: _fetchCustomers,
      style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white),
      child: Text(_isUrdu ? 'دوبارہ کوشش' : 'Retry'),
    ),
  ]));

  Widget _buildEmpty() => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    Icon(Icons.people_outline_rounded, size: 52, color: textMuted.withOpacity(0.4)),
    const SizedBox(height: 12),
    Text(
      _isUrdu ? 'کوئی گاہک نہیں ملا' : 'No customers found',
      style: const TextStyle(color: textMuted, fontWeight: FontWeight.w600),
    ),
    if (_filter != 'All') ...[
      const SizedBox(height: 8),
      TextButton(
        onPressed: () { setState(() => _filter = 'All'); _fetchCustomers(); },
        child: Text(_isUrdu ? 'سب دیکھیں' : 'Clear filter', style: const TextStyle(color: greenAccent)),
      ),
    ],
  ]));
}

// ─────────────────────────────────────────────────────────────
// Customer Card Widget
// ─────────────────────────────────────────────────────────────
class _CustomerCard extends StatelessWidget {
  final Map<String, dynamic> c;
  final bool isUrdu;
  final VoidCallback onTap;
  const _CustomerCard({required this.c, required this.isUrdu, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isOverdue  = c['isOverdue'] == true || c['isOverdue'] == 1;
    final isInactive = c['is_active'] == 0 || c['is_active'] == false;
    final balance    = double.tryParse(c['outstandingBalance']?.toString() ?? '0') ?? 0.0;
    final totalPurchases = c['totalPurchases'] ?? c['total_purchases'] ?? 0;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isInactive ? Colors.grey.shade100 : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isOverdue
                ? const Color(0xFFEF4444).withOpacity(0.3)
                : isInactive
                    ? Colors.grey.shade300
                    : const Color(0xFFE8EFE9),
          ),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(children: [
          Row(children: [
            // Avatar
            Container(
              width: 46, height: 46,
              decoration: BoxDecoration(
                color: isOverdue
                    ? const Color(0xFFEF4444).withOpacity(0.12)
                    : isInactive
                        ? Colors.grey.withOpacity(0.12)
                        : greenAccent.withOpacity(0.14),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Center(child: Text(
                (c['full_name'] ?? '?').toString().substring(0, 1).toUpperCase(),
                style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w900,
                  color: isOverdue
                      ? const Color(0xFFEF4444)
                      : isInactive ? Colors.grey : greenAccent,
                ),
              )),
            ),
            const SizedBox(width: 12),
            // Info
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(c['full_name'] ?? '',
                    style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w800, color: textDark,
                      decoration: isInactive ? TextDecoration.lineThrough : null,
                    ))),
                if (isInactive)
                  _badge('Inactive', Colors.grey)
                else if (isOverdue)
                  _badge('OVERDUE', const Color(0xFFEF4444)),
              ]),
              const SizedBox(height: 2),
              Text(
                '${c['unique_id'] ?? ''} · ${c['phone'] ?? ''}',
                style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w500),
              ),
              if ((c['nickname'] ?? '').toString().isNotEmpty)
                Text(c['nickname'], style: const TextStyle(fontSize: 11, color: textMuted)),
            ])),
            // Balance
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(
                balance > 0 ? fmtRs(balance) : (isUrdu ? 'کلیئر' : 'Clear'),
                style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w900,
                  color: balance > 0 ? const Color(0xFFEF4444) : greenAccent,
                ),
              ),
              const SizedBox(height: 2),
              const Icon(Icons.chevron_right_rounded, color: textMuted, size: 18),
            ]),
          ]),
          // Footer: due date + total purchases
          if ((c['nearestDueDate'] ?? c['nearest_due_date']) != null || totalPurchases > 0) ...[
            const SizedBox(height: 8),
            const Divider(height: 1, color: Color(0xFFE8EFE9)),
            const SizedBox(height: 8),
            Row(children: [
              if ((c['nearestDueDate'] ?? c['nearest_due_date']) != null) ...[
                Icon(Icons.calendar_today_rounded, size: 11,
                    color: isOverdue ? const Color(0xFFEF4444) : textMuted),
                const SizedBox(width: 4),
                Text(
                  '${isUrdu ? 'میعاد:' : 'Due:'} ${_fmtDate(c['nearestDueDate'] ?? c['nearest_due_date'])}',
                  style: TextStyle(fontSize: 10, color: isOverdue ? const Color(0xFFEF4444) : textMuted),
                ),
              ],
              const Spacer(),
              if (totalPurchases > 0) Text(
                '${isUrdu ? 'خریداری:' : 'Buys:'} $totalPurchases',
                style: const TextStyle(fontSize: 10, color: textMuted),
              ),
            ]),
          ],
        ]),
      ),
    );
  }

  Widget _badge(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(6)),
    child: Text(label, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: color)),
  );
}

// ─────────────────────────────────────────────────────────────
// SCREEN 14 — Customer Detail
// ─────────────────────────────────────────────────────────────
class CustomerDetailScreen extends StatefulWidget {
  final int customerId;
  final bool isUrdu;
  const CustomerDetailScreen({super.key, required this.customerId, this.isUrdu = false});
  @override State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  late bool _isUrdu;
  String _activeTab = 'purchases';
  bool _isLoading = true;
  String? _error;

  Map<String, dynamic>? _customer;
  List<Map<String, dynamic>> _purchases = [];
  List<Map<String, dynamic>> _payments  = [];
  List<Map<String, dynamic>> _returns   = [];

  // Stats loaded from /stats endpoint
  Map<String, dynamic>? _stats;

  @override
  void initState() { super.initState(); _isUrdu = widget.isUrdu; _fetchDetail(); }

  Future<void> _fetchDetail() async {
    setState(() { _isLoading = true; _error = null; });
    // Fetch detail and stats in parallel
    final results = await Future.wait([
      ApiService.getCustomerDetail(widget.customerId),
      ApiService.getCustomerStats(widget.customerId),
    ]);
    if (!mounted) return;

    final detailRes = results[0];
    final statsRes  = results[1];

    if (detailRes['success'] == true) {
      final d = detailRes['data'];
      setState(() {
        _customer  = Map<String, dynamic>.from(d['customer']);
        _purchases = List<Map<String, dynamic>>.from(d['purchases'] ?? []);
        _payments  = List<Map<String, dynamic>>.from(d['payments']  ?? []);
        _returns   = List<Map<String, dynamic>>.from(d['returns']   ?? []);
        _stats     = statsRes['success'] == true ? Map<String, dynamic>.from(statsRes['data']) : null;
        _isLoading = false;
      });
    } else {
      setState(() { _error = detailRes['message'] ?? 'Failed to load'; _isLoading = false; });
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
            titleEn: 'Customer Detail',
            titleUr: 'گاہک کی تفصیل',
            isUrdu: _isUrdu,
            onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: greenAccent))
                : _error != null ? _buildError() : _buildContent(),
          ),
        ]),
      ),
    );
  }

  Widget _buildError() => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Icon(Icons.wifi_off_rounded, size: 48, color: textMuted),
    const SizedBox(height: 12),
    Text(_error!, style: const TextStyle(color: textMuted)),
    const SizedBox(height: 12),
    ElevatedButton(
      onPressed: _fetchDetail,
      style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white),
      child: Text(_isUrdu ? 'دوبارہ کوشش' : 'Retry'),
    ),
  ]));

  Widget _buildContent() {
    final c           = _customer!;
    final isOverdue   = c['isOverdue'] == true  || c['isOverdue'] == 1;
    final isInactive  = c['is_active'] == false || c['is_active'] == 0;
    final balance     = double.tryParse(c['outstandingBalance']?.toString() ?? '0') ?? 0.0;
    final totalBought = double.tryParse(c['totalBought']?.toString() ?? '0') ?? 0.0;
    final totalPaid   = double.tryParse(c['totalPaid']?.toString()   ?? '0') ?? 0.0;

    // Stats extras
    final cashPurchases   = double.tryParse(_stats?['cashPurchases']?.toString()   ?? '0') ?? 0.0;
    final creditPurchases = double.tryParse(_stats?['creditPurchases']?.toString() ?? '0') ?? 0.0;
    final totalReturns    = double.tryParse(_stats?['totalReturns']?.toString()    ?? '0') ?? 0.0;
    final unpaidCount     = _stats?['unpaidCount'] ?? 0;
    final paymentCount    = _stats?['paymentCount'] ?? 0;
    final lastPayDate     = _stats?['lastPaymentDate'];

    return RefreshIndicator(
      color: greenAccent,
      onRefresh: _fetchDetail,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(children: [

          // ── Profile Card ──
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12)],
            ),
            child: Column(children: [

              // Avatar + Name + Balance
              Row(children: [
                Container(
                  width: 58, height: 58,
                  decoration: BoxDecoration(
                    color: isInactive
                        ? Colors.grey.withOpacity(0.12)
                        : isOverdue
                            ? const Color(0xFFEF4444).withOpacity(0.12)
                            : greenAccent.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Center(child: Text(
                    (c['full_name'] ?? '?').toString().substring(0, 1).toUpperCase(),
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900,
                        color: isInactive ? Colors.grey : isOverdue ? const Color(0xFFEF4444) : greenAccent),
                  )),
                ),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(c['full_name'] ?? '',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: textDark)),
                  const SizedBox(height: 2),
                  Text('${c['unique_id']} · ${c['phone']}',
                      style: const TextStyle(fontSize: 12, color: textMuted)),
                  if ((c['nickname'] ?? '').toString().isNotEmpty)
                    Text(c['nickname'], style: const TextStyle(fontSize: 11, color: textMuted)),
                  const SizedBox(height: 4),
                  Row(children: [
                    _pill(isInactive ? 'Inactive' : 'Active', isInactive ? Colors.grey : greenAccent),
                    if (isOverdue) ...[const SizedBox(width: 6), _pill('OVERDUE', const Color(0xFFEF4444))],
                    if (c['role'] == 'customer_vendor') ...[const SizedBox(width: 6), _pill('Vendor', const Color(0xFF8B5CF6))],
                  ]),
                ])),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(
                    balance > 0 ? fmtRs(balance) : (_isUrdu ? 'کلیئر' : 'Clear'),
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900,
                        color: balance > 0 ? const Color(0xFFEF4444) : greenAccent),
                  ),
                  Text(_isUrdu ? 'کل بقایا' : 'Outstanding',
                      style: const TextStyle(fontSize: 10, color: textMuted)),
                  if (unpaidCount > 0)
                    Text('$unpaidCount ${_isUrdu ? 'بل' : 'bills'}',
                        style: const TextStyle(fontSize: 10, color: Color(0xFFEF4444))),
                ]),
              ]),

              const SizedBox(height: 14),

              // Dates row
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: cream, borderRadius: BorderRadius.circular(14)),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                  _mini(_isUrdu ? 'آخری خریداری' : 'Last Buy',
                      _fmtDate(c['lastTxnDate'] ?? c['last_txn_date'])),
                  _vdivider(),
                  _mini(_isUrdu ? 'ادائیگی کی تاریخ' : 'Due Date',
                      _fmtDate(c['nearestDueDate'] ?? c['nearest_due_date'])),
                  _vdivider(),
                  _mini(_isUrdu ? 'آخری ادائیگی' : 'Last Paid', _fmtDate(lastPayDate)),
                ]),
              ),

              const SizedBox(height: 10),

              // Financial summary
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: greenAccent.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: greenAccent.withOpacity(0.2)),
                ),
                child: Column(children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                    _mini(_isUrdu ? 'کل خریدا' : 'Total Bought', fmtRs(totalBought)),
                    _vdivider(),
                    _mini(_isUrdu ? 'کل ادا' : 'Total Paid', fmtRs(totalPaid)),
                    _vdivider(),
                    _mini(_isUrdu ? 'بقایا' : 'Balance', fmtRs(balance),
                        valueColor: balance > 0 ? const Color(0xFFEF4444) : greenAccent),
                  ]),
                  if (_stats != null) ...[
                    const SizedBox(height: 10),
                    const Divider(height: 1, color: Color(0xFFE8EFE9)),
                    const SizedBox(height: 10),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                      _mini(_isUrdu ? 'نقد' : 'Cash', fmtRs(cashPurchases), valueColor: greenAccent),
                      _vdivider(),
                      _mini(_isUrdu ? 'ادھار' : 'Credit', fmtRs(creditPurchases), valueColor: const Color(0xFFEF4444)),
                      _vdivider(),
                      _mini(_isUrdu ? 'واپسی' : 'Returns', fmtRs(totalReturns), valueColor: const Color(0xFFF59E0B)),
                      _vdivider(),
                      _mini(_isUrdu ? 'ادائیگیاں' : 'Payments', '$paymentCount', valueColor: const Color(0xFF3B82F6)),
                    ]),
                  ],
                ]),
              ),

              const SizedBox(height: 14),

              // Action Buttons
              Row(children: [
                Expanded(child: _actionBtn(Icons.payments_rounded,
                    _isUrdu ? 'ادائیگی' : 'Payment', greenAccent,
                    () => _showPaymentSheet(context))),
                const SizedBox(width: 8),
                Expanded(child: _actionBtn(Icons.edit_rounded,
                    _isUrdu ? 'ترمیم' : 'Edit Info', const Color(0xFF3B82F6),
                    () => _showEditSheet(context))),
                const SizedBox(width: 8),
                Expanded(child: _actionBtn(Icons.receipt_long_rounded,
                    _isUrdu ? 'رسید' : 'Receipt', const Color(0xFF8B5CF6),
                    () => _showReceiptSheet(context))),
              ]),

              const SizedBox(height: 10),

              // Toggle Active / Inactive
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _toggleActive(context, isInactive),
                  icon: Icon(
                    isInactive ? Icons.check_circle_outline_rounded : Icons.block_rounded,
                    size: 16,
                    color: isInactive ? greenAccent : const Color(0xFFEF4444),
                  ),
                  label: Text(
                    isInactive
                        ? (_isUrdu ? 'اکاؤنٹ فعال کریں' : 'Activate Account')
                        : (_isUrdu ? 'اکاؤنٹ غیر فعال کریں' : 'Deactivate Account'),
                    style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700,
                      color: isInactive ? greenAccent : const Color(0xFFEF4444),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: isInactive ? greenAccent.withOpacity(0.5) : const Color(0xFFEF4444).withOpacity(0.4),
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ]),
          ),

          const SizedBox(height: 16),

          // ── Tabs ──
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              _tab('purchases', _isUrdu ? 'خریداری (${_purchases.length})' : 'Purchases (${_purchases.length})'),
              _tab('payments',  _isUrdu ? 'ادائیگیاں (${_payments.length})' : 'Payments (${_payments.length})'),
              _tab('returns',   _isUrdu ? 'واپسی (${_returns.length})' : 'Returns (${_returns.length})'),
            ]),
          ),

          const SizedBox(height: 12),

          if (_activeTab == 'purchases') ..._buildPurchases()
          else if (_activeTab == 'payments') ..._buildPayments()
          else ..._buildReturns(),

          const SizedBox(height: 32),
        ]),
      ),
    );
  }

  // ── Toggle Active ──
  Future<void> _toggleActive(BuildContext context, bool currentlyInactive) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(currentlyInactive
            ? (_isUrdu ? 'اکاؤنٹ فعال کریں؟' : 'Activate Account?')
            : (_isUrdu ? 'اکاؤنٹ غیر فعال کریں؟' : 'Deactivate Account?')),
        content: Text(currentlyInactive
            ? (_isUrdu ? 'گاہک دوبارہ خریداری کر سکے گا' : 'Customer will be able to make purchases again.')
            : (_isUrdu ? 'ریکارڈ محفوظ رہے گا' : 'Account will be disabled. All records retained.')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(_isUrdu ? 'منسوخ' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: currentlyInactive ? greenAccent : const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            child: Text(currentlyInactive
                ? (_isUrdu ? 'فعال کریں' : 'Activate')
                : (_isUrdu ? 'غیر فعال کریں' : 'Deactivate')),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    // Use toggle-active endpoint for cleaner API call
    final res = await ApiService.toggleCustomerActive(widget.customerId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(res['success'] == true
          ? (currentlyInactive
              ? (_isUrdu ? 'اکاؤنٹ فعال' : 'Account activated')
              : (_isUrdu ? 'اکاؤنٹ غیر فعال' : 'Account deactivated'))
          : res['message'] ?? 'Error'),
      backgroundColor: res['success'] == true ? greenAccent : const Color(0xFFEF4444),
    ));
    if (res['success'] == true) _fetchDetail();
  }

  // ── Purchases Tab ──
  List<Widget> _buildPurchases() {
    if (_purchases.isEmpty) return [_emptyTab(_isUrdu ? 'کوئی خریداری نہیں' : 'No purchases yet')];
    return _purchases.map((t) {
      final amount  = double.tryParse(t['total_amount']?.toString() ?? '0') ?? 0.0;
      final balance = double.tryParse(t['balance_due']?.toString()  ?? '0') ?? 0.0;
      final status  = t['status'] ?? 'unknown';
      final isCash  = t['type'] == 'cash';
      return _txnCard(
        icon: isCash ? Icons.payments_rounded : Icons.credit_card_rounded,
        iconColor: isCash ? greenAccent : const Color(0xFFEF4444),
        title: t['txn_ref'] ?? 'TXN',
        subtitle: t['itemsSummary'] ?? '',
        date: _fmtDateTime(t['created_at']),
        trailing: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(fmtRs(amount),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark)),
          if (balance > 0)
            Text('Due: ${fmtRs(balance)}',
                style: const TextStyle(fontSize: 11, color: Color(0xFFEF4444), fontWeight: FontWeight.w600)),
          _statusBadge(status),
        ]),
      );
    }).toList();
  }

  // ── Payments Tab ──
  List<Widget> _buildPayments() {
    if (_payments.isEmpty) return [_emptyTab(_isUrdu ? 'کوئی ادائیگی نہیں' : 'No payments yet')];
    return _payments.map((p) {
      final amount = double.tryParse(p['amount']?.toString()         ?? '0') ?? 0.0;
      final before = double.tryParse(p['balance_before']?.toString() ?? '0') ?? 0.0;
      final after  = double.tryParse(p['balance_after']?.toString()  ?? '0') ?? 0.0;
      return _txnCard(
        icon: Icons.payments_rounded, iconColor: greenAccent,
        title: fmtRs(amount),
        subtitle: 'By: ${p['receivedByName'] ?? '—'}'
            '${(p['notes'] ?? '').toString().isNotEmpty ? '  ·  ${p['notes']}' : ''}',
        date: _fmtDateTime(p['paid_at']),
        trailing: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(fmtRs(before), style: const TextStyle(
              fontSize: 11, color: textMuted, decoration: TextDecoration.lineThrough)),
          Text(fmtRs(after), style: TextStyle(
              fontSize: 13, fontWeight: FontWeight.w800,
              color: after > 0 ? const Color(0xFFEF4444) : greenAccent)),
        ]),
      );
    }).toList();
  }

  // ── Returns Tab ──
  List<Widget> _buildReturns() {
    if (_returns.isEmpty) return [_emptyTab(_isUrdu ? 'کوئی واپسی نہیں' : 'No returns')];
    return _returns.map((r) {
      final amount = double.tryParse(r['total_amount']?.toString() ?? '0') ?? 0.0;
      return _txnCard(
        icon: Icons.assignment_return_rounded, iconColor: const Color(0xFFF59E0B),
        title: r['txn_ref'] ?? 'RTN',
        subtitle: r['itemsSummary'] ?? '',
        date: _fmtDateTime(r['created_at']),
        trailing: Text(fmtRs(amount),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFFF59E0B))),
      );
    }).toList();
  }

  // ═══════════════════════════════════════════════════════
  // BOTTOM SHEETS
  // ═══════════════════════════════════════════════════════

  void _showPaymentSheet(BuildContext context) {
    final amtCtrl   = TextEditingController();
    final notesCtrl = TextEditingController();
    bool isSaving = false;
    final balance = double.tryParse(_customer!['outstandingBalance']?.toString() ?? '0') ?? 0.0;

    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: _sheet(children: [
            _sheetTitle(ctx, _isUrdu ? 'ادائیگی درج کریں' : 'Record Payment'),
            const SizedBox(height: 8),
            if (balance > 0)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(10)),
                child: Row(children: [
                  const Icon(Icons.info_outline_rounded, color: Color(0xFFEF4444), size: 16),
                  const SizedBox(width: 8),
                  Text('${_isUrdu ? 'بقایا:' : 'Outstanding:'} ${fmtRs(balance)}',
                      style: const TextStyle(
                          fontSize: 13, color: Color(0xFFEF4444), fontWeight: FontWeight.w700)),
                ]),
              ),
            const SizedBox(height: 12),
            _sheetField(amtCtrl, _isUrdu ? 'رقم (روپے)' : 'Amount (Rs)',
                Icons.currency_rupee_rounded, keyboard: TextInputType.number),
            const SizedBox(height: 10),
            // Quick amount chips
            Row(children: [
              for (final amt in [500, 1000, 2000, 5000])
                Expanded(child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GestureDetector(
                    onTap: () => amtCtrl.text = amt.toString(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: greenAccent.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: greenAccent.withOpacity(0.2)),
                      ),
                      child: Center(child: Text('$amt',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700, color: greenAccent))),
                    ),
                  ),
                )),
              if (balance > 0)
                Expanded(child: GestureDetector(
                  onTap: () => amtCtrl.text = balance.toInt().toString(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.2)),
                    ),
                    child: Center(child: Text(_isUrdu ? 'پوری' : 'Full',
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFFEF4444)))),
                  ),
                )),
            ]),
            const SizedBox(height: 10),
            _sheetField(notesCtrl, _isUrdu ? 'نوٹ (اختیاری)' : 'Notes (optional)', Icons.notes_rounded),
            const SizedBox(height: 16),
            _sheetBtn(
              label: _isUrdu ? 'ادائیگی محفوظ کریں' : 'Save Payment',
              color: greenAccent, isSaving: isSaving,
              onTap: () async {
                final amt = double.tryParse(amtCtrl.text.trim());
                if (amt == null || amt <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(_isUrdu ? 'رقم درج کریں' : 'Enter a valid amount'),
                    backgroundColor: const Color(0xFFEF4444)));
                  return;
                }
                set(() => isSaving = true);
                final res = await ApiService.recordCustomerPayment(
                  customerId: widget.customerId,
                  amount: amt,
                  notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
                );
                set(() => isSaving = false);
                if (!mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(res['success'] == true
                      ? (_isUrdu ? 'ادائیگی محفوظ!' : 'Payment recorded!')
                      : res['message'] ?? 'Error'),
                  backgroundColor: res['success'] == true ? greenAccent : const Color(0xFFEF4444),
                ));
                if (res['success'] == true) _fetchDetail();
              },
            ),
          ]),
        ),
      ),
    );
  }

  void _showEditSheet(BuildContext context) {
    final c        = _customer!;
    final nameCtrl  = TextEditingController(text: c['full_name'] ?? '');
    final phoneCtrl = TextEditingController(text: c['phone']     ?? '');
    final nickCtrl  = TextEditingController(text: c['nickname']  ?? '');
    bool isSaving = false;

    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: _sheet(children: [
            _sheetTitle(ctx, _isUrdu ? 'معلومات تبدیل کریں' : 'Edit Customer Info'),
            const SizedBox(height: 16),
            _sheetField(nameCtrl,  _isUrdu ? 'پورا نام'  : 'Full Name', Icons.person_rounded),
            const SizedBox(height: 10),
            _sheetField(phoneCtrl, _isUrdu ? 'فون نمبر'  : 'Phone',
                Icons.phone_android_rounded, keyboard: TextInputType.phone),
            const SizedBox(height: 10),
            _sheetField(nickCtrl,  _isUrdu ? 'عرفی نام'  : 'Nickname', Icons.badge_rounded),
            const SizedBox(height: 16),
            _sheetBtn(
              label: _isUrdu ? 'محفوظ کریں' : 'Save Changes',
              color: const Color(0xFF3B82F6), isSaving: isSaving,
              onTap: () async {
                if (nameCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(_isUrdu ? 'نام درج کریں' : 'Name is required'),
                    backgroundColor: const Color(0xFFEF4444)));
                  return;
                }
                set(() => isSaving = true);
                final res = await ApiService.updateCustomer(
                  id: widget.customerId,
                  data: {
                    'full_name': nameCtrl.text.trim(),
                    'phone':     phoneCtrl.text.trim(),
                    'nickname':  nickCtrl.text.trim(),
                  },
                );
                set(() => isSaving = false);
                if (!mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(res['success'] == true
                      ? (_isUrdu ? 'محفوظ ہو گیا!' : 'Info updated!')
                      : res['message'] ?? 'Error'),
                  backgroundColor: res['success'] == true
                      ? const Color(0xFF3B82F6) : const Color(0xFFEF4444),
                ));
                if (res['success'] == true) _fetchDetail();
              },
            ),
          ]),
        ),
      ),
    );
  }

  void _showReceiptSheet(BuildContext context) {
    bool loadingReceipt = true;
    Map<String, dynamic>? receiptData;

    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          if (loadingReceipt) {
            ApiService.getCustomerReceipt(widget.customerId).then((res) {
              if (mounted && res['success'] == true) {
                set(() { receiptData = res['data']; loadingReceipt = false; });
              } else if (mounted) {
                set(() => loadingReceipt = false);
              }
            });
          }
          final c       = receiptData?['customer'] ?? _customer!;
          final balance = double.tryParse(c['outstandingBalance']?.toString() ?? '0') ?? 0.0;
          final unpaid  = List<Map<String, dynamic>>.from(receiptData?['unpaid_transactions'] ?? []);
          final shop    = receiptData?['shop'] ?? <String, dynamic>{};
          final lastPay = receiptData?['last_payment'];
          final genAt   = receiptData?['generated_at'];

          return DraggableScrollableSheet(
            initialChildSize: 0.75, minChildSize: 0.5, maxChildSize: 0.95,
            builder: (_, sc) => Container(
              decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
              child: Column(children: [
                Container(
                  margin: const EdgeInsets.only(top: 10),
                  width: 40, height: 4,
                  decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(4)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
                  child: Row(children: [
                    Expanded(child: Text(_isUrdu ? 'رسید' : 'Receipt',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: textDark))),
                    IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(ctx)),
                  ]),
                ),
                Expanded(
                  child: loadingReceipt
                      ? const Center(child: CircularProgressIndicator(color: greenAccent))
                      : SingleChildScrollView(
                          controller: sc,
                          padding: const EdgeInsets.all(24),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            // Shop header
                            if ((shop['shop_name'] ?? '').toString().isNotEmpty) ...[
                              Text(shop['shop_name'],
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: greenAccent)),
                              if ((shop['phone'] ?? '').toString().isNotEmpty)
                                Text(shop['phone'],
                                    style: const TextStyle(fontSize: 11, color: textMuted)),
                              if ((shop['address'] ?? '').toString().isNotEmpty)
                                Text(shop['address'],
                                    style: const TextStyle(fontSize: 11, color: textMuted)),
                            ],
                            const Divider(height: 24),
                            // Customer info
                            _receiptRow(_isUrdu ? 'گاہک' : 'Customer', c['full_name'] ?? ''),
                            _receiptRow('ID', c['unique_id'] ?? ''),
                            _receiptRow(_isUrdu ? 'فون' : 'Phone', c['phone'] ?? ''),
                            _receiptRow(
                              _isUrdu ? 'بقایا' : 'Balance Due',
                              fmtRs(balance),
                              valueColor: balance > 0 ? const Color(0xFFEF4444) : greenAccent,
                            ),
                            if (lastPay != null)
                              _receiptRow(
                                _isUrdu ? 'آخری ادائیگی' : 'Last Payment',
                                '${fmtRs(double.tryParse(lastPay['amount']?.toString() ?? '0') ?? 0)} · ${_fmtDate(lastPay['paid_at'])}',
                              ),
                            // Outstanding transactions
                            if (unpaid.isNotEmpty) ...[
                              const Divider(height: 24),
                              Text(
                                _isUrdu ? 'بقایا ٹرانزیکشن' : 'Outstanding Transactions',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textDark),
                              ),
                              const SizedBox(height: 8),
                              ...unpaid.map((t) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF2F2),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.15)),
                                  ),
                                  child: Row(children: [
                                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      Text(t['txn_ref'] ?? '',
                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                                      if ((t['items'] ?? '').toString().isNotEmpty)
                                        Text(t['items'],
                                            style: const TextStyle(fontSize: 11, color: textMuted)),
                                      Row(children: [
                                        const Icon(Icons.calendar_today_rounded,
                                            size: 10, color: Color(0xFFEF4444)),
                                        const SizedBox(width: 3),
                                        Text(_fmtDate(t['due_date']),
                                            style: const TextStyle(fontSize: 10, color: Color(0xFFEF4444))),
                                      ]),
                                    ])),
                                    Text(
                                      fmtRs(double.tryParse(t['balance_due']?.toString() ?? '0') ?? 0),
                                      style: const TextStyle(
                                          fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFFEF4444)),
                                    ),
                                  ]),
                                ),
                              )),
                            ] else
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: greenAccent.withOpacity(0.07),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(children: [
                                  const Icon(Icons.check_circle_rounded, color: greenAccent, size: 16),
                                  const SizedBox(width: 8),
                                  Text(_isUrdu ? 'کوئی بقایا نہیں' : 'No outstanding dues',
                                      style: const TextStyle(fontSize: 13, color: greenAccent, fontWeight: FontWeight.w700)),
                                ]),
                              ),
                            if (genAt != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                '${_isUrdu ? 'تاریخ:' : 'Generated:'} ${_fmtDateTime(genAt)}',
                                style: const TextStyle(fontSize: 10, color: textMuted),
                              ),
                            ],
                            const Divider(height: 24),
                            Row(children: [
                              Expanded(child: _shareBtn(Icons.chat_rounded, 'WhatsApp',
                                  const Color(0xFF25D366), () {})),
                              const SizedBox(width: 10),
                              Expanded(child: _shareBtn(Icons.print_rounded,
                                  _isUrdu ? 'پرنٹ' : 'Print', const Color(0xFF3B82F6), () {})),
                            ]),
                          ]),
                        ),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════════
  // UI HELPERS
  // ═══════════════════════════════════════════════════════

  Widget _tab(String key, String label) => Expanded(
    child: GestureDetector(
      onTap: () => setState(() => _activeTab = key),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: _activeTab == key ? greenAccent : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(child: Text(label, style: TextStyle(
          fontSize: 11, fontWeight: FontWeight.w700,
          color: _activeTab == key ? Colors.white : textMuted,
        ))),
      ),
    ),
  );

  Widget _txnCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String date,
    required Widget trailing,
  }) => Container(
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
        decoration: BoxDecoration(color: iconColor.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: iconColor, size: 18),
      ),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textDark)),
        if (subtitle.isNotEmpty)
          Text(subtitle,
              style: const TextStyle(fontSize: 10, color: textMuted),
              maxLines: 1, overflow: TextOverflow.ellipsis),
        Text(date, style: const TextStyle(fontSize: 10, color: textMuted)),
      ])),
      const SizedBox(width: 8),
      trailing,
    ]),
  );

  Widget _statusBadge(String status) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
      color: status == 'paid'
          ? greenAccent.withOpacity(0.12)
          : status == 'partial'
              ? const Color(0xFFF59E0B).withOpacity(0.12)
              : const Color(0xFFEF4444).withOpacity(0.12),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(status.toUpperCase(), style: TextStyle(
      fontSize: 9, fontWeight: FontWeight.w800,
      color: status == 'paid'
          ? greenAccent
          : status == 'partial' ? const Color(0xFFF59E0B) : const Color(0xFFEF4444),
    )),
  );

  Widget _emptyTab(String msg) => Container(
    padding: const EdgeInsets.all(32),
    child: Center(child: Text(msg, style: const TextStyle(color: textMuted, fontSize: 13))),
  );

  Widget _mini(String label, String value, {Color? valueColor}) => Column(children: [
    Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: valueColor ?? textDark)),
    const SizedBox(height: 2),
    Text(label, style: const TextStyle(fontSize: 10, color: textMuted)),
  ]);

  Widget _vdivider() => Container(width: 1, height: 32, color: const Color(0xFFE8EFE9));

  Widget _pill(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
    child: Text(label, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: color)),
  );

  Widget _actionBtn(IconData icon, String label, Color color, VoidCallback onTap) =>
    GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Column(children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 3),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
        ]),
      ),
    );

  Widget _receiptRow(String label, String value, {Color? valueColor}) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: const TextStyle(fontSize: 12, color: textMuted)),
      Text(value, style: TextStyle(
          fontSize: 13, fontWeight: FontWeight.w700, color: valueColor ?? textDark)),
    ]),
  );

  Widget _shareBtn(IconData icon, String label, Color color, VoidCallback onTap) =>
    GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color)),
        ]),
      ),
    );

  Widget _sheet({required List<Widget> children}) => Container(
    padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );

  Widget _sheetTitle(BuildContext ctx, String title) => Row(children: [
    Expanded(child: Text(title,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: textDark))),
    GestureDetector(
      onTap: () => Navigator.pop(ctx),
      child: const Icon(Icons.close_rounded, color: textMuted),
    ),
  ]);

  Widget _sheetField(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    TextInputType keyboard = TextInputType.text,
  }) => TextField(
    controller: ctrl,
    keyboardType: keyboard,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 18, color: textMuted),
      filled: true, fillColor: cream,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: greenAccent, width: 2)),
    ),
  );

  Widget _sheetBtn({
    required String label,
    required Color color,
    required bool isSaving,
    required VoidCallback onTap,
  }) => SizedBox(
    width: double.infinity, height: 52,
    child: ElevatedButton(
      onPressed: isSaving ? null : onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: color, foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: isSaving
          ? const SizedBox(width: 22, height: 22,
              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
          : Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
    ),
  );
}