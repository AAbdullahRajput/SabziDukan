import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// ─────────────────────────────────────────────────────────────
// CONSTANTS  (same palette as rest of app)
// ─────────────────────────────────────────────────────────────
const Color greenDark   = Color(0xFF1A5C38);
const Color greenMid    = Color(0xFF2E7D52);
const Color greenAccent = Color(0xFF40C074);
const Color cream       = Color(0xFFF5F7F5);
const Color textDark    = Color(0xFF1A2E22);
const Color textMuted   = Color(0xFF7A9080);

// ─────────────────────────────────────────────────────────────
// API HELPER  (all report calls)
// ─────────────────────────────────────────────────────────────
class _Api {
  static const String _base = 'https://sabzidukan-production.up.railway.app/api'; // ← change IP

  static Future<String?> _token() async {
    final p = await SharedPreferences.getInstance();
    return p.getString('token');
  }

  static Map<String, String> _headers(String token) => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
  };

  static Future<Map<String, dynamic>> get(String path) async {
    try {
      final tok = await _token();
      if (tok == null) return {'success': false, 'message': 'Not logged in'};
      final res = await http
          .get(Uri.parse('$_base$path'), headers: _headers(tok))
          .timeout(const Duration(seconds: 15));
      return jsonDecode(res.body) as Map<String, dynamic>;
    } catch (e) {
      return {'success': false, 'message': 'Connection failed'};
    }
  }

  static Future<Map<String, dynamic>> put(
      String path, Map<String, dynamic> body) async {
    try {
      final tok = await _token();
      if (tok == null) return {'success': false, 'message': 'Not logged in'};
      final res = await http
          .put(Uri.parse('$_base$path'),
              headers: _headers(tok), body: jsonEncode(body))
          .timeout(const Duration(seconds: 15));
      return jsonDecode(res.body) as Map<String, dynamic>;
    } catch (e) {
      return {'success': false, 'message': 'Connection failed'};
    }
  }
}

// ─────────────────────────────────────────────────────────────
// SHARED WIDGETS
// ─────────────────────────────────────────────────────────────
Widget _errorWidget(String msg, VoidCallback retry) => Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.wifi_off_rounded, size: 52, color: textMuted),
          const SizedBox(height: 12),
          Text(msg,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: textMuted, fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: retry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Retry'),
            style: ElevatedButton.styleFrom(
                backgroundColor: greenAccent, foregroundColor: Colors.white),
          ),
        ]),
      ),
    );

Widget _emptyWidget(IconData icon, String msg) => Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 56, color: textMuted),
        const SizedBox(height: 12),
        Text(msg,
            style: const TextStyle(
                color: textMuted, fontSize: 15, fontWeight: FontWeight.w700)),
      ]),
    );

// ─────────────────────────────────────────────────────────────
// SHARED HEADER BUILDER
// ─────────────────────────────────────────────────────────────
Widget _buildAppHeader({
  required BuildContext context,
  required String titleEn,
  required String titleUr,
  required bool isUrdu,
  required VoidCallback onLangToggle,
  String? subtitle,
  List<Widget>? actions,
}) =>
    Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [greenDark, greenMid]),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
          child: Row(children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: Colors.white.withOpacity(0.25), width: 1.5)),
                child: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white, size: 16),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(isUrdu ? titleUr : titleEn,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800)),
                    if (subtitle != null)
                      Text(subtitle,
                          style: TextStyle(
                              color: Colors.white.withOpacity(0.6),
                              fontSize: 11,
                              fontWeight: FontWeight.w600)),
                  ]),
            ),
            ...?actions,
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onLangToggle,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: Colors.white.withOpacity(0.25), width: 1.5)),
                child: Text(isUrdu ? 'EN' : 'اردو',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
        ),
      ),
    );

// ─────────────────────────────────────────────────────────────
// FORMAT HELPERS
// ─────────────────────────────────────────────────────────────
String fmtRs(dynamic v) {
  final d = double.tryParse(v?.toString() ?? '0') ?? 0;
  if (d == 0) return 'Rs 0';
  final s = d.toStringAsFixed(0);
  final buf = StringBuffer();
  final start = s.length % 3;
  if (start > 0) buf.write(s.substring(0, start));
  for (int i = start; i < s.length; i += 3) {
    if (buf.isNotEmpty) buf.write(',');
    buf.write(s.substring(i, i + 3));
  }
  return 'Rs $buf';
}

String fmtDate(String? d) {
  if (d == null || d.isEmpty) return '';
  try {
    final dt = DateTime.parse(d).toLocal();
    const mo = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${dt.day} ${mo[dt.month - 1]} ${dt.year}';
  } catch (_) {
    return d;
  }
}

String fmtDateTime(String? d) {
  if (d == null || d.isEmpty) return '';
  try {
    final dt = DateTime.parse(d).toLocal();
    const mo = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '${dt.day} ${mo[dt.month - 1]}  $h:$m $ampm';
  } catch (_) {
    return d;
  }
}

String relTime(String? d) {
  if (d == null) return '';
  try {
    final dt = DateTime.parse(d).toLocal();
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  } catch (_) {
    return '';
  }
}

// ══════════════════════════════════════════════════════════════
//  SCREEN 17 — ALL SALES RECORDS
// ══════════════════════════════════════════════════════════════
class AllSalesScreen extends StatefulWidget {
  const AllSalesScreen({super.key});
  @override
  State<AllSalesScreen> createState() => _AllSalesScreenState();
}

class _AllSalesScreenState extends State<AllSalesScreen> {
  bool _isUrdu = false;
  bool _isLoading = true;
  String? _error;

  // Data
  List<Map<String, dynamic>> _all = [];
  List<Map<String, dynamic>> _shown = [];
  List<Map<String, dynamic>> _managers = [];

  // Filters
  String _filterType = 'All'; // All / Cash / Credit
  bool _showReturns = false;
  String? _managerId;
  String? _fromDate;
  String? _toDate;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    _searchCtrl.addListener(_filter);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    // Build query string
    final params = <String, String>{};
    if (_filterType != 'All') params['type'] = _filterType.toLowerCase();
    if (_showReturns) params['isReturn'] = '1';
    if (_managerId != null) params['managerId'] = _managerId!;
    if (_fromDate != null) params['from'] = _fromDate!;
    if (_toDate != null) params['to'] = _toDate!;
    final qs =
        params.isNotEmpty ? '?${params.entries.map((e) => '${e.key}=${e.value}').join('&')}' : '';

    final r1 = await _Api.get('/api/owner/reports/sales$qs');
    final r2 = await _Api.get('/api/owner/managers');

    if (!mounted) return;
    if (r1['success'] == true) {
      _all = List<Map<String, dynamic>>.from(r1['data'] ?? []);
    } else {
      _error = r1['message'];
    }
    if (r2['success'] == true) {
      _managers = List<Map<String, dynamic>>.from(r2['data'] ?? []);
    }
    setState(() {
      _isLoading = false;
    });
    _filter();
  }

  void _filter() {
    final q = _searchCtrl.text.toLowerCase();
    setState(() {
      _shown = q.isEmpty
          ? List.from(_all)
          : _all
              .where((s) =>
                  (s['customerName'] ?? '').toString().toLowerCase().contains(q) ||
                  (s['txn_ref'] ?? '').toString().toLowerCase().contains(q) ||
                  (s['recordedByName'] ?? '').toString().toLowerCase().contains(q) ||
                  (s['itemsSummary'] ?? '').toString().toLowerCase().contains(q))
              .toList();
    });
  }

  // totals
  double get _totalAmt =>
      _shown.fold(0, (s, e) => s + (double.tryParse(e['total_amount']?.toString() ?? '0') ?? 0));
  int get _cashCount => _shown.where((e) => e['type'] == 'cash').length;
  int get _creditCount => _shown.where((e) => e['type'] == 'credit').length;

  Future<void> _pickRange() async {
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2025),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
          data: ThemeData.light().copyWith(
              colorScheme: const ColorScheme.light(primary: greenAccent)),
          child: child!),
    );
    if (r != null) {
      setState(() {
        _fromDate = r.start.toIso8601String().split('T')[0];
        _toDate = r.end.toIso8601String().split('T')[0];
      });
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          _buildAppHeader(
            context: context,
            titleEn: 'All Sales Records',
            titleUr: 'تمام فروخت ریکارڈ',
            isUrdu: _isUrdu,
            onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
            subtitle: '${_shown.length} ${_isUrdu ? "ریکارڈ" : "records"}',
          ),
          _buildFilterChips(),
          _buildSearchBar(),
          if (!_isLoading && _error == null) _buildSummaryBar(),
          Expanded(child: _buildBody()),
        ]),
      ),
    );
  }

  Widget _buildFilterChips() => Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            // type chips
            ...['All', 'Cash', 'Credit'].map((f) {
              final sel = _filterType == f;
              final color = f == 'Credit'
                  ? const Color(0xFFF59E0B)
                  : f == 'Cash'
                      ? greenAccent
                      : textMuted;
              return GestureDetector(
                onTap: () {
                  setState(() => _filterType = f);
                  _load();
                },
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                      color: sel ? color : color.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: sel ? Colors.transparent : color.withOpacity(0.3),
                          width: 1.5)),
                  child: Text(
                    _isUrdu
                        ? (f == 'All' ? 'سب' : f == 'Cash' ? 'نقد' : 'ادھار')
                        : f,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: sel ? Colors.white : color),
                  ),
                ),
              );
            }),
            // returns toggle
            GestureDetector(
              onTap: () {
                setState(() => _showReturns = !_showReturns);
                _load();
              },
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                    color: _showReturns
                        ? const Color(0xFFEF4444)
                        : const Color(0xFFEF4444).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: _showReturns
                            ? Colors.transparent
                            : const Color(0xFFEF4444).withOpacity(0.3),
                        width: 1.5)),
                child: Text(
                  _isUrdu ? 'واپسی' : 'Returns',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _showReturns
                          ? Colors.white
                          : const Color(0xFFEF4444)),
                ),
              ),
            ),
            // manager filter
            if (_managers.isNotEmpty)
              GestureDetector(
                onTap: _showManagerSheet,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                      color: _managerId != null
                          ? const Color(0xFF8B5CF6)
                          : const Color(0xFF8B5CF6).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: _managerId != null
                              ? Colors.transparent
                              : const Color(0xFF8B5CF6).withOpacity(0.3),
                          width: 1.5)),
                  child: Row(children: [
                    Icon(Icons.manage_accounts_rounded,
                        size: 13,
                        color: _managerId != null
                            ? Colors.white
                            : const Color(0xFF8B5CF6)),
                    const SizedBox(width: 4),
                    Text(
                      _managerId != null
                          ? (_managers.firstWhere(
                                  (m) => m['id'].toString() == _managerId,
                                  orElse: () => {
                                        'full_name':
                                            _isUrdu ? 'مینیجر' : 'Manager'
                                      })['full_name'] ??
                              '')
                          : (_isUrdu ? 'مینیجر' : 'Manager'),
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _managerId != null
                              ? Colors.white
                              : const Color(0xFF8B5CF6)),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
      );

  void _showManagerSheet() => showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (_) => Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 12),
          Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2))),
          ListTile(
            leading: const Icon(Icons.people_rounded, color: greenAccent),
            title: Text(_isUrdu ? 'تمام مینیجر' : 'All Managers',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            onTap: () {
              setState(() => _managerId = null);
              Navigator.pop(context);
              _load();
            },
          ),
          ..._managers.map((m) => ListTile(
                leading: CircleAvatar(
                    backgroundColor: greenAccent.withOpacity(0.1),
                    child: Text(
                        (m['full_name'] ?? '?')[0].toString().toUpperCase(),
                        style: const TextStyle(
                            color: greenAccent, fontWeight: FontWeight.w800))),
                title: Text(m['full_name'] ?? '',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(m['unique_id'] ?? ''),
                onTap: () {
                  setState(() => _managerId = m['id'].toString());
                  Navigator.pop(context);
                  _load();
                },
              )),
          const SizedBox(height: 20),
        ]),
      );

  Widget _buildSearchBar() => Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600, color: textDark),
              decoration: InputDecoration(
                hintText: _isUrdu
                    ? 'گاہک، ریف یا آئٹم سے تلاش...'
                    : 'Search customer, ref or item...',
                hintStyle: const TextStyle(color: textMuted, fontSize: 12),
                prefixIcon:
                    const Icon(Icons.search_rounded, color: textMuted, size: 18),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? GestureDetector(
                        onTap: () {
                          _searchCtrl.clear();
                          _filter();
                        },
                        child: const Icon(Icons.close_rounded,
                            color: textMuted, size: 16))
                    : null,
                filled: true,
                fillColor: cream,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: Color(0xFFE8EFE9), width: 1.5)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: Color(0xFFE8EFE9), width: 1.5)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        const BorderSide(color: greenAccent, width: 2)),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _pickRange,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                  color: _fromDate != null ? greenAccent : cream,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: _fromDate != null
                          ? Colors.transparent
                          : const Color(0xFFE8EFE9),
                      width: 1.5)),
              child: Row(children: [
                Icon(Icons.date_range_rounded,
                    size: 16,
                    color: _fromDate != null ? Colors.white : textMuted),
                if (_fromDate != null) ...[
                  const SizedBox(width: 4),
                  Text('${fmtDate(_fromDate)}-${fmtDate(_toDate)}',
                      style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _fromDate = null;
                        _toDate = null;
                      });
                      _load();
                    },
                    child: const Icon(Icons.close_rounded,
                        size: 14, color: Colors.white),
                  ),
                ],
              ]),
            ),
          ),
        ]),
      );

  Widget _buildSummaryBar() => Container(
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
            gradient:
                const LinearGradient(colors: [greenDark, greenMid]),
            borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          _sumItem(fmtRs(_totalAmt), _isUrdu ? 'کل' : 'Total', Colors.white),
          _vDiv(),
          _sumItem('$_cashCount', _isUrdu ? 'نقد' : 'Cash',
              const Color(0xFF86EFAC)),
          _vDiv(),
          _sumItem('$_creditCount', _isUrdu ? 'ادھار' : 'Credit',
              const Color(0xFFFCD34D)),
        ]),
      );

  Widget _sumItem(String v, String l, Color c) => Expanded(
      child: Column(children: [
        Text(v,
            style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.w900, color: c)),
        Text(l,
            style: TextStyle(
                fontSize: 10,
                color: c.withOpacity(0.8),
                fontWeight: FontWeight.w600)),
      ]));

  Widget _vDiv() => Container(
      width: 1,
      height: 28,
      color: Colors.white.withOpacity(0.2),
      margin: const EdgeInsets.symmetric(horizontal: 8));

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
          child: CircularProgressIndicator(color: greenAccent));
    }
    if (_error != null) return _errorWidget(_error!, _load);
    if (_shown.isEmpty) {
      return _emptyWidget(
          Icons.receipt_long_rounded,
          _isUrdu ? 'کوئی ریکارڈ نہیں' : 'No records found');
    }
    return RefreshIndicator(
      color: greenAccent,
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        itemCount: _shown.length,
        itemBuilder: (_, i) => _saleCard(_shown[i]),
      ),
    );
  }

  Widget _saleCard(Map<String, dynamic> s) {
    final isReturn = s['is_return'] == 1 || s['is_return'] == true;
    final isCash = s['type'] == 'cash';
    final color = isReturn
        ? const Color(0xFFEF4444)
        : isCash
            ? greenAccent
            : const Color(0xFFF59E0B);
    final status = s['status']?.toString() ?? '';
    final statusColor = status == 'paid'
        ? greenAccent
        : status == 'partial'
            ? const Color(0xFFF59E0B)
            : const Color(0xFFEF4444);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.12), width: 1.5),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.03), blurRadius: 8)
          ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(13)),
            child: Center(
                child: Icon(
                    isReturn
                        ? Icons.undo_rounded
                        : isCash
                            ? Icons.payments_rounded
                            : Icons.credit_card_rounded,
                    color: color,
                    size: 20)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s['txn_ref']?.toString() ?? '',
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: textDark)),
              Text(
                  s['customerName']?.toString() ??
                      (_isUrdu ? 'واک اِن' : 'Walk-in'),
                  style: const TextStyle(
                      fontSize: 11,
                      color: textMuted,
                      fontWeight: FontWeight.w600)),
              if ((s['recordedByName']?.toString() ?? '').isNotEmpty)
                Row(children: [
                  const Icon(Icons.manage_accounts_rounded,
                      size: 11, color: textMuted),
                  const SizedBox(width: 3),
                  Text(s['recordedByName'].toString(),
                      style: const TextStyle(
                          fontSize: 11,
                          color: textMuted,
                          fontWeight: FontWeight.w600)),
                ]),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(fmtRs(s['total_amount']),
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: textDark)),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10)),
              child: Text(
                  isReturn
                      ? (_isUrdu ? 'واپسی' : 'Return')
                      : isCash
                          ? (_isUrdu ? 'نقد' : 'Cash')
                          : (_isUrdu ? 'ادھار' : 'Credit'),
                  style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: color)),
            ),
            if (!isReturn && !isCash)
              Container(
                margin: const EdgeInsets.only(top: 2),
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10)),
                child: Text(status.toUpperCase(),
                    style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: statusColor)),
              ),
          ]),
        ]),
        if ((s['itemsSummary']?.toString() ?? '').isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: cream, borderRadius: BorderRadius.circular(10)),
            child: Text(s['itemsSummary'].toString(),
                style: const TextStyle(
                    fontSize: 10,
                    color: textMuted,
                    fontWeight: FontWeight.w600),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
          ),
        ],
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(fmtDate(s['created_at']?.toString()),
              style: const TextStyle(
                  fontSize: 10,
                  color: textMuted,
                  fontWeight: FontWeight.w600)),
          Text(
              (() {
                try {
                  final dt =
                      DateTime.parse(s['created_at'].toString()).toLocal();
                  final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
                  final mn = dt.minute.toString().padLeft(2, '0');
                  return '$h:$mn ${dt.hour >= 12 ? 'PM' : 'AM'}';
                } catch (_) {
                  return '';
                }
              })(),
              style: const TextStyle(
                  fontSize: 10,
                  color: textMuted,
                  fontWeight: FontWeight.w600)),
        ]),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════
//  SCREEN 20 — DAILY REPORT
// ══════════════════════════════════════════════════════════════
class DailyReportScreen extends StatefulWidget {
  const DailyReportScreen({super.key});
  @override
  State<DailyReportScreen> createState() => _DailyReportScreenState();
}

class _DailyReportScreenState extends State<DailyReportScreen> {
  bool _isUrdu = false;
  bool _isLoading = true;
  String? _error;
  DateTime _date = DateTime.now();
  Map<String, dynamic> _data = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  String get _dateStr => _date.toIso8601String().split('T')[0];

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    final res = await _Api.get('/api/owner/reports/daily?date=$_dateStr');
    if (!mounted) return;
    if (res['success'] == true) {
      setState(() {
        _data = Map<String, dynamic>.from(res['data'] ?? {});
        _isLoading = false;
      });
    } else {
      setState(() {
        _error = res['message'];
        _isLoading = false;
      });
    }
  }

  String _dispDate(DateTime d) {
    const mo = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${d.day} ${mo[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          _buildAppHeader(
            context: context,
            titleEn: 'Daily Report',
            titleUr: 'روزانہ رپورٹ',
            isUrdu: _isUrdu,
            onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: greenAccent))
                : _error != null
                    ? _errorWidget(_error!, _load)
                    : RefreshIndicator(
                        color: greenAccent,
                        onRefresh: _load,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          child: Column(children: [
                            _buildDatePicker(),
                            const SizedBox(height: 14),
                            _buildSalesSummary(),
                            const SizedBox(height: 12),
                            _buildVegBreakdown(),
                            const SizedBox(height: 12),
                            _buildVendorSummary(),
                            const SizedBox(height: 12),
                            _buildCreditSummary(),
                            const SizedBox(height: 12),
                            _buildManagerActivity(),
                            const SizedBox(height: 12),
                            _buildOffAppSummary(),
                            const SizedBox(height: 20),
                            _buildActions(),
                            const SizedBox(height: 30),
                          ]),
                        ),
                      ),
          ),
        ]),
      ),
    );
  }

  Widget _buildDatePicker() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.04), blurRadius: 8)
            ]),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
                color: greenAccent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12)),
            child: const Center(
                child: Icon(Icons.calendar_today_rounded,
                    color: greenAccent, size: 20)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_isUrdu ? 'رپورٹ کی تاریخ' : 'Report Date',
                      style: const TextStyle(
                          fontSize: 11,
                          color: textMuted,
                          fontWeight: FontWeight.w600)),
                  Text(_dispDate(_date),
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: textDark)),
                ]),
          ),
          Row(children: [
            // prev day
            GestureDetector(
              onTap: () {
                setState(
                    () => _date = _date.subtract(const Duration(days: 1)));
                _load();
              },
              child: _navBtn(Icons.chevron_left_rounded),
            ),
            const SizedBox(width: 6),
            // pick date
            GestureDetector(
              onTap: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2025),
                  lastDate: DateTime.now(),
                  builder: (ctx, child) => Theme(
                      data: ThemeData.light().copyWith(
                          colorScheme: const ColorScheme.light(
                              primary: greenAccent)),
                      child: child!),
                );
                if (d != null) {
                  setState(() => _date = d);
                  _load();
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                    color: greenAccent,
                    borderRadius: BorderRadius.circular(10)),
                child: Text(_isUrdu ? 'بدلیں' : 'Change',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(width: 6),
            // next day
            GestureDetector(
              onTap: () {
                if (_date
                    .isBefore(DateTime.now().subtract(const Duration(days: 1)))) {
                  setState(() => _date = _date.add(const Duration(days: 1)));
                  _load();
                }
              },
              child: _navBtn(Icons.chevron_right_rounded),
            ),
          ]),
        ]),
      );

  Widget _navBtn(IconData icon) => Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
            color: cream,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: const Color(0xFFE8EFE9), width: 1.5)),
        child: Icon(icon, color: textMuted, size: 20),
      );

  Widget _buildSalesSummary() {
    final s = _data['sales'] as Map<String, dynamic>? ?? {};
    return _section(
      Icons.bar_chart_rounded,
      greenAccent,
      _isUrdu ? 'فروخت کا خلاصہ' : 'Sales Summary',
      [
        _row(_isUrdu ? 'کل فروخت' : 'Total Sales',
            fmtRs(s['totalRevenue']), greenAccent),
        _row(_isUrdu ? 'نقد وصولی' : 'Cash Collected',
            fmtRs(s['cashSales']), const Color(0xFF3B82F6)),
        _row(_isUrdu ? 'ادھار دیا' : 'Credit Given',
            fmtRs(s['creditSales']), const Color(0xFFF59E0B)),
        _row(_isUrdu ? 'ادائیگیاں' : 'Payments Received',
            fmtRs(_data['paymentsReceived']), const Color(0xFF8B5CF6)),
        _row(_isUrdu ? 'کل آرڈر' : 'Total Orders',
            '${s['totalTxns'] ?? 0}', textMuted),
        if ((s['returnsCount'] ?? 0) > 0)
          _row(
              _isUrdu ? 'واپسیاں' : 'Returns',
              '${s['returnsCount']} • ${fmtRs(s['returnsAmount'])}',
              const Color(0xFFEF4444)),
      ],
    );
  }

  Widget _buildVegBreakdown() {
    final items = List<Map<String, dynamic>>.from(
        _data['vegetableBreakdown'] ?? []);
    return _section(
      Icons.eco_rounded,
      const Color(0xFF3B82F6),
      _isUrdu ? 'سبزی وار تفصیل' : 'Vegetable-wise Breakdown',
      items.isEmpty
          ? [
              Center(
                  child: Text(
                      _isUrdu ? 'آج کوئی فروخت نہیں' : 'No sales today',
                      style: const TextStyle(
                          color: textMuted, fontSize: 13)))
            ]
          : items
              .map((v) => _row(
                  v['vegetable_name']?.toString() ?? '',
                  '${fmtRs(v['totalRevenue'])} • ${v['totalKg']}kg',
                  const Color(0xFF3B82F6)))
              .toList(),
    );
  }

  Widget _buildVendorSummary() {
    final items =
        List<Map<String, dynamic>>.from(_data['vendorSummary'] ?? []);
    return _section(
      Icons.local_shipping_rounded,
      const Color(0xFF8B5CF6),
      _isUrdu ? 'وینڈر خلاصہ' : 'Vendor Summary',
      items.isEmpty
          ? [
              Center(
                  child: Text(
                      _isUrdu
                          ? 'آج کوئی وینڈر سرگرمی نہیں'
                          : 'No vendor activity today',
                      style: const TextStyle(
                          color: textMuted, fontSize: 13)))
            ]
          : items
              .map((v) => _row(
                  v['vendorName']?.toString() ?? '',
                  '${v['kgSupplied']}kg • Commission: ${fmtRs(v['commission'])}',
                  const Color(0xFF8B5CF6)))
              .toList(),
    );
  }

  Widget _buildCreditSummary() {
    final items =
        List<Map<String, dynamic>>.from(_data['creditCustomers'] ?? []);
    final totalOut = _data['totalOutstanding'] ?? 0;
    return _section(
      Icons.credit_card_rounded,
      const Color(0xFFF59E0B),
      _isUrdu ? 'ادھار گاہک خلاصہ' : 'Credit Customers Summary',
      [
        _row(_isUrdu ? 'میعاد گزرے' : 'Overdue',
            '${_data['overdueCustomers'] ?? 0}',
            const Color(0xFFEF4444)),
        _row(_isUrdu ? 'کل واجب' : 'Total Outstanding',
            fmtRs(totalOut), const Color(0xFFF59E0B)),
        if (items.isNotEmpty) ...[
          const SizedBox(height: 4),
          ...items.take(5).map((c) => _row(
              c['name']?.toString() ?? '',
              'Due: ${fmtRs(c['balance_due'])}',
              const Color(0xFFF59E0B))),
          if (items.length > 5)
            Center(
                child: Text(
                    '+ ${items.length - 5} ${_isUrdu ? "مزید" : "more"}',
                    style: const TextStyle(
                        color: textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600))),
        ],
      ],
    );
  }

  Widget _buildManagerActivity() {
    final items =
        List<Map<String, dynamic>>.from(_data['managerActivity'] ?? []);
    return _section(
      Icons.manage_accounts_rounded,
      const Color(0xFFF59E0B),
      _isUrdu ? 'مینیجر سرگرمی' : 'Manager Activity Summary',
      items.isEmpty
          ? [
              Center(
                  child: Text(
                      _isUrdu
                          ? 'کوئی سرگرمی نہیں'
                          : 'No manager activity',
                      style: const TextStyle(
                          color: textMuted, fontSize: 13)))
            ]
          : items
              .map((m) => _row(
                  m['managerName']?.toString() ?? '',
                  '${m['txnCount']} txns • ${fmtRs(m['totalSales'])}',
                  const Color(0xFFF59E0B)))
              .toList(),
    );
  }

  Widget _buildOffAppSummary() {
    final items =
        List<Map<String, dynamic>>.from(_data['offAppUpdates'] ?? []);
    return _section(
      Icons.person_off_rounded,
      const Color(0xFF06B6D4),
      _isUrdu ? 'آف-ایپ اپ ڈیٹ' : 'Off-App Credit Updates',
      items.isEmpty
          ? [
              Center(
                  child: Text(
                      _isUrdu
                          ? 'آج کوئی آف-ایپ اپ ڈیٹ نہیں'
                          : 'No off-app updates today',
                      style: const TextStyle(
                          color: textMuted, fontSize: 13)))
            ]
          : items
              .map((o) => _row(
                  o['full_name']?.toString() ?? '',
                  'Balance: ${fmtRs(o['balance_due'])}',
                  const Color(0xFF06B6D4)))
              .toList(),
    );
  }

  Widget _section(IconData icon, Color color, String title,
          List<Widget> children) =>
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3))
            ]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10)),
                child:
                    Center(child: Icon(icon, color: color, size: 18))),
            const SizedBox(width: 10),
            Text(title,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: textDark)),
          ]),
          const SizedBox(height: 12),
          const Divider(color: Color(0xFFE8EFE9), height: 1),
          const SizedBox(height: 10),
          ...children,
        ]),
      );

  Widget _row(String label, String value, Color color) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                  child: Row(children: [
                Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                        color: color, shape: BoxShape.circle)),
                const SizedBox(width: 8),
                Flexible(
                    child: Text(label,
                        style: const TextStyle(
                            fontSize: 13,
                            color: textMuted,
                            fontWeight: FontWeight.w600))),
              ])),
              Text(value,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: color)),
            ]),
      );

  Widget _buildActions() => Row(children: [
        Expanded(
          child: GestureDetector(
            onTap: () => _snack(
                _isUrdu ? 'PDF جلد آ رہا ہے' : 'PDF coming soon', false),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [greenDark, greenMid]),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                        color: greenDark.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4))
                  ]),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.download_rounded,
                        color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    Text(_isUrdu ? 'PDF ڈاؤن لوڈ' : 'Download PDF',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w800)),
                  ]),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GestureDetector(
            onTap: _shareText,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                  color: const Color(0xFF25D366),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                        color: const Color(0xFF25D366).withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4))
                  ]),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.share_rounded,
                        color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    Text(_isUrdu ? 'واٹس ایپ شیئر' : 'WhatsApp Share',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w800)),
                  ]),
            ),
          ),
        ),
      ]);

  void _shareText() {
    final s = _data['sales'] as Map<String, dynamic>? ?? {};
    _snack(
        '📊 SabziDukan ${_dispDate(_date)}\n'
        'Total: ${fmtRs(s['totalRevenue'])}, '
        'Cash: ${fmtRs(s['cashSales'])}, '
        'Credit: ${fmtRs(s['creditSales'])}\n'
        'Orders: ${s['totalTxns'] ?? 0}',
        false);
  }

  void _snack(String msg, bool isErr) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isErr ? const Color(0xFFEF4444) : greenAccent,
      behavior: SnackBarBehavior.floating,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }
}

// ══════════════════════════════════════════════════════════════
//  SCREEN 21 — ACTIVITY LOG
// ══════════════════════════════════════════════════════════════
class ActivityLogScreen extends StatefulWidget {
  const ActivityLogScreen({super.key});
  @override
  State<ActivityLogScreen> createState() => _ActivityLogScreenState();
}

class _ActivityLogScreenState extends State<ActivityLogScreen> {
  bool _isUrdu = false;
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _logs = [];
  List<Map<String, dynamic>> _managers = [];
  String? _managerId;
  String? _actionType;
  String? _fromDate;
  String? _toDate;

  static const _actionTypes = [
    {'key': 'sale_recorded',       'en': 'Sale',          'ur': 'فروخت'},
    {'key': 'payment_received',    'en': 'Payment',       'ur': 'ادائیگی'},
    {'key': 'return_processed',    'en': 'Return',        'ur': 'واپسی'},
    {'key': 'customer_added',      'en': 'Customer Add',  'ur': 'گاہک شامل'},
    {'key': 'customer_edited',     'en': 'Customer Edit', 'ur': 'گاہک ترمیم'},
    {'key': 'vendor_stock_added',  'en': 'Stock Added',   'ur': 'اسٹاک'},
    {'key': 'vendor_payout_given', 'en': 'Payout',        'ur': 'ادائیگی'},
    {'key': 'employee_added',      'en': 'Emp Added',     'ur': 'ملازم شامل'},
    {'key': 'salary_paid',         'en': 'Salary',        'ur': 'تنخواہ'},
    {'key': 'commission_changed',  'en': 'Commission',    'ur': 'کمیشن'},
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    final p = <String, String>{};
    if (_managerId != null) p['managerId'] = _managerId!;
    if (_actionType != null) p['actionType'] = _actionType!;
    if (_fromDate != null) p['from'] = _fromDate!;
    if (_toDate != null) p['to'] = _toDate!;
    final qs = p.isNotEmpty
        ? '?${p.entries.map((e) => '${e.key}=${e.value}').join('&')}'
        : '';

    final r1 = await _Api.get('/api/owner/reports/activity$qs');
    final r2 = await _Api.get('/api/owner/managers');
    if (!mounted) return;
    if (r1['success'] == true) {
      _logs = List<Map<String, dynamic>>.from(r1['data'] ?? []);
    } else {
      _error = r1['message'];
    }
    if (r2['success'] == true) {
      _managers = List<Map<String, dynamic>>.from(r2['data'] ?? []);
    }
    setState(() => _isLoading = false);
  }

  Color _aColor(String? t) {
    switch (t) {
      case 'sale_recorded': return greenAccent;
      case 'payment_received': return const Color(0xFF3B82F6);
      case 'return_processed': return const Color(0xFFEF4444);
      case 'customer_added': return const Color(0xFF8B5CF6);
      case 'customer_edited': return const Color(0xFFF59E0B);
      case 'vendor_stock_added': return const Color(0xFF06B6D4);
      case 'vendor_payout_given': return const Color(0xFF10B981);
      case 'salary_paid': return const Color(0xFF8B5CF6);
      case 'commission_changed': return const Color(0xFFF97316);
      default: return textMuted;
    }
  }

  IconData _aIcon(String? t) {
    switch (t) {
      case 'sale_recorded': return Icons.receipt_rounded;
      case 'payment_received': return Icons.payments_rounded;
      case 'return_processed': return Icons.undo_rounded;
      case 'customer_added': return Icons.person_add_rounded;
      case 'customer_edited': return Icons.edit_rounded;
      case 'vendor_stock_added': return Icons.inventory_rounded;
      case 'vendor_payout_given': return Icons.account_balance_rounded;
      case 'employee_added': return Icons.badge_rounded;
      case 'salary_paid': return Icons.monetization_on_rounded;
      case 'commission_changed': return Icons.percent_rounded;
      default: return Icons.history_rounded;
    }
  }

  Future<void> _pickRange() async {
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2025),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
          data: ThemeData.light().copyWith(
              colorScheme:
                  const ColorScheme.light(primary: greenAccent)),
          child: child!),
    );
    if (r != null) {
      setState(() {
        _fromDate = r.start.toIso8601String().split('T')[0];
        _toDate = r.end.toIso8601String().split('T')[0];
      });
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          _buildAppHeader(
            context: context,
            titleEn: 'Activity Log',
            titleUr: 'سرگرمی لاگ',
            isUrdu: _isUrdu,
            onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
            subtitle: '${_logs.length} ${_isUrdu ? "اندراج" : "entries"}',
            actions: [
              GestureDetector(
                onTap: _showFilterSheet,
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                      color: (_managerId != null ||
                              _actionType != null ||
                              _fromDate != null)
                          ? greenAccent
                          : Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.25),
                          width: 1.5)),
                  child: Row(children: [
                    const Icon(Icons.filter_list_rounded,
                        color: Colors.white, size: 16),
                    const SizedBox(width: 4),
                    Text(_isUrdu ? 'فلٹر' : 'Filter',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
            ],
          ),
          // active filter bar
          if (_managerId != null ||
              _actionType != null ||
              _fromDate != null)
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
              child: Row(children: [
                const Icon(Icons.filter_list_rounded,
                    size: 14, color: greenAccent),
                const SizedBox(width: 6),
                Expanded(
                    child: Text(
                  [
                    if (_managerId != null)
                      _managers
                          .firstWhere(
                              (m) => m['id'].toString() == _managerId,
                              orElse: () => {'full_name': ''})['full_name'] ??
                          '',
                    if (_actionType != null)
                      (_actionTypes.firstWhere(
                              (a) => a['key'] == _actionType,
                              orElse: () =>
                                  {'en': _actionType!, 'ur': _actionType!}))[
                          _isUrdu ? 'ur' : 'en']!,
                    if (_fromDate != null) '$_fromDate → $_toDate',
                  ].where((s) => s.isNotEmpty).join(' • '),
                  style: const TextStyle(
                      fontSize: 11,
                      color: greenAccent,
                      fontWeight: FontWeight.w700),
                )),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _managerId = null;
                      _actionType = null;
                      _fromDate = null;
                      _toDate = null;
                    });
                    _load();
                  },
                  child: const Icon(Icons.close_rounded,
                      size: 16, color: textMuted),
                ),
              ]),
            ),
          Expanded(child: _buildBody()),
        ]),
      ),
    );
  }

  void _showFilterSheet() => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
            borderRadius:
                BorderRadius.vertical(top: Radius.circular(24))),
        builder: (_) => StatefulBuilder(
          builder: (ctx, setSt) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(
                        child: Text(_isUrdu ? 'فلٹر' : 'Filter Logs',
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: textDark))),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _managerId = null;
                          _actionType = null;
                          _fromDate = null;
                          _toDate = null;
                        });
                        Navigator.pop(ctx);
                        _load();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                            color: const Color(0xFFEF4444)
                                .withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20)),
                        child: Text(_isUrdu ? 'صاف کریں' : 'Clear',
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFEF4444))),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  // Manager chips
                  Text(_isUrdu ? 'مینیجر' : 'Manager',
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: textDark)),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      _chip(_isUrdu ? 'سب' : 'All',
                          _managerId == null,
                          () => setSt(() => _managerId = null)),
                      ..._managers.map((m) => _chip(
                          m['full_name'] ?? '',
                          _managerId == m['id'].toString(),
                          () => setSt(() =>
                              _managerId = m['id'].toString()))),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  // Action type chips
                  Text(_isUrdu ? 'عمل' : 'Action Type',
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: textDark)),
                  const SizedBox(height: 8),
                  Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _chip(_isUrdu ? 'سب' : 'All',
                            _actionType == null,
                            () => setSt(() => _actionType = null)),
                        ..._actionTypes.map((a) => _chip(
                            _isUrdu ? a['ur']! : a['en']!,
                            _actionType == a['key'],
                            () => setSt(
                                () => _actionType = a['key']))),
                      ]),
                  const SizedBox(height: 14),
                  // Date range
                  GestureDetector(
                    onTap: () async {
                      Navigator.pop(ctx);
                      await _pickRange();
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                          color: _fromDate != null
                              ? greenAccent.withOpacity(0.1)
                              : cream,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: _fromDate != null
                                  ? greenAccent.withOpacity(0.3)
                                  : const Color(0xFFE8EFE9),
                              width: 1.5)),
                      child: Row(children: [
                        Icon(Icons.date_range_rounded,
                            color: _fromDate != null
                                ? greenAccent
                                : textMuted,
                            size: 18),
                        const SizedBox(width: 10),
                        Text(
                            _fromDate != null
                                ? '$_fromDate  →  $_toDate'
                                : (_isUrdu
                                    ? 'تاریخ کی حد منتخب کریں'
                                    : 'Select Date Range'),
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: _fromDate != null
                                    ? greenAccent
                                    : textMuted)),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _load();
                      },
                      style: ElevatedButton.styleFrom(
                          backgroundColor: greenAccent,
                          foregroundColor: Colors.white,
                          padding:
                              const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(14))),
                      child: Text(
                          _isUrdu ? 'فلٹر لگائیں' : 'Apply Filter',
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800)),
                    ),
                  ),
                  const SizedBox(height: 10),
                ]),
          ),
        ),
      );

  Widget _chip(String label, bool sel, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(right: 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
              color: sel ? greenAccent : greenAccent.withOpacity(0.08),
              borderRadius: BorderRadius.circular(20)),
          child: Text(label,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: sel ? Colors.white : greenAccent)),
        ),
      );

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
          child: CircularProgressIndicator(color: greenAccent));
    }
    if (_error != null) return _errorWidget(_error!, _load);
    if (_logs.isEmpty) {
      return _emptyWidget(Icons.history_rounded,
          _isUrdu ? 'کوئی سرگرمی نہیں' : 'No activity found');
    }
    return RefreshIndicator(
      color: greenAccent,
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        itemCount: _logs.length,
        itemBuilder: (_, i) => _logCard(_logs[i]),
      ),
    );
  }

  Widget _logCard(Map<String, dynamic> log) {
    final type = log['action_type']?.toString() ?? '';
    final color = _aColor(type);
    final desc = log['description']?.toString() ?? type.replaceAll('_', ' ');
    final byName = log['performedByName']?.toString() ?? '';
    final byId = log['performedByUniqueId']?.toString() ?? '';
    Map<String, dynamic>? oldV;
    Map<String, dynamic>? newV;
    try {
      if (log['old_values'] != null && log['old_values'].toString().isNotEmpty) {
        oldV = jsonDecode(log['old_values'].toString()) as Map<String, dynamic>;
      }
      if (log['new_values'] != null && log['new_values'].toString().isNotEmpty) {
        newV = jsonDecode(log['new_values'].toString()) as Map<String, dynamic>;
      }
    } catch (_) {}

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.1), width: 1.5),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.03), blurRadius: 8)
          ]),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(13)),
          child: Center(child: Icon(_aIcon(type), color: color, size: 20)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Row(children: [
              Expanded(
                  child: Text(desc,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: textDark))),
              Text(relTime(log['performed_at']?.toString()),
                  style: const TextStyle(
                      fontSize: 10,
                      color: textMuted,
                      fontWeight: FontWeight.w600)),
            ]),
            const SizedBox(height: 4),
            Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8)),
                child: Text(type.replaceAll('_', ' '),
                    style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: color)),
              ),
              if (byName.isNotEmpty) ...[
                const SizedBox(width: 6),
                const Icon(Icons.manage_accounts_rounded,
                    size: 10, color: textMuted),
                const SizedBox(width: 3),
                Flexible(
                    child: Text('$byName ($byId)',
                        style: const TextStyle(
                            fontSize: 10,
                            color: textMuted,
                            fontWeight: FontWeight.w600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis)),
              ],
            ]),
            // before / after
            if (oldV != null || newV != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: cream,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: const Color(0xFFE8EFE9), width: 1)),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  if (oldV != null)
                    Row(children: [
                      const Icon(Icons.undo_rounded,
                          size: 11, color: Color(0xFFEF4444)),
                      const SizedBox(width: 4),
                      Flexible(
                          child: Text(
                              '${_isUrdu ? "پہلے" : "Before"}: '
                              '${oldV.entries.take(3).map((e) => '${e.key}: ${e.value}').join(', ')}',
                              style: const TextStyle(
                                  fontSize: 10,
                                  color: Color(0xFFEF4444),
                                  fontWeight: FontWeight.w600))),
                    ]),
                  if (oldV != null && newV != null)
                    const SizedBox(height: 3),
                  if (newV != null)
                    Row(children: [
                      const Icon(Icons.redo_rounded,
                          size: 11, color: greenAccent),
                      const SizedBox(width: 4),
                      Flexible(
                          child: Text(
                              '${_isUrdu ? "بعد" : "After"}: '
                              '${newV.entries.take(3).map((e) => '${e.key}: ${e.value}').join(', ')}',
                              style: const TextStyle(
                                  fontSize: 10,
                                  color: greenAccent,
                                  fontWeight: FontWeight.w600))),
                    ]),
                ]),
              ),
            ],
            const SizedBox(height: 4),
            Text(fmtDateTime(log['performed_at']?.toString()),
                style: const TextStyle(
                    fontSize: 10,
                    color: textMuted,
                    fontWeight: FontWeight.w500)),
          ]),
        ),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════
//  SCREEN 22 — COMMISSION SETTINGS
// ══════════════════════════════════════════════════════════════
class CommissionSettingsScreen extends StatefulWidget {
  const CommissionSettingsScreen({super.key});
  @override
  State<CommissionSettingsScreen> createState() =>
      _CommissionSettingsScreenState();
}

class _CommissionSettingsScreenState
    extends State<CommissionSettingsScreen> {
  bool _isUrdu = false;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;
  double _rate = 0;
  List<Map<String, dynamic>> _history = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    final res = await _Api.get('/api/owner/reports/commission');
    if (!mounted) return;
    if (res['success'] == true) {
      final d = res['data'] as Map<String, dynamic>;
      setState(() {
        _rate = double.tryParse(d['currentRate']?.toString() ?? '0') ?? 0;
        _history = List<Map<String, dynamic>>.from(d['history'] ?? []);
        _isLoading = false;
      });
    } else {
      setState(() {
        _error = res['message'];
        _isLoading = false;
      });
    }
  }

  Future<void> _editRate() async {
    final ctrl = TextEditingController(text: _rate.toStringAsFixed(1));
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
            _isUrdu ? 'کمیشن شرح تبدیل کریں' : 'Update Commission Rate'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(
              _isUrdu
                  ? 'یہ شرح تمام وینڈر فروخت پر لاگو ہوگی'
                  : 'This rate applies to all vendor sales.',
              style: const TextStyle(fontSize: 13, color: textMuted)),
          const SizedBox(height: 16),
          TextField(
            controller: ctrl,
            keyboardType: const TextInputType.numberWithOptions(
                decimal: true),
            decoration: InputDecoration(
              labelText: _isUrdu ? 'نئی شرح (%)' : 'New Rate (%)',
              suffixText: '%',
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(_isUrdu ? 'منسوخ' : 'Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: greenAccent,
                foregroundColor: Colors.white),
            child: Text(_isUrdu ? 'محفوظ کریں' : 'Save'),
          ),
        ],
      ),
    );
    if (ok == true) {
      final nv = double.tryParse(ctrl.text.trim());
      if (nv == null || nv < 0 || nv > 100) {
        _snack(_isUrdu ? 'غلط شرح' : 'Invalid rate (0-100)', true);
        return;
      }
      setState(() => _isSaving = true);
      final res = await _Api.put(
          '/api/owner/reports/commission', {'rate': nv});
      setState(() => _isSaving = false);
      if (res['success'] == true) {
        _snack(
            _isUrdu ? 'کمیشن اپ ڈیٹ ہوگئی' : 'Commission updated', false);
        _load();
      } else {
        _snack(res['message'] ?? 'Failed', true);
      }
    }
  }

  void _snack(String msg, bool isErr) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isErr ? const Color(0xFFEF4444) : greenAccent,
      behavior: SnackBarBehavior.floating,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          _buildAppHeader(
            context: context,
            titleEn: 'Commission Settings',
            titleUr: 'کمیشن سیٹنگ',
            isUrdu: _isUrdu,
            onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: greenAccent))
                : _error != null
                    ? _errorWidget(_error!, _load)
                    : RefreshIndicator(
                        color: greenAccent,
                        onRefresh: _load,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          child: Column(children: [
                            _buildRateCard(),
                            const SizedBox(height: 20),
                            _buildHistory(),
                          ]),
                        ),
                      ),
          ),
        ]),
      ),
    );
  }

  Widget _buildRateCard() => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [greenDark, greenMid]),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                  color: greenDark.withOpacity(0.3),
                  blurRadius: 16,
                  offset: const Offset(0, 6))
            ]),
        child: Column(children: [
          Row(children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(16)),
              child: const Center(
                  child: Icon(Icons.percent_rounded,
                      color: Colors.white, size: 28)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(
                    _isUrdu
                        ? 'موجودہ کمیشن شرح'
                        : 'Current Commission Rate',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
                Text('${_rate.toStringAsFixed(1)}%',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        height: 1.1)),
                Text(
                    _isUrdu
                        ? 'تمام وینڈر فروخت پر لاگو'
                        : 'Applied to all vendor sales',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 11,
                        fontWeight: FontWeight.w600)),
              ]),
            ),
          ]),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: _isSaving ? null : _editRate,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14)),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                color: greenAccent, strokeWidth: 2))
                        : const Icon(Icons.edit_rounded,
                            color: greenAccent, size: 18),
                    const SizedBox(width: 8),
                    Text(_isUrdu ? 'شرح تبدیل کریں' : 'Update Rate',
                        style: const TextStyle(
                            color: greenAccent,
                            fontSize: 14,
                            fontWeight: FontWeight.w800)),
                  ]),
            ),
          ),
        ]),
      );

  Widget _buildHistory() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_isUrdu ? 'تبدیلی کی تاریخ' : 'Change History',
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: textDark)),
          const SizedBox(height: 12),
          _history.isEmpty
              ? _emptyWidget(Icons.history_rounded,
                  _isUrdu ? 'کوئی تبدیلی نہیں' : 'No changes yet')
              : Container(
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 10)
                      ]),
                  child: Column(
                    children: _history.asMap().entries.map((entry) {
                      final i = entry.key;
                      final h = entry.value;
                      final oldR = double.tryParse(
                              h['old_rate']?.toString() ?? '0') ??
                          0;
                      final newR = double.tryParse(
                              h['new_rate']?.toString() ?? '0') ??
                          0;
                      final up = newR > oldR;
                      return Column(children: [
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                  color: up
                                      ? greenAccent.withOpacity(0.1)
                                      : const Color(0xFFEF4444)
                                          .withOpacity(0.1),
                                  borderRadius:
                                      BorderRadius.circular(13)),
                              child: Center(
                                  child: Icon(
                                      up
                                          ? Icons.trending_up_rounded
                                          : Icons.trending_down_rounded,
                                      color: up
                                          ? greenAccent
                                          : const Color(0xFFEF4444),
                                      size: 22)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                Row(children: [
                                  _rateTag(
                                      '${oldR.toStringAsFixed(1)}%',
                                      const Color(0xFFEF4444)),
                                  const Padding(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 6),
                                    child: Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 14,
                                        color: textMuted),
                                  ),
                                  _rateTag(
                                      '${newR.toStringAsFixed(1)}%',
                                      greenAccent),
                                ]),
                                const SizedBox(height: 4),
                                if ((h['changedByName']
                                            ?.toString() ??
                                        '')
                                    .isNotEmpty)
                                  Row(children: [
                                    const Icon(Icons.person_rounded,
                                        size: 11, color: textMuted),
                                    const SizedBox(width: 3),
                                    Text(
                                        h['changedByName'].toString(),
                                        style: const TextStyle(
                                            fontSize: 11,
                                            color: textMuted,
                                            fontWeight:
                                                FontWeight.w600)),
                                  ]),
                                Text(
                                    fmtDateTime(h['changed_at']
                                        ?.toString()),
                                    style: const TextStyle(
                                        fontSize: 10,
                                        color: textMuted,
                                        fontWeight:
                                            FontWeight.w500)),
                              ]),
                            ),
                          ]),
                        ),
                        if (i < _history.length - 1)
                          const Divider(
                              height: 1,
                              color: Color(0xFFE8EFE9),
                              indent: 70,
                              endIndent: 14),
                      ]);
                    }).toList(),
                  ),
                ),
        ],
      );

  Widget _rateTag(String val, Color color) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8)),
        child: Text(val,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: color)),
      );
}