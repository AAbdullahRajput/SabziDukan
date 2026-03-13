import 'package:flutter/material.dart';
import '../../services/api_service.dart';

// ── Shared colour palette ─────────────────────────────────────
const Color greenDark   = Color(0xFF1A5C38);
const Color greenMid    = Color(0xFF2E7D52);
const Color greenAccent = Color(0xFF40C074);
const Color cream       = Color(0xFFF5F7F5);
const Color textDark    = Color(0xFF1A2E22);
const Color textMuted   = Color(0xFF7A9080);

// ═══════════════════════════════════════════════════════════════
// SCREEN 0A — MANAGER LIST  (Owner)
// ═══════════════════════════════════════════════════════════════
class ManagerListScreen extends StatefulWidget {
  const ManagerListScreen({super.key});
  @override
  State<ManagerListScreen> createState() => _ManagerListScreenState();
}

class _ManagerListScreenState extends State<ManagerListScreen> {
  bool   _isUrdu    = false;
  bool   _isLoading = true;
  String? _errorMsg;
  List<Map<String, dynamic>> _managers = [];
  List<Map<String, dynamic>> _filtered  = [];
  String _activeFilter = 'All';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    _searchCtrl.addListener(_onSearch);
  }

  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { _isLoading = true; _errorMsg = null; });
    try {
      final res = await ApiService.getManagers();
      if (res['success'] == true) {
        final list = List<Map<String, dynamic>>.from(res['data'] ?? []);
        setState(() { _managers = list; _isLoading = false; });
        _onSearch();
      } else {
        setState(() { _errorMsg = res['message'] ?? 'Failed'; _isLoading = false; });
      }
    } catch (e) {
      setState(() { _errorMsg = 'Connection failed.'; _isLoading = false; });
    }
  }

  void _onSearch() {
    final q = _searchCtrl.text.toLowerCase();
    setState(() {
      var base = _managers;
      if (_activeFilter == 'Active')  base = _managers.where((m) => m['is_active'] == 1 || m['is_active'] == true).toList();
      if (_activeFilter == 'Removed') base = _managers.where((m) => m['is_active'] == 0 || m['is_active'] == false).toList();
      _filtered = q.isEmpty ? base : base.where((m) =>
        (m['full_name'] ?? '').toString().toLowerCase().contains(q) ||
        (m['unique_id'] ?? '').toString().toLowerCase().contains(q) ||
        (m['phone']    ?? '').toString().contains(q)).toList();
    });
  }

  String _fmt(dynamic v) {
    final d = double.tryParse(v?.toString() ?? '0') ?? 0;
    if (d == 0) return 'Rs 0';
    final s = d.toStringAsFixed(0);
    final buf = StringBuffer();
    int start = s.length % 3;
    if (start > 0) buf.write(s.substring(0, start));
    for (int i = start; i < s.length; i += 3) { if (buf.isNotEmpty) buf.write(','); buf.write(s.substring(i, i + 3)); }
    return 'Rs $buf';
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          _buildHeader(),
          _buildFilters(),
          _buildSearch(),
          Expanded(child: _buildBody()),
        ]),
      ),
    );
  }

  Widget _buildHeader() => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [greenDark, greenMid]),
    ),
    child: SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
        child: Row(children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(width: 38, height: 38,
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5)),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_isUrdu ? 'مینیجر فہرست' : 'Manager List',
              style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
            Text('${_filtered.length} ${_isUrdu ? "مینیجر" : "managers"}',
              style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 11, fontWeight: FontWeight.w600)),
          ])),
          GestureDetector(
            onTap: () => setState(() => _isUrdu = !_isUrdu),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5)),
              child: Text(_isUrdu ? 'EN' : 'اردو',
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ),
          GestureDetector(
            onTap: () async {
              await Navigator.push(context,
                MaterialPageRoute(builder: (_) => AddEditManagerScreen(isUrdu: _isUrdu)));
              _load();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: greenAccent, borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: greenAccent.withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 3))]),
              child: Row(children: [
                const Icon(Icons.add_rounded, color: Colors.white, size: 16),
                const SizedBox(width: 4),
                Text(_isUrdu ? 'شامل' : 'Add',
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
        ]),
      ),
    ),
  );

  Widget _buildFilters() {
    final filters = [
      {'key': 'All',     'en': 'All',     'ur': 'سب'},
      {'key': 'Active',  'en': 'Active',  'ur': 'فعال'},
      {'key': 'Removed', 'en': 'Removed', 'ur': 'ہٹائے'},
    ];
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(children: filters.map((f) {
        final sel = _activeFilter == f['key'];
        Color col = f['key'] == 'Removed' ? const Color(0xFFEF4444) : f['key'] == 'Active' ? greenAccent : textMuted;
        return GestureDetector(
          onTap: () { setState(() => _activeFilter = f['key']!); _onSearch(); },
          child: Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: sel ? col : col.withOpacity(0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: sel ? Colors.transparent : col.withOpacity(0.3), width: 1.5)),
            child: Text(_isUrdu ? (f['ur'] ?? '') : (f['en'] ?? ''),
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: sel ? Colors.white : col)),
          ),
        );
      }).toList()),
    );
  }

  Widget _buildSearch() => Container(
    color: Colors.white,
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
    child: TextField(
      controller: _searchCtrl,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textDark),
      decoration: InputDecoration(
        hintText: _isUrdu ? 'نام، آئی ڈی یا فون سے تلاش...' : 'Search by name, ID or phone...',
        hintStyle: const TextStyle(color: textMuted, fontSize: 13),
        prefixIcon: const Icon(Icons.search_rounded, color: textMuted, size: 20),
        suffixIcon: _searchCtrl.text.isNotEmpty
          ? GestureDetector(onTap: () { _searchCtrl.clear(); _onSearch(); },
              child: const Icon(Icons.close_rounded, color: textMuted, size: 18))
          : null,
        filled: true, fillColor: cream,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9), width: 1.5)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9), width: 1.5)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: greenAccent, width: 2)),
      ),
    ),
  );

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: greenAccent));
    if (_errorMsg != null) return _errorWidget(_errorMsg!, _load);
    if (_filtered.isEmpty) return _emptyWidget(Icons.manage_accounts_rounded,
      _isUrdu ? 'کوئی مینیجر نہیں ملا' : 'No managers found');
    return RefreshIndicator(
      color: greenAccent,
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: _filtered.length,
        itemBuilder: (_, i) => _managerCard(_filtered[i]),
      ),
    );
  }

  Widget _managerCard(Map<String, dynamic> m) {
    final isActive   = m['is_active'] == true || m['is_active'] == 1;
    final name       = m['full_name']?.toString() ?? '';
    final initial    = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final empCount   = _toInt(m['employeeCount']);
    final txnCount   = _toInt(m['totalTransactions']);
    final salary     = double.tryParse(m['currentSalary']?.toString() ?? '0') ?? 0;

    return GestureDetector(
      onTap: isActive
        ? () async {
            await Navigator.push(context,
              MaterialPageRoute(builder: (_) => ManagerDetailScreen(managerId: m['id'], isUrdu: _isUrdu)));
            _load();
          }
        : () async {
            await Navigator.push(context,
              MaterialPageRoute(builder: (_) => ManagerDetailScreen(managerId: m['id'], isUrdu: _isUrdu, readOnly: true)));
            _load();
          },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isActive ? Colors.transparent : const Color(0xFFEF4444).withOpacity(0.25), width: 1.5),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 3))]),
        child: Row(children: [
          Container(width: 52, height: 52,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: isActive
                ? [greenDark, greenMid]
                : [Colors.grey.shade400, Colors.grey.shade500]),
              borderRadius: BorderRadius.circular(16)),
            child: Center(child: Text(initial,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white)))),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(child: Text(name,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textDark),
                overflow: TextOverflow.ellipsis)),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: isActive ? greenAccent.withOpacity(0.1) : const Color(0xFFEF4444).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(20)),
                child: Text(isActive ? (_isUrdu ? 'فعال' : 'Active') : (_isUrdu ? 'ہٹایا' : 'Removed'),
                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800,
                    color: isActive ? greenAccent : const Color(0xFFEF4444)))),
            ]),
            const SizedBox(height: 2),
            Text(m['unique_id'] ?? '',
              style: const TextStyle(fontSize: 11, color: greenAccent, fontWeight: FontWeight.w700)),
            Text(m['phone']?.toString() ?? '',
              style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Row(children: [
              _chip(Icons.badge_rounded, '$empCount ${_isUrdu ? "ملازم" : "emp"}', const Color(0xFF3B82F6)),
              const SizedBox(width: 6),
              _chip(Icons.receipt_rounded, '$txnCount ${_isUrdu ? "ٹرانزیکشن" : "txns"}', const Color(0xFF8B5CF6)),
            ]),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (salary > 0) ...[
              Text(_fmt(salary),
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF8B5CF6))),
              Text(_isUrdu ? 'تنخواہ' : 'salary',
                style: const TextStyle(fontSize: 9, color: textMuted, fontWeight: FontWeight.w600)),
            ],
            const SizedBox(height: 4),
            Icon(Icons.chevron_right_rounded, color: isActive ? textMuted : Colors.grey.shade300, size: 18),
          ]),
        ]),
      ),
    );
  }

  Widget _chip(IconData icon, String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(8)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 10, color: color),
      const SizedBox(width: 3),
      Text(label, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: color)),
    ]),
  );

  int _toInt(dynamic v) => v == null ? 0 : int.tryParse(v.toString()) ?? 0;
}

// ═══════════════════════════════════════════════════════════════
// SCREEN 0B — MANAGER DETAIL  (Owner)
// ═══════════════════════════════════════════════════════════════
class ManagerDetailScreen extends StatefulWidget {
  final int managerId;
  final bool isUrdu;
  final bool readOnly;
  const ManagerDetailScreen({super.key, required this.managerId, this.isUrdu = false, this.readOnly = false});
  @override
  State<ManagerDetailScreen> createState() => _ManagerDetailScreenState();
}

class _ManagerDetailScreenState extends State<ManagerDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  bool _isUrdu = false;
  bool _isLoading = true;
  String? _errorMsg;
  Map<String, dynamic> _manager      = {};
  List<Map<String, dynamic>> _employees    = [];
  List<Map<String, dynamic>> _activityLog  = [];
  List<Map<String, dynamic>> _salaryHistory = [];
  Map<String, dynamic>? _currentSalary;

  @override
  void initState() {
    super.initState();
    _isUrdu = widget.isUrdu;
    _tabs = TabController(length: 4, vsync: this);
    _load();
  }

  @override
  void dispose() { _tabs.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { _isLoading = true; _errorMsg = null; });
    try {
      final res = await ApiService.getManagerDetail(widget.managerId);
      if (res['success'] == true) {
        final d = res['data'] as Map<String, dynamic>;
        setState(() {
          _manager       = Map<String, dynamic>.from(d['manager'] ?? {});
          _employees     = List<Map<String, dynamic>>.from(d['employees'] ?? []);
          _activityLog   = List<Map<String, dynamic>>.from(d['activityLog'] ?? []);
          _salaryHistory = List<Map<String, dynamic>>.from(d['salaryHistory'] ?? []);
          _currentSalary = d['currentSalary'] != null ? Map<String, dynamic>.from(d['currentSalary']) : null;
          _isLoading = false;
        });
      } else {
        setState(() { _errorMsg = res['message'] ?? 'Failed'; _isLoading = false; });
      }
    } catch (e) {
      setState(() { _errorMsg = 'Connection failed.'; _isLoading = false; });
    }
  }

  Future<void> _deactivateManager() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_isUrdu ? 'مینیجر غیر فعال کریں' : 'Deactivate Manager'),
        content: Text(_isUrdu
          ? 'کیا آپ واقعی اس مینیجر کو غیر فعال کرنا چاہتے ہیں؟ تمام ریکارڈ محفوظ رہیں گے۔'
          : 'Deactivate this manager? All their records will be preserved.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
            child: Text(_isUrdu ? 'منسوخ' : 'Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFF59E0B), foregroundColor: Colors.white),
            child: Text(_isUrdu ? 'غیر فعال' : 'Deactivate')),
        ],
      ),
    );
    if (confirmed == true) {
      final res = await ApiService.deactivateManager(widget.managerId);
      if (res['success'] == true) {
        _snack(_isUrdu ? 'مینیجر غیر فعال ہو گیا' : 'Manager deactivated', false);
        _load();
      } else {
        _snack(res['message'] ?? 'Failed', true);
      }
    }
  }

  Future<void> _removeManager() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_isUrdu ? 'مینیجر ہٹائیں' : 'Remove Manager',
          style: const TextStyle(color: Color(0xFFEF4444))),
        content: Text(_isUrdu
          ? 'کیا آپ واقعی اس مینیجر کو ہٹانا چاہتے ہیں؟ تمام ریکارڈ پر "ہٹایا گیا" کا ٹیگ لگ جائے گا۔'
          : 'Remove this manager permanently? All records will be tagged "Removed" with today\'s date.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
            child: Text(_isUrdu ? 'منسوخ' : 'Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444), foregroundColor: Colors.white),
            child: Text(_isUrdu ? 'ہٹائیں' : 'Remove')),
        ],
      ),
    );
    if (confirmed == true) {
      final res = await ApiService.removeManager(widget.managerId);
      if (res['success'] == true) {
        _snack(_isUrdu ? 'مینیجر ہٹا دیا گیا' : 'Manager removed', false);
        if (mounted) Navigator.pop(context);
      } else {
        _snack(res['message'] ?? 'Failed', true);
      }
    }
  }

  Future<void> _manageSalary() async {
    final amtCtrl  = TextEditingController(
      text: _currentSalary?['monthly_amount']?.toString() ?? '');
    final notesCtrl = TextEditingController();
    String paymentType = 'salary';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(_isUrdu ? 'تنخواہ کا انتظام' : 'Manage Salary'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            // Payment type selector
            Container(
              decoration: BoxDecoration(color: cream, borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE8EFE9), width: 1.5)),
              child: Column(
                children: [
                  _salaryTypeOption(ctx, setSt, 'salary',    Icons.payments_rounded,          _isUrdu ? 'تنخواہ' : 'Salary Payment',    greenAccent,             paymentType, (v) { setSt(() => paymentType = v); }),
                  _salaryTypeOption(ctx, setSt, 'advance',   Icons.account_balance_rounded,   _isUrdu ? 'پیشگی' : 'Advance',             const Color(0xFF3B82F6), paymentType, (v) { setSt(() => paymentType = v); }),
                  _salaryTypeOption(ctx, setSt, 'bonus',     Icons.star_rounded,              _isUrdu ? 'بونس' : 'Bonus',                const Color(0xFF8B5CF6), paymentType, (v) { setSt(() => paymentType = v); }),
                  _salaryTypeOption(ctx, setSt, 'deduction', Icons.remove_circle_rounded,     _isUrdu ? 'کٹوتی' : 'Deduction',           const Color(0xFFEF4444), paymentType, (v) { setSt(() => paymentType = v); }, isLast: true),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(controller: amtCtrl, keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: _isUrdu ? 'رقم' : 'Amount', prefixText: 'Rs ',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
            const SizedBox(height: 10),
            TextField(controller: notesCtrl,
              decoration: InputDecoration(
                labelText: _isUrdu ? 'نوٹ (اختیاری)' : 'Notes (optional)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: Text(_isUrdu ? 'منسوخ' : 'Cancel')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white),
              child: Text(_isUrdu ? 'درج کریں' : 'Record')),
          ],
        ),
      ),
    );
    if (confirmed == true) {
      final amount = double.tryParse(amtCtrl.text.trim());
      if (amount == null || amount <= 0) return;
      final res = await ApiService.recordManagerSalary(
        managerId: widget.managerId,
        amount: amount,
        type: paymentType,
        notes: notesCtrl.text.trim().isNotEmpty ? notesCtrl.text.trim() : null,
      );
      if (res['success'] == true) {
        _snack(_isUrdu ? 'تنخواہ درج ہو گئی' : 'Salary recorded', false);
        _load();
      } else {
        _snack(res['message'] ?? 'Failed', true);
      }
    }
  }

  Widget _salaryTypeOption(
    BuildContext ctx, StateSetter setSt, String value, IconData icon, String label, Color color,
    String current, Function(String) onChanged, {bool isLast = false}) {
    final sel = current == value;
    return GestureDetector(
      onTap: () => onChanged(value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: sel ? color.withOpacity(0.08) : Colors.transparent,
          border: isLast ? null : const Border(bottom: BorderSide(color: Color(0xFFE8EFE9), width: 1))),
        child: Row(children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
            color: sel ? color : textDark))),
          if (sel) Icon(Icons.check_circle_rounded, color: color, size: 18),
        ]),
      ),
    );
  }

  void _snack(String msg, bool isError) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? const Color(0xFFEF4444) : greenAccent,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  String _fmt(dynamic v) {
    final d = double.tryParse(v?.toString() ?? '0') ?? 0;
    final s = d.toStringAsFixed(0);
    final buf = StringBuffer();
    int start = s.length % 3;
    if (start > 0) buf.write(s.substring(0, start));
    for (int i = start; i < s.length; i += 3) { if (buf.isNotEmpty) buf.write(','); buf.write(s.substring(i, i + 3)); }
    return 'Rs $buf';
  }

  String _fmtDate(String? d) {
    if (d == null) return 'N/A';
    try {
      final dt = DateTime.parse(d).toLocal();
      const mo = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${dt.day} ${mo[dt.month - 1]} ${dt.year}';
    } catch (_) { return d; }
  }

  String _relativeTime(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final dt   = DateTime.parse(dateStr).toLocal();
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 1)  return _isUrdu ? 'ابھی' : 'Just now';
      if (diff.inMinutes < 60) return _isUrdu ? '${diff.inMinutes} منٹ پہلے' : '${diff.inMinutes} min ago';
      if (diff.inHours   < 24) return _isUrdu ? '${diff.inHours} گھنٹے پہلے' : '${diff.inHours} hr ago';
      return _isUrdu ? '${diff.inDays} دن پہلے' : '${diff.inDays}d ago';
    } catch (_) { return ''; }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          _buildHeader(),
          if (!_isLoading) _buildTabBar(),
          Expanded(child: _buildBody()),
        ]),
      ),
    );
  }

  Widget _buildHeader() {
    final isActive = _manager['is_active'] == 1 || _manager['is_active'] == true;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [greenDark, greenMid]),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
          child: Row(children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(width: 38, height: 38,
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5)),
                child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(_isUrdu ? 'مینیجر تفصیل' : 'Manager Detail',
              style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800))),
            GestureDetector(
              onTap: () => setState(() => _isUrdu = !_isUrdu),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5)),
                child: Text(_isUrdu ? 'EN' : 'اردو',
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            ),
            if (!_isLoading && !widget.readOnly && isActive)
              GestureDetector(
                onTap: () async {
                  await Navigator.push(context, MaterialPageRoute(
                    builder: (_) => AddEditManagerScreen(managerId: widget.managerId, isUrdu: _isUrdu)));
                  _load();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: greenAccent, borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: greenAccent.withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 3))]),
                  child: Row(children: [
                    const Icon(Icons.edit_rounded, color: Colors.white, size: 14),
                    const SizedBox(width: 4),
                    Text(_isUrdu ? 'ترمیم' : 'Edit',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    final tabs = _isUrdu
      ? ['پروفائل', 'ملازمین', 'تنخواہ', 'لاگ']
      : ['Profile', 'Employees', 'Salary', 'Activity'];
    return Container(
      color: Colors.white,
      child: TabBar(
        controller: _tabs,
        labelColor: greenAccent,
        unselectedLabelColor: textMuted,
        labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
        unselectedLabelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        indicator: const UnderlineTabIndicator(
          borderSide: BorderSide(color: greenAccent, width: 3),
          insets: EdgeInsets.symmetric(horizontal: 16)),
        tabs: tabs.map((t) => Tab(text: t)).toList(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: greenAccent));
    if (_errorMsg != null) return _errorWidget(_errorMsg!, _load);
    return TabBarView(controller: _tabs, children: [
      _buildProfile(),
      _buildEmployees(),
      _buildSalary(),
      _buildActivity(),
    ]);
  }

  // ── Tab: Profile ─────────────────────────────────────────
  Widget _buildProfile() {
    final isActive   = _manager['is_active'] == 1 || _manager['is_active'] == true;
    final name       = _manager['full_name']?.toString() ?? '';
    final initial    = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final empCount   = _toInt(_manager['employeeCount']);
    final txnCount   = _toInt(_manager['totalTransactions']);
    final txnMonth   = _toInt(_manager['transactionsThisMonth']);
    final salaryPaid = double.tryParse(_manager['totalSalaryPaid']?.toString() ?? '0') ?? 0;

    return RefreshIndicator(
      color: greenAccent,
      onRefresh: _load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(children: [

          // Profile card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4))]),
            child: Column(children: [
              Row(children: [
                Container(width: 64, height: 64,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: isActive
                      ? [greenDark, greenMid]
                      : [Colors.grey.shade400, Colors.grey.shade500]),
                    borderRadius: BorderRadius.circular(20)),
                  child: Center(child: Text(initial,
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white)))),
                const SizedBox(width: 16),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: textDark)),
                  Text(_manager['unique_id'] ?? '',
                    style: const TextStyle(fontSize: 13, color: greenAccent, fontWeight: FontWeight.w700)),
                  Text(_manager['phone']?.toString() ?? '',
                    style: const TextStyle(fontSize: 13, color: textMuted, fontWeight: FontWeight.w600)),
                ])),
                Column(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isActive ? greenAccent.withOpacity(0.12) : const Color(0xFFEF4444).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(20)),
                    child: Text(isActive ? (_isUrdu ? 'فعال' : 'Active') : (_isUrdu ? 'ہٹایا' : 'Removed'),
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800,
                        color: isActive ? greenAccent : const Color(0xFFEF4444)))),
                  const SizedBox(height: 6),
                  Text(_isUrdu ? 'شمولیت' : 'Joined',
                    style: const TextStyle(fontSize: 9, color: textMuted, fontWeight: FontWeight.w600)),
                  Text(_fmtDate(_manager['created_at']?.toString()),
                    style: const TextStyle(fontSize: 10, color: textDark, fontWeight: FontWeight.w700)),
                ]),
              ]),
              const SizedBox(height: 16),

              // Stats row
              Row(children: [
                _statBox('$empCount', _isUrdu ? 'ملازمین' : 'Employees', const Color(0xFF3B82F6)),
                const SizedBox(width: 10),
                _statBox('$txnCount', _isUrdu ? 'کل ٹرانزیکشن' : 'All Txns', const Color(0xFF8B5CF6)),
                const SizedBox(width: 10),
                _statBox('$txnMonth', _isUrdu ? 'اس ماہ' : 'This Month', greenAccent),
              ]),
              const SizedBox(height: 12),

              // Salary banner
              Container(
                width: double.infinity, padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF8B5CF6).withOpacity(0.06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF8B5CF6).withOpacity(0.2), width: 1.5)),
                child: Row(children: [
                  Container(width: 40, height: 40,
                    decoration: BoxDecoration(color: const Color(0xFF8B5CF6).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12)),
                    child: const Center(child: Icon(Icons.payments_rounded, color: Color(0xFF8B5CF6), size: 20))),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_isUrdu ? 'ماہانہ تنخواہ' : 'Monthly Salary',
                      style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
                    Text(_currentSalary != null ? _fmt(_currentSalary!['monthly_amount']) : (_isUrdu ? 'مقرر نہیں' : 'Not Set'),
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF8B5CF6))),
                    Text('${_isUrdu ? "کل ادا" : "Total Paid"}: ${_fmt(salaryPaid)}',
                      style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
                  ])),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 16),

          // Action buttons — only for active managers
          if (!widget.readOnly && ((_manager['is_active'] == 1) || (_manager['is_active'] == true))) ...[
            Row(children: [
              Expanded(child: _actionBtn(Icons.payments_rounded, _isUrdu ? 'تنخواہ' : 'Salary',
                const Color(0xFF8B5CF6), _manageSalary)),
              const SizedBox(width: 10),
              Expanded(child: _actionBtn(Icons.edit_rounded, _isUrdu ? 'ترمیم' : 'Edit',
                greenAccent, () async {
                  await Navigator.push(context, MaterialPageRoute(
                    builder: (_) => AddEditManagerScreen(managerId: widget.managerId, isUrdu: _isUrdu)));
                  _load();
                })),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _actionBtn(Icons.pause_circle_rounded, _isUrdu ? 'غیر فعال' : 'Deactivate',
                const Color(0xFFF59E0B), _deactivateManager)),
              const SizedBox(width: 10),
              Expanded(child: _actionBtn(Icons.remove_circle_rounded, _isUrdu ? 'ہٹائیں' : 'Remove',
                const Color(0xFFEF4444), _removeManager)),
            ]),
          ],
        ]),
      ),
    );
  }

  Widget _statBox(String val, String label, Color color) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.2), width: 1.5)),
      child: Column(children: [
        Text(val, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color)),
        Text(label, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: color.withOpacity(0.8)),
          textAlign: TextAlign.center),
      ]),
    ),
  );

  Widget _actionBtn(IconData icon, String label, Color color, VoidCallback onTap) =>
    GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.25), width: 1.5)),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color)),
        ]),
      ),
    );

  // ── Tab: Employees ───────────────────────────────────────
  Widget _buildEmployees() {
    if (_employees.isEmpty) return _emptyWidget(Icons.badge_rounded,
      _isUrdu ? 'کوئی ملازم نہیں' : 'No employees yet');
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _employees.length,
      itemBuilder: (_, i) {
        final e = _employees[i];
        final isActive = e['is_active'] == 1 || e['is_active'] == true;
        final name     = e['full_name']?.toString() ?? '';
        final initial  = name.isNotEmpty ? name[0].toUpperCase() : '?';
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isActive ? Colors.transparent : const Color(0xFFEF4444).withOpacity(0.2), width: 1.5),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)]),
          child: Row(children: [
            Container(width: 46, height: 46,
              decoration: BoxDecoration(
                color: isActive ? const Color(0xFF3B82F6).withOpacity(0.1) : Colors.grey.withOpacity(0.08),
                borderRadius: BorderRadius.circular(14)),
              child: Center(child: Text(initial, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900,
                color: isActive ? const Color(0xFF3B82F6) : Colors.grey)))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(child: Text(name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark),
                  overflow: TextOverflow.ellipsis)),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: isActive ? const Color(0xFF3B82F6).withOpacity(0.1) : Colors.red.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10)),
                  child: Text(isActive ? (_isUrdu ? 'فعال' : 'Active') : (_isUrdu ? 'غیر فعال' : 'Inactive'),
                    style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800,
                      color: isActive ? const Color(0xFF3B82F6) : Colors.red))),
              ]),
              Text(e['unique_id'] ?? '', style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w700)),
              Text(e['phone']?.toString() ?? '', style: const TextStyle(fontSize: 11, color: textMuted)),
            ])),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              if (e['currentSalary'] != null)
                Text(_fmt(e['currentSalary']),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Color(0xFF8B5CF6))),
              Text(_isUrdu ? 'تنخواہ' : 'salary',
                style: const TextStyle(fontSize: 9, color: textMuted, fontWeight: FontWeight.w600)),
            ]),
          ]),
        );
      },
    );
  }

  // ── Tab: Salary ──────────────────────────────────────────
  Widget _buildSalary() {
    return Column(children: [
      if (!widget.readOnly && (_manager['is_active'] == 1 || _manager['is_active'] == true))
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: GestureDetector(
            onTap: _manageSalary,
            child: Container(
              width: double.infinity, padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: const Color(0xFF8B5CF6), borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: const Color(0xFF8B5CF6).withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 4))]),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.add_rounded, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Text(_isUrdu ? 'تنخواہ درج کریں' : 'Record Salary Payment',
                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800)),
              ]),
            ),
          ),
        ),
      Expanded(
        child: _salaryHistory.isEmpty
          ? _emptyWidget(Icons.payments_rounded, _isUrdu ? 'کوئی تنخواہ ریکارڈ نہیں' : 'No salary records yet')
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _salaryHistory.length,
              itemBuilder: (_, i) {
                final p = _salaryHistory[i];
                final type  = p['type']?.toString() ?? 'salary';
                final color = _typeColor(type);
                final isDeduction = type == 'deduction';
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: color.withOpacity(0.15), width: 1.5),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)]),
                  child: Row(children: [
                    Container(width: 44, height: 44,
                      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(13)),
                      child: Center(child: Icon(isDeduction ? Icons.remove_circle_rounded : Icons.check_circle_rounded,
                        color: color, size: 22))),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                        child: Text(type[0].toUpperCase() + type.substring(1),
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color))),
                      const SizedBox(height: 3),
                      Text(_fmtDate(p['paid_at']?.toString()),
                        style: const TextStyle(fontSize: 12, color: textMuted, fontWeight: FontWeight.w600)),
                      if ((p['paidByName']?.toString() ?? '').isNotEmpty)
                        Text('${_isUrdu ? "ادا کیا" : "By"}: ${p['paidByName']}',
                          style: const TextStyle(fontSize: 11, color: textMuted)),
                      if ((p['notes']?.toString() ?? '').isNotEmpty)
                        Text(p['notes'].toString(),
                          style: const TextStyle(fontSize: 11, color: textMuted, fontStyle: FontStyle.italic)),
                    ])),
                    Text('${isDeduction ? '-' : '+'}${_fmt(p['amount'])}',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: color)),
                  ]),
                );
              },
            ),
      ),
    ]);
  }

  Color _typeColor(String? t) {
    switch (t) {
      case 'salary':    return greenAccent;
      case 'advance':   return const Color(0xFF3B82F6);
      case 'bonus':     return const Color(0xFF8B5CF6);
      case 'deduction': return const Color(0xFFEF4444);
      default:          return textMuted;
    }
  }

  // ── Tab: Activity Log ─────────────────────────────────────
  Widget _buildActivity() {
    if (_activityLog.isEmpty) return _emptyWidget(Icons.history_rounded,
      _isUrdu ? 'کوئی سرگرمی نہیں' : 'No activity recorded yet');
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _activityLog.length,
      itemBuilder: (_, i) {
        final a           = _activityLog[i];
        final actionType  = a['action_type']?.toString() ?? '';
        final description = a['description']?.toString() ?? actionType;
        final timeStr     = a['performed_at']?.toString();
        final beforeVal   = a['before_value']?.toString();
        final afterVal    = a['after_value']?.toString();

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)]),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 40, height: 40,
              decoration: BoxDecoration(color: greenAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
              child: const Center(child: Icon(Icons.history_rounded, color: greenAccent, size: 18))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(description, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textDark)),
              const SizedBox(height: 3),
              Text(_relativeTime(timeStr),
                style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w500)),
              if (beforeVal != null && afterVal != null) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: cream, borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE8EFE9), width: 1)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      const Icon(Icons.undo_rounded, size: 12, color: Color(0xFFEF4444)),
                      const SizedBox(width: 4),
                      Text('${_isUrdu ? "پہلے" : "Before"}: $beforeVal',
                        style: const TextStyle(fontSize: 11, color: Color(0xFFEF4444), fontWeight: FontWeight.w600)),
                    ]),
                    const SizedBox(height: 3),
                    Row(children: [
                      const Icon(Icons.redo_rounded, size: 12, color: greenAccent),
                      const SizedBox(width: 4),
                      Text('${_isUrdu ? "بعد" : "After"}: $afterVal',
                        style: const TextStyle(fontSize: 11, color: greenAccent, fontWeight: FontWeight.w600)),
                    ]),
                  ]),
                ),
              ],
            ])),
          ]),
        );
      },
    );
  }

  int _toInt(dynamic v) => v == null ? 0 : int.tryParse(v.toString()) ?? 0;
}

// ═══════════════════════════════════════════════════════════════
// SCREEN 0C — ADD / EDIT MANAGER  (Owner)
// ═══════════════════════════════════════════════════════════════
class AddEditManagerScreen extends StatefulWidget {
  final int? managerId;   // null = Add new
  final bool isUrdu;
  const AddEditManagerScreen({super.key, this.managerId, this.isUrdu = false});
  @override
  State<AddEditManagerScreen> createState() => _AddEditManagerScreenState();
}

class _AddEditManagerScreenState extends State<AddEditManagerScreen> {
  bool _isUrdu   = false;
  bool _isLoading = false;
  bool _loadingData = false;
  bool _obscurePass  = true;
  bool get _isEdit => widget.managerId != null;

  final _nameCtrl   = TextEditingController();
  final _phoneCtrl  = TextEditingController();
  final _passCtrl   = TextEditingController();
  final _salaryCtrl = TextEditingController();

  String? _nameError;
  String? _phoneError;
  String? _passError;

  @override
  void initState() {
    super.initState();
    _isUrdu = widget.isUrdu;
    if (_isEdit) _loadExisting();
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _phoneCtrl.dispose();
    _passCtrl.dispose(); _salaryCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadExisting() async {
    setState(() => _loadingData = true);
    try {
      final res = await ApiService.getManagerDetail(widget.managerId!);
      if (res['success'] == true) {
        final m = res['data']['manager'] as Map<String, dynamic>;
        _nameCtrl.text   = m['full_name']?.toString() ?? '';
        _phoneCtrl.text  = m['phone']?.toString() ?? '';
        final salary     = res['data']['currentSalary'];
        if (salary != null) _salaryCtrl.text = salary['monthly_amount']?.toString() ?? '';
      }
    } catch (_) {}
    setState(() => _loadingData = false);
  }

  bool _validate() {
    bool ok = true;
    setState(() {
      _nameError  = _nameCtrl.text.trim().isEmpty  ? (_isUrdu ? 'نام درج کریں' : 'Enter name') : null;
      _phoneError = _phoneCtrl.text.trim().isEmpty ? (_isUrdu ? 'فون درج کریں' : 'Enter phone') : null;
      _passError  = (!_isEdit && _passCtrl.text.trim().isEmpty)
        ? (_isUrdu ? 'پاس ورڈ درج کریں' : 'Enter password') : null;
      if (_nameError != null || _phoneError != null || _passError != null) ok = false;
    });
    return ok;
  }

  Future<void> _submit() async {
    if (!_validate()) return;
    setState(() => _isLoading = true);
    try {
      final payload = {
        'full_name': _nameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        if (_passCtrl.text.trim().isNotEmpty) 'password': _passCtrl.text.trim(),
        if (_salaryCtrl.text.trim().isNotEmpty) 'salary': double.tryParse(_salaryCtrl.text.trim()),
      };
      final res = _isEdit
        ? await ApiService.updateManager(widget.managerId!, payload)
        : await ApiService.addManager(
            fullName: _nameCtrl.text.trim(),
            phone: _phoneCtrl.text.trim(),
            password: _passCtrl.text.trim(),
            salary: _salaryCtrl.text.trim().isNotEmpty
                ? double.tryParse(_salaryCtrl.text.trim())
                : null,
          );
      if (res['success'] == true) {
        _snack(_isEdit
          ? (_isUrdu ? 'مینیجر اپ ڈیٹ ہو گیا' : 'Manager updated')
          : (_isUrdu ? 'مینیجر شامل ہو گیا' : 'Manager added'), false);
        if (mounted) Navigator.pop(context);
      } else {
        _snack(res['message'] ?? 'Failed', true);
      }
    } catch (e) {
      _snack(_isUrdu ? 'کنکشن ناکام' : 'Connection failed', true);
    }
    setState(() => _isLoading = false);
  }

  void _snack(String msg, bool isError) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? const Color(0xFFEF4444) : greenAccent,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          _buildHeader(),
          Expanded(
            child: _loadingData
              ? const Center(child: CircularProgressIndicator(color: greenAccent))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [
                    _field(
                      ctrl: _nameCtrl,
                      label: _isUrdu ? 'مکمل نام' : 'Full Name',
                      icon: Icons.person_rounded,
                      error: _nameError,
                      hint: _isUrdu ? 'مینیجر کا نام' : 'Manager\'s full name',
                    ),
                    const SizedBox(height: 14),
                    _field(
                      ctrl: _phoneCtrl,
                      label: _isUrdu ? 'فون نمبر' : 'Phone Number',
                      icon: Icons.phone_rounded,
                      error: _phoneError,
                      hint: '03XX-XXXXXXX',
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 14),
                    _passwordField(),
                    const SizedBox(height: 14),
                    _field(
                      ctrl: _salaryCtrl,
                      label: _isUrdu ? 'ماہانہ تنخواہ (اختیاری)' : 'Monthly Salary (optional)',
                      icon: Icons.payments_rounded,
                      hint: 'Rs',
                      keyboardType: TextInputType.number,
                      prefixText: 'Rs ',
                    ),
                    const SizedBox(height: 28),
                    GestureDetector(
                      onTap: _isLoading ? null : _submit,
                      child: Container(
                        width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [greenDark, greenMid]),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [BoxShadow(color: greenDark.withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 5))]),
                        child: Center(
                          child: _isLoading
                            ? const SizedBox(width: 22, height: 22,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                            : Text(
                                _isEdit ? (_isUrdu ? 'تبدیلیاں محفوظ کریں' : 'Save Changes')
                                        : (_isUrdu ? 'مینیجر شامل کریں' : 'Add Manager'),
                                style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ),
                  ]),
                ),
          ),
        ]),
      ),
    );
  }

  Widget _buildHeader() => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [greenDark, greenMid]),
    ),
    child: SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
        child: Row(children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(width: 38, height: 38,
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5)),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(_isEdit ? (_isUrdu ? 'مینیجر ترمیم' : 'Edit Manager')
            : (_isUrdu ? 'نیا مینیجر' : 'Add Manager'),
            style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800))),
          GestureDetector(
            onTap: () => setState(() => _isUrdu = !_isUrdu),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5)),
              child: Text(_isUrdu ? 'EN' : 'اردو',
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ),
        ]),
      ),
    ),
  );

  Widget _field({
    required TextEditingController ctrl,
    required String label,
    required IconData icon,
    String? error,
    String? hint,
    TextInputType keyboardType = TextInputType.text,
    String? prefixText,
  }) =>
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textDark)),
      const SizedBox(height: 6),
      TextField(
        controller: ctrl,
        keyboardType: keyboardType,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textDark),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: textMuted, fontSize: 13),
          prefixText: prefixText,
          prefixIcon: Icon(icon, color: error != null ? const Color(0xFFEF4444) : textMuted, size: 20),
          errorText: error,
          filled: true, fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9), width: 1.5)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9), width: 1.5)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: greenAccent, width: 2)),
          errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.5)),
        ),
      ),
    ]);

  Widget _passwordField() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(_isUrdu ? 'پاس ورڈ${_isEdit ? " (خالی چھوڑیں اگر تبدیل نہ کرنا)" : ""}' : 'Password${_isEdit ? " (leave blank to keep unchanged)" : ""}',
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textDark)),
    const SizedBox(height: 6),
    TextField(
      controller: _passCtrl,
      obscureText: _obscurePass,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textDark),
      decoration: InputDecoration(
        hintText: _isUrdu ? 'پاس ورڈ' : 'Password',
        hintStyle: const TextStyle(color: textMuted, fontSize: 13),
        prefixIcon: Icon(Icons.lock_rounded, color: _passError != null ? const Color(0xFFEF4444) : textMuted, size: 20),
        suffixIcon: GestureDetector(
          onTap: () => setState(() => _obscurePass = !_obscurePass),
          child: Icon(_obscurePass ? Icons.visibility_off_rounded : Icons.visibility_rounded,
            color: textMuted, size: 18)),
        errorText: _passError,
        filled: true, fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9), width: 1.5)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9), width: 1.5)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: greenAccent, width: 2)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.5)),
      ),
    ),
  ]);
}

// ═══════════════════════════════════════════════════════════════
// SCREEN 1 — CUSTOMER LIST  (Owner)
// ═══════════════════════════════════════════════════════════════
class CustomerListScreen extends StatefulWidget {
  const CustomerListScreen({super.key});
  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen> {
  bool   _isUrdu   = false;
  bool   _isLoading = true;
  String? _errorMsg;
  List<Map<String, dynamic>> _customers = [];
  List<Map<String, dynamic>> _filtered  = [];
  String _activeFilter = 'All';
  final TextEditingController _searchCtrl = TextEditingController();

  final List<String> _filters = ['All', 'Overdue', 'Clear'];

  @override
  void initState() {
    super.initState();
    _load();
    _searchCtrl.addListener(_onSearch);
  }

  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { _isLoading = true; _errorMsg = null; });
    try {
      final res = await ApiService.getCustomers(
        search: _searchCtrl.text.trim().isNotEmpty ? _searchCtrl.text.trim() : null,
        filter: _activeFilter == 'All' ? null : _activeFilter,
      );
      if (res['success'] == true) {
        final list = List<Map<String, dynamic>>.from(res['data'] ?? []);
        setState(() { _customers = list; _filtered = list; _isLoading = false; });
      } else {
        setState(() { _errorMsg = res['message'] ?? 'Failed'; _isLoading = false; });
      }
    } catch (e) {
      setState(() { _errorMsg = 'Connection failed.'; _isLoading = false; });
    }
  }

  void _onSearch() => _load();

  String _fmt(dynamic v) {
    final d = double.tryParse(v?.toString() ?? '0') ?? 0;
    if (d == 0) return 'Rs 0';
    final s = d.toStringAsFixed(0);
    final buf = StringBuffer();
    int start = s.length % 3;
    if (start > 0) buf.write(s.substring(0, start));
    for (int i = start; i < s.length; i += 3) {
      if (buf.isNotEmpty) buf.write(',');
      buf.write(s.substring(i, i + 3));
    }
    return 'Rs $buf';
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          _buildHeader(),
          _buildFilters(),
          _buildSearch(),
          Expanded(child: _buildBody()),
        ]),
      ),
    );
  }

  Widget _buildHeader() => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [greenDark, greenMid]),
    ),
    child: SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
        child: Row(children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(width: 38, height: 38,
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5)),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_isUrdu ? 'گاہکوں کی فہرست' : 'Customer List',
              style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
            Text('${_filtered.length} ${_isUrdu ? "گاہک" : "customers"}',
              style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 11, fontWeight: FontWeight.w600)),
          ])),
          GestureDetector(
            onTap: () => setState(() => _isUrdu = !_isUrdu),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5)),
              child: Text(_isUrdu ? 'EN' : 'اردو',
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ),
        ]),
      ),
    ),
  );

  Widget _buildFilters() => Container(
    color: Colors.white,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    child: Row(children: _filters.map((f) {
      final sel = _activeFilter == f;
      Color col = f == 'Overdue' ? const Color(0xFFEF4444) : f == 'Clear' ? greenAccent : textMuted;
      return GestureDetector(
        onTap: () { setState(() => _activeFilter = f); _load(); },
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: sel ? col : col.withOpacity(0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: sel ? Colors.transparent : col.withOpacity(0.3), width: 1.5),
          ),
          child: Text(
            _isUrdu ? (f == 'All' ? 'سب' : f == 'Overdue' ? 'میعاد گزرہ' : 'صاف') : f,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: sel ? Colors.white : col),
          ),
        ),
      );
    }).toList()),
  );

  Widget _buildSearch() => Container(
    color: Colors.white,
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
    child: TextField(
      controller: _searchCtrl,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textDark),
      decoration: InputDecoration(
        hintText: _isUrdu ? 'نام، آئی ڈی یا فون سے تلاش...' : 'Search by name, ID or phone...',
        hintStyle: const TextStyle(color: textMuted, fontSize: 13),
        prefixIcon: const Icon(Icons.search_rounded, color: textMuted, size: 20),
        suffixIcon: _searchCtrl.text.isNotEmpty
          ? GestureDetector(onTap: () { _searchCtrl.clear(); _load(); },
              child: const Icon(Icons.close_rounded, color: textMuted, size: 18))
          : null,
        filled: true, fillColor: cream,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9), width: 1.5)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9), width: 1.5)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: greenAccent, width: 2)),
      ),
    ),
  );

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: greenAccent));
    if (_errorMsg != null) return _errorWidget(_errorMsg!, _load);
    if (_filtered.isEmpty) return _emptyWidget(Icons.people_rounded, _isUrdu ? 'کوئی گاہک نہیں ملا' : 'No customers found');
    return RefreshIndicator(
      color: greenAccent,
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: _filtered.length,
        itemBuilder: (_, i) => _customerCard(_filtered[i]),
      ),
    );
  }

  Widget _customerCard(Map<String, dynamic> c) {
    final isOverdue  = c['isOverdue'] == true || c['isOverdue'] == 1;
    final isActive   = c['is_active'] == true || c['is_active'] == 1;
    final name       = c['full_name']?.toString() ?? '';
    final initial    = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final balance    = double.tryParse(c['outstandingBalance']?.toString() ?? '0') ?? 0;
    final hasBalance = balance > 0;

    return GestureDetector(
      onTap: () async {
        await Navigator.push(context,
          MaterialPageRoute(builder: (_) => CustomerDetailScreen(customerId: c['id'], isUrdu: _isUrdu)));
        _load();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isOverdue ? const Color(0xFFEF4444).withOpacity(0.3) : Colors.transparent, width: 1.5),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 3))],
        ),
        child: Row(children: [
          Container(width: 50, height: 50,
            decoration: BoxDecoration(
              color: isOverdue ? const Color(0xFFEF4444).withOpacity(0.1)
                : isActive ? greenAccent.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
              borderRadius: BorderRadius.circular(15)),
            child: Center(child: Text(initial, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900,
              color: isOverdue ? const Color(0xFFEF4444) : isActive ? greenAccent : Colors.grey)))),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(child: Text(name,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textDark),
                overflow: TextOverflow.ellipsis)),
              const SizedBox(width: 6),
              if (isOverdue)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(color: const Color(0xFFEF4444).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20)),
                  child: Text(_isUrdu ? 'میعاد گزری' : 'Overdue',
                    style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Color(0xFFEF4444)))),
              if (!isOverdue && !isActive)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(color: Colors.grey.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                  child: Text(_isUrdu ? 'غیر فعال' : 'Inactive',
                    style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.grey))),
            ]),
            const SizedBox(height: 2),
            Text(c['unique_id'] ?? '', style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w700)),
            Text(c['phone']?.toString() ?? '', style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
            if ((c['nickname']?.toString() ?? '').isNotEmpty)
              Text('"${c['nickname']}"', style: const TextStyle(fontSize: 11, color: textMuted, fontStyle: FontStyle.italic)),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (hasBalance)
              Text(_fmt(balance),
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900,
                  color: isOverdue ? const Color(0xFFEF4444) : const Color(0xFFF59E0B)))
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: greenAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                child: Text(_isUrdu ? 'صاف' : 'Clear',
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: greenAccent))),
            const SizedBox(height: 4),
            if (hasBalance) Text(_isUrdu ? 'واجب' : 'due',
              style: const TextStyle(fontSize: 10, color: textMuted, fontWeight: FontWeight.w600)),
            const Icon(Icons.chevron_right_rounded, color: textMuted, size: 18),
          ]),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// SCREEN 2 — CUSTOMER DETAIL  (Owner)
// ═══════════════════════════════════════════════════════════════
class CustomerDetailScreen extends StatefulWidget {
  final int customerId;
  final bool isUrdu;
  const CustomerDetailScreen({super.key, required this.customerId, this.isUrdu = false});
  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  bool _isUrdu = false;
  bool _isLoading = true;
  String? _errorMsg;
  Map<String, dynamic> _customer  = {};
  List<Map<String, dynamic>> _purchases = [];
  List<Map<String, dynamic>> _payments  = [];
  List<Map<String, dynamic>> _returns   = [];

  @override
  void initState() {
    super.initState();
    _isUrdu = widget.isUrdu;
    _tabs = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() { _tabs.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { _isLoading = true; _errorMsg = null; });
    try {
      final res = await ApiService.getCustomerDetail(widget.customerId);
      if (res['success'] == true) {
        final d = res['data'] as Map<String, dynamic>;
        setState(() {
          _customer  = Map<String, dynamic>.from(d['customer'] ?? {});
          _purchases = List<Map<String, dynamic>>.from(d['purchases'] ?? []);
          _payments  = List<Map<String, dynamic>>.from(d['payments'] ?? []);
          _returns   = List<Map<String, dynamic>>.from(d['returns'] ?? []);
          _isLoading = false;
        });
      } else {
        setState(() { _errorMsg = res['message'] ?? 'Failed'; _isLoading = false; });
      }
    } catch (e) {
      setState(() { _errorMsg = 'Connection failed.'; _isLoading = false; });
    }
  }

  Future<void> _recordPayment() async {
    final amtCtrl   = TextEditingController();
    final notesCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_isUrdu ? 'ادائیگی درج کریں' : 'Record Payment'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: amtCtrl, keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: _isUrdu ? 'رقم' : 'Amount',
              prefixText: 'Rs ',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
          const SizedBox(height: 12),
          TextField(controller: notesCtrl,
            decoration: InputDecoration(
              labelText: _isUrdu ? 'نوٹ (اختیاری)' : 'Notes (optional)',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
            child: Text(_isUrdu ? 'منسوخ' : 'Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white),
            child: Text(_isUrdu ? 'درج کریں' : 'Record')),
        ],
      ),
    );
    if (confirmed == true) {
      final amount = double.tryParse(amtCtrl.text.trim());
      if (amount == null || amount <= 0) return;
      final res = await ApiService.recordCustomerPayment(
        customerId: widget.customerId, amount: amount,
        notes: notesCtrl.text.trim().isNotEmpty ? notesCtrl.text.trim() : null);
      if (res['success'] == true) {
        _snack(_isUrdu ? 'ادائیگی درج ہو گئی' : 'Payment recorded', false);
        _load();
      } else {
        _snack(res['message'] ?? 'Failed', true);
      }
    }
  }

  Future<void> _toggleActive() async {
    final res = await ApiService.toggleCustomerActive(widget.customerId);
    if (res['success'] == true) _load();
    else _snack(res['message'] ?? 'Failed', true);
  }

  void _snack(String msg, bool isError) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? const Color(0xFFEF4444) : greenAccent,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  String _fmt(dynamic v) {
    final d = double.tryParse(v?.toString() ?? '0') ?? 0;
    final s = d.toStringAsFixed(0);
    final buf = StringBuffer();
    int start = s.length % 3;
    if (start > 0) buf.write(s.substring(0, start));
    for (int i = start; i < s.length; i += 3) { if (buf.isNotEmpty) buf.write(','); buf.write(s.substring(i, i + 3)); }
    return 'Rs $buf';
  }

  String _fmtDate(String? d) {
    if (d == null) return 'N/A';
    try {
      final dt = DateTime.parse(d).toLocal();
      const mo = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${dt.day} ${mo[dt.month - 1]} ${dt.year}';
    } catch (_) { return d; }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [_buildHeader(), if (!_isLoading) _buildTabBar(), Expanded(child: _buildBody())]),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [greenDark, greenMid]),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
          child: Row(children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(width: 38, height: 38,
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5)),
                child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(_isUrdu ? 'گاہک کی تفصیل' : 'Customer Detail',
              style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800))),
            GestureDetector(
              onTap: () => setState(() => _isUrdu = !_isUrdu),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5)),
                child: Text(_isUrdu ? 'EN' : 'اردو',
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            ),
            if (!_isLoading && _customer.isNotEmpty)
              GestureDetector(
                onTap: _recordPayment,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: greenAccent, borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: greenAccent.withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 3))]),
                  child: Row(children: [
                    const Icon(Icons.add_rounded, color: Colors.white, size: 16),
                    const SizedBox(width: 4),
                    Text(_isUrdu ? 'ادائیگی' : 'Payment',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    final tabs = _isUrdu
      ? ['پروفائل', 'خریداری', 'ادائیگیاں']
      : ['Profile', 'Purchases', 'Payments'];
    return Container(
      color: Colors.white,
      child: TabBar(
        controller: _tabs,
        labelColor: greenAccent,
        unselectedLabelColor: textMuted,
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
        unselectedLabelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        indicator: const UnderlineTabIndicator(
          borderSide: BorderSide(color: greenAccent, width: 3),
          insets: EdgeInsets.symmetric(horizontal: 16)),
        tabs: tabs.map((t) => Tab(text: t)).toList(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: greenAccent));
    if (_errorMsg != null) return _errorWidget(_errorMsg!, _load);
    return TabBarView(controller: _tabs, children: [
      _buildProfile(),
      _buildPurchases(),
      _buildPayments(),
    ]);
  }

  Widget _buildProfile() {
    final isActive  = _customer['is_active'] == 1 || _customer['is_active'] == true;
    final isOverdue = _customer['isOverdue'] == true || _customer['isOverdue'] == 1;
    final name      = _customer['full_name']?.toString() ?? '';
    final initial   = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final balance   = double.tryParse(_customer['outstandingBalance']?.toString() ?? '0') ?? 0;

    return RefreshIndicator(
      color: greenAccent,
      onRefresh: _load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4))]),
            child: Column(children: [
              Row(children: [
                Container(width: 64, height: 64,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      isOverdue ? const Color(0xFFEF4444) : greenDark,
                      isOverdue ? const Color(0xFFDC2626) : greenMid,
                    ]),
                    borderRadius: BorderRadius.circular(20)),
                  child: Center(child: Text(initial,
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white)))),
                const SizedBox(width: 16),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: textDark)),
                  Text(_customer['unique_id'] ?? '',
                    style: const TextStyle(fontSize: 13, color: greenAccent, fontWeight: FontWeight.w700)),
                  Text(_customer['phone']?.toString() ?? '',
                    style: const TextStyle(fontSize: 13, color: textMuted, fontWeight: FontWeight.w600)),
                  if ((_customer['nickname']?.toString() ?? '').isNotEmpty)
                    Text('"${_customer['nickname']}"',
                      style: const TextStyle(fontSize: 12, color: textMuted, fontStyle: FontStyle.italic)),
                ])),
                Column(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isActive ? greenAccent.withOpacity(0.12) : Colors.red.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(20)),
                    child: Text(isActive ? (_isUrdu ? 'فعال' : 'Active') : (_isUrdu ? 'غیر فعال' : 'Inactive'),
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800,
                        color: isActive ? greenAccent : Colors.red))),
                  const SizedBox(height: 4),
                  Text(_isUrdu ? 'شمولیت' : 'Joined',
                    style: const TextStyle(fontSize: 9, color: textMuted, fontWeight: FontWeight.w600)),
                  Text(_fmtDate(_customer['created_at']?.toString()),
                    style: const TextStyle(fontSize: 10, color: textDark, fontWeight: FontWeight.w700)),
                ]),
              ]),
              const SizedBox(height: 16),
              Container(
                width: double.infinity, padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isOverdue ? const Color(0xFFEF4444).withOpacity(0.08)
                    : balance > 0 ? const Color(0xFFF59E0B).withOpacity(0.08)
                    : greenAccent.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isOverdue ? const Color(0xFFEF4444).withOpacity(0.3)
                      : balance > 0 ? const Color(0xFFF59E0B).withOpacity(0.3)
                      : greenAccent.withOpacity(0.3), width: 1.5)),
                child: Row(children: [
                  Icon(isOverdue ? Icons.warning_amber_rounded
                    : balance > 0 ? Icons.account_balance_wallet_rounded : Icons.check_circle_rounded,
                    color: isOverdue ? const Color(0xFFEF4444)
                      : balance > 0 ? const Color(0xFFF59E0B) : greenAccent, size: 22),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(isOverdue ? (_isUrdu ? 'میعاد گزرچکی ہے' : 'Payment Overdue')
                      : balance > 0 ? (_isUrdu ? 'واجب الادا' : 'Outstanding Balance')
                      : (_isUrdu ? 'کوئی واجب نہیں' : 'No Outstanding Balance'),
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                        color: isOverdue ? const Color(0xFFEF4444) : balance > 0 ? const Color(0xFFF59E0B) : greenAccent)),
                    if (balance > 0)
                      Text(_fmt(balance), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900,
                        color: isOverdue ? const Color(0xFFEF4444) : const Color(0xFFF59E0B))),
                  ])),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)]),
            child: Column(children: [
              _rowItem(_isUrdu ? 'کل خریداری' : 'Total Purchases', '${_customer['totalPurchases'] ?? 0}'),
              _rowItem(_isUrdu ? 'کل خریدا' : 'Total Bought', _fmt(_customer['totalBought'])),
              _rowItem(_isUrdu ? 'کل ادا کیا' : 'Total Paid', _fmt(_customer['totalPaid'])),
              _rowItem(_isUrdu ? 'واجب الادا' : 'Outstanding', _fmt(_customer['outstandingBalance'])),
              if ((_customer['nearestDueDate']?.toString() ?? '').isNotEmpty)
                _rowItem(_isUrdu ? 'قریب ترین تاریخ' : 'Nearest Due', _fmtDate(_customer['nearestDueDate']?.toString())),
            ]),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _bigBtn(Icons.payments_rounded, _isUrdu ? 'ادائیگی' : 'Record Payment', greenAccent, _recordPayment)),
            const SizedBox(width: 12),
            Expanded(child: _bigBtn(
              isActive ? Icons.pause_circle_rounded : Icons.play_circle_rounded,
              isActive ? (_isUrdu ? 'غیر فعال' : 'Deactivate') : (_isUrdu ? 'فعال' : 'Activate'),
              const Color(0xFFF59E0B), _toggleActive)),
          ]),
        ]),
      ),
    );
  }

  Widget _buildPurchases() {
    if (_purchases.isEmpty) return _emptyWidget(Icons.shopping_cart_rounded,
      _isUrdu ? 'کوئی خریداری نہیں' : 'No purchases yet');
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _purchases.length,
      itemBuilder: (_, i) {
        final t = _purchases[i];
        final isPaid   = t['status'] == 'paid';
        final isCredit = t['type'] == 'credit';
        final status   = t['status']?.toString() ?? '';
        Color statusColor = isPaid ? greenAccent : status == 'partial' ? const Color(0xFFF59E0B) : const Color(0xFFEF4444);
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
            border: Border.all(color: statusColor.withOpacity(0.15), width: 1.5),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(t['txn_ref']?.toString() ?? '',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textDark))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                child: Text(status.toUpperCase(),
                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: statusColor))),
            ]),
            const SizedBox(height: 6),
            if ((t['itemsSummary']?.toString() ?? '').isNotEmpty)
              Text(t['itemsSummary'].toString(),
                style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600), maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: isCredit ? const Color(0xFFF59E0B).withOpacity(0.1) : greenAccent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8)),
                  child: Text(isCredit ? (_isUrdu ? 'ادھار' : 'Credit') : (_isUrdu ? 'نقد' : 'Cash'),
                    style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800,
                      color: isCredit ? const Color(0xFFF59E0B) : greenAccent))),
                const SizedBox(width: 8),
                Text(_fmtDate(t['created_at']?.toString()),
                  style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
              ]),
              Text(_fmt(t['total_amount']),
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: textDark)),
            ]),
          ]),
        );
      },
    );
  }

  Widget _buildPayments() {
    if (_payments.isEmpty) return _emptyWidget(Icons.payments_rounded,
      _isUrdu ? 'کوئی ادائیگی نہیں' : 'No payments yet');
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _payments.length,
      itemBuilder: (_, i) {
        final p = _payments[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
            border: Border.all(color: greenAccent.withOpacity(0.15), width: 1.5),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)]),
          child: Row(children: [
            Container(width: 44, height: 44,
              decoration: BoxDecoration(color: greenAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(13)),
              child: const Center(child: Icon(Icons.check_circle_rounded, color: greenAccent, size: 22))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_fmt(p['amount']),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: greenAccent)),
              Text(_fmtDate(p['paid_at']?.toString()),
                style: const TextStyle(fontSize: 12, color: textMuted, fontWeight: FontWeight.w600)),
              if ((p['receivedByName']?.toString() ?? '').isNotEmpty)
                Text('${_isUrdu ? "موصول کیا" : "By"}: ${p['receivedByName']}',
                  style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
            ])),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('${_isUrdu ? "بعد" : "After"}: ${_fmt(p['balance_after'])}',
                style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
            ]),
          ]),
        );
      },
    );
  }

  Widget _rowItem(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: const TextStyle(fontSize: 13, color: textMuted, fontWeight: FontWeight.w600)),
      Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textDark)),
    ]),
  );

  Widget _bigBtn(IconData icon, String label, Color color, VoidCallback onTap) =>
    GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3), width: 1.5)),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color)),
        ]),
      ),
    );
}

// ═══════════════════════════════════════════════════════════════
// SCREEN 3 — EMPLOYEE LIST  (Owner)
// ═══════════════════════════════════════════════════════════════
class EmployeeListScreen extends StatefulWidget {
  const EmployeeListScreen({super.key});
  @override
  State<EmployeeListScreen> createState() => _EmployeeListScreenState();
}

class _EmployeeListScreenState extends State<EmployeeListScreen> {
  bool   _isUrdu    = false;
  bool   _isLoading = true;
  String? _errorMsg;
  List<Map<String, dynamic>> _employees = [];
  List<Map<String, dynamic>> _filtered  = [];
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    _searchCtrl.addListener(_onSearch);
  }

  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { _isLoading = true; _errorMsg = null; });
    try {
      final res = await ApiService.getEmployees();
      if (res['success'] == true) {
        final list = List<Map<String, dynamic>>.from(res['data'] ?? []);
        setState(() { _employees = list; _filtered = list; _isLoading = false; });
        _onSearch();
      } else {
        setState(() { _errorMsg = res['message'] ?? 'Failed'; _isLoading = false; });
      }
    } catch (e) {
      setState(() { _errorMsg = 'Connection failed.'; _isLoading = false; });
    }
  }

  void _onSearch() {
    final q = _searchCtrl.text.toLowerCase();
    setState(() {
      _filtered = q.isEmpty ? _employees : _employees.where((e) =>
        (e['full_name'] ?? '').toString().toLowerCase().contains(q) ||
        (e['unique_id'] ?? '').toString().toLowerCase().contains(q) ||
        (e['phone'] ?? '').toString().contains(q) ||
        (e['managerName'] ?? '').toString().toLowerCase().contains(q)).toList();
    });
  }

  String _fmt(dynamic v) {
    final d = double.tryParse(v?.toString() ?? '0') ?? 0;
    final s = d.toStringAsFixed(0);
    final buf = StringBuffer();
    int start = s.length % 3;
    if (start > 0) buf.write(s.substring(0, start));
    for (int i = start; i < s.length; i += 3) { if (buf.isNotEmpty) buf.write(','); buf.write(s.substring(i, i + 3)); }
    return 'Rs $buf';
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          _buildHeader(),
          _buildSearch(),
          Expanded(child: _buildBody()),
        ]),
      ),
    );
  }

  Widget _buildHeader() => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [greenDark, greenMid]),
    ),
    child: SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
        child: Row(children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(width: 38, height: 38,
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5)),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_isUrdu ? 'ملازمین کی فہرست' : 'Employee List',
              style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
            Text('${_filtered.length} ${_isUrdu ? "ملازمین" : "employees"}',
              style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 11, fontWeight: FontWeight.w600)),
          ])),
          GestureDetector(
            onTap: () => setState(() => _isUrdu = !_isUrdu),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5)),
              child: Text(_isUrdu ? 'EN' : 'اردو',
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ),
        ]),
      ),
    ),
  );

  Widget _buildSearch() => Container(
    color: Colors.white,
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
    child: TextField(
      controller: _searchCtrl,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textDark),
      decoration: InputDecoration(
        hintText: _isUrdu ? 'نام، آئی ڈی یا مینیجر سے تلاش...' : 'Search by name, ID or manager...',
        hintStyle: const TextStyle(color: textMuted, fontSize: 13),
        prefixIcon: const Icon(Icons.search_rounded, color: textMuted, size: 20),
        suffixIcon: _searchCtrl.text.isNotEmpty
          ? GestureDetector(onTap: () { _searchCtrl.clear(); _onSearch(); },
              child: const Icon(Icons.close_rounded, color: textMuted, size: 18))
          : null,
        filled: true, fillColor: cream,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9), width: 1.5)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9), width: 1.5)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: greenAccent, width: 2)),
      ),
    ),
  );

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: greenAccent));
    if (_errorMsg != null) return _errorWidget(_errorMsg!, _load);
    if (_filtered.isEmpty) return _emptyWidget(Icons.badge_rounded, _isUrdu ? 'کوئی ملازم نہیں ملا' : 'No employees found');
    return RefreshIndicator(
      color: greenAccent,
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: _filtered.length,
        itemBuilder: (_, i) => _employeeCard(_filtered[i]),
      ),
    );
  }

  Widget _employeeCard(Map<String, dynamic> e) {
    final isActive = e['is_active'] == true || e['is_active'] == 1;
    final name     = e['full_name']?.toString() ?? '';
    final initial  = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return GestureDetector(
      onTap: () async {
        await Navigator.push(context,
          MaterialPageRoute(builder: (_) => EmployeeDetailScreen(employeeId: e['id'], isUrdu: _isUrdu)));
        _load();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(18),
          border: Border.all(color: isActive ? Colors.transparent : Colors.red.withOpacity(0.2), width: 1.5),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 3))]),
        child: Row(children: [
          Container(width: 50, height: 50,
            decoration: BoxDecoration(
              color: isActive ? const Color(0xFF3B82F6).withOpacity(0.1) : Colors.grey.withOpacity(0.1),
              borderRadius: BorderRadius.circular(15)),
            child: Center(child: Text(initial, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900,
              color: isActive ? const Color(0xFF3B82F6) : Colors.grey)))),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(child: Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textDark),
                overflow: TextOverflow.ellipsis)),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: isActive ? const Color(0xFF3B82F6).withOpacity(0.1) : Colors.red.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(20)),
                child: Text(isActive ? (_isUrdu ? 'فعال' : 'Active') : (_isUrdu ? 'غیر فعال' : 'Inactive'),
                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800,
                    color: isActive ? const Color(0xFF3B82F6) : Colors.red))),
            ]),
            const SizedBox(height: 2),
            Text(e['unique_id'] ?? '', style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w700)),
            Text(e['phone']?.toString() ?? '', style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
            if ((e['managerName']?.toString() ?? '').isNotEmpty)
              Row(children: [
                const Icon(Icons.manage_accounts_rounded, size: 11, color: textMuted),
                const SizedBox(width: 3),
                Text(e['managerName'].toString(),
                  style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
              ]),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (e['currentSalary'] != null)
              Text(_fmt(e['currentSalary']),
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF8B5CF6))),
            Text(_isUrdu ? 'تنخواہ' : 'salary',
              style: const TextStyle(fontSize: 9, color: textMuted, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            const Icon(Icons.chevron_right_rounded, color: textMuted, size: 18),
          ]),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// SCREEN 4 — EMPLOYEE DETAIL  (Owner — read-only view)
// ═══════════════════════════════════════════════════════════════
class EmployeeDetailScreen extends StatefulWidget {
  final int employeeId;
  final bool isUrdu;
  const EmployeeDetailScreen({super.key, required this.employeeId, this.isUrdu = false});
  @override
  State<EmployeeDetailScreen> createState() => _EmployeeDetailScreenState();
}

class _EmployeeDetailScreenState extends State<EmployeeDetailScreen> {
  bool _isUrdu = false;
  bool _isLoading = true;
  String? _errorMsg;
  Map<String, dynamic> _employee = {};
  List<Map<String, dynamic>> _salaryHistory = [];
  Map<String, dynamic>? _currentSalary;

  @override
  void initState() {
    super.initState();
    _isUrdu = widget.isUrdu;
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _errorMsg = null; });
    try {
      final res = await ApiService.getEmployeeDetail(widget.employeeId);
      if (res['success'] == true) {
        final d = res['data'] as Map<String, dynamic>;
        setState(() {
          _employee      = Map<String, dynamic>.from(d['employee'] ?? {});
          _salaryHistory = List<Map<String, dynamic>>.from(d['salaryHistory'] ?? []);
          _currentSalary = d['currentSalary'] != null ? Map<String, dynamic>.from(d['currentSalary']) : null;
          _isLoading = false;
        });
      } else {
        setState(() { _errorMsg = res['message'] ?? 'Failed'; _isLoading = false; });
      }
    } catch (e) {
      setState(() { _errorMsg = 'Connection failed.'; _isLoading = false; });
    }
  }

  String _fmt(dynamic v) {
    final d = double.tryParse(v?.toString() ?? '0') ?? 0;
    final s = d.toStringAsFixed(0);
    final buf = StringBuffer();
    int start = s.length % 3;
    if (start > 0) buf.write(s.substring(0, start));
    for (int i = start; i < s.length; i += 3) { if (buf.isNotEmpty) buf.write(','); buf.write(s.substring(i, i + 3)); }
    return 'Rs $buf';
  }

  String _fmtDate(String? d) {
    if (d == null) return 'N/A';
    try {
      final dt = DateTime.parse(d).toLocal();
      const mo = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${dt.day} ${mo[dt.month - 1]} ${dt.year}';
    } catch (_) { return d; }
  }

  Color _typeColor(String? t) {
    switch (t) {
      case 'salary':    return greenAccent;
      case 'advance':   return const Color(0xFF3B82F6);
      case 'bonus':     return const Color(0xFF8B5CF6);
      case 'deduction': return const Color(0xFFEF4444);
      default:          return textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [_buildHeader(), Expanded(child: _buildBody())]),
      ),
    );
  }

  Widget _buildHeader() => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [greenDark, greenMid]),
    ),
    child: SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
        child: Row(children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(width: 38, height: 38,
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5)),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(_isUrdu ? 'ملازم کی تفصیل' : 'Employee Detail',
            style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800))),
          GestureDetector(
            onTap: () => setState(() => _isUrdu = !_isUrdu),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5)),
              child: Text(_isUrdu ? 'EN' : 'اردو',
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ),
        ]),
      ),
    ),
  );

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: greenAccent));
    if (_errorMsg != null) return _errorWidget(_errorMsg!, _load);

    final isActive = _employee['is_active'] == 1 || _employee['is_active'] == true;
    final name     = _employee['full_name']?.toString() ?? '';
    final initial  = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return RefreshIndicator(
      color: greenAccent,
      onRefresh: _load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4))]),
            child: Column(children: [
              Row(children: [
                Container(width: 64, height: 64,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF1D4ED8), Color(0xFF3B82F6)]),
                    borderRadius: BorderRadius.circular(20)),
                  child: Center(child: Text(initial,
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white)))),
                const SizedBox(width: 16),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: textDark)),
                  Text(_employee['unique_id'] ?? '',
                    style: const TextStyle(fontSize: 13, color: Color(0xFF3B82F6), fontWeight: FontWeight.w700)),
                  Text(_employee['phone']?.toString() ?? '',
                    style: const TextStyle(fontSize: 13, color: textMuted, fontWeight: FontWeight.w600)),
                  if ((_employee['managerName']?.toString() ?? '').isNotEmpty)
                    Row(children: [
                      const Icon(Icons.manage_accounts_rounded, size: 13, color: greenAccent),
                      const SizedBox(width: 4),
                      Text(_employee['managerName'].toString(),
                        style: const TextStyle(fontSize: 12, color: greenAccent, fontWeight: FontWeight.w700)),
                    ]),
                ])),
                Column(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isActive ? const Color(0xFF3B82F6).withOpacity(0.1) : Colors.red.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(20)),
                    child: Text(isActive ? (_isUrdu ? 'فعال' : 'Active') : (_isUrdu ? 'غیر فعال' : 'Inactive'),
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800,
                        color: isActive ? const Color(0xFF3B82F6) : Colors.red))),
                  const SizedBox(height: 6),
                  Text(_isUrdu ? 'شمولیت' : 'Joined',
                    style: const TextStyle(fontSize: 9, color: textMuted, fontWeight: FontWeight.w600)),
                  Text(_fmtDate(_employee['created_at']?.toString()),
                    style: const TextStyle(fontSize: 10, color: textDark, fontWeight: FontWeight.w700)),
                ]),
              ]),
              const SizedBox(height: 16),
              Container(
                width: double.infinity, padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF8B5CF6).withOpacity(0.06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF8B5CF6).withOpacity(0.2), width: 1.5)),
                child: Row(children: [
                  Container(width: 40, height: 40,
                    decoration: BoxDecoration(color: const Color(0xFF8B5CF6).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12)),
                    child: const Center(child: Icon(Icons.payments_rounded, color: Color(0xFF8B5CF6), size: 20))),
                  const SizedBox(width: 12),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_isUrdu ? 'ماہانہ تنخواہ' : 'Monthly Salary',
                      style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
                    Text(_currentSalary != null ? _fmt(_currentSalary!['monthly_amount']) : (_isUrdu ? 'مقرر نہیں' : 'Not Set'),
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF8B5CF6))),
                  ]),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          if (_salaryHistory.isNotEmpty) ...[
            Text(_isUrdu ? 'تنخواہ کی تاریخ' : 'Salary History',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textDark)),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)]),
              child: Column(
                children: _salaryHistory.take(15).toList().asMap().entries.map((entry) {
                  final i = entry.key; final p = entry.value;
                  final type  = p['type']?.toString() ?? 'salary';
                  final color = _typeColor(type);
                  final isDeduction = type == 'deduction';
                  return Column(children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Row(children: [
                        Container(width: 40, height: 40,
                          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                          child: Center(child: Icon(isDeduction ? Icons.remove_circle_rounded : Icons.check_circle_rounded,
                            color: color, size: 20))),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                            child: Text(type[0].toUpperCase() + type.substring(1),
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color))),
                          const SizedBox(height: 3),
                          Text(_fmtDate(p['paid_at']?.toString()),
                            style: const TextStyle(fontSize: 12, color: textMuted, fontWeight: FontWeight.w600)),
                          if ((p['paidByName']?.toString() ?? '').isNotEmpty)
                            Text('${_isUrdu ? "ادا کیا" : "By"}: ${p['paidByName']}',
                              style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
                        ])),
                        Text('${isDeduction ? '-' : '+'}${_fmt(p['amount'])}',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: color)),
                      ]),
                    ),
                    if (i < (_salaryHistory.length > 15 ? 14 : _salaryHistory.length - 1))
                      const Divider(height: 1, color: Color(0xFFE8EFE9), indent: 66, endIndent: 14),
                  ]);
                }).toList(),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// SCREEN 5 — OFF-APP CREDIT LIST  (Owner)
// ═══════════════════════════════════════════════════════════════
class OffAppCreditListScreen extends StatefulWidget {
  const OffAppCreditListScreen({super.key});
  @override
  State<OffAppCreditListScreen> createState() => _OffAppCreditListScreenState();
}

class _OffAppCreditListScreenState extends State<OffAppCreditListScreen> {
  bool   _isUrdu    = false;
  bool   _isLoading = true;
  String? _errorMsg;
  List<Map<String, dynamic>> _all      = [];
  List<Map<String, dynamic>> _filtered = [];
  String _activeFilter = 'All';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    _searchCtrl.addListener(_onSearch);
  }

  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { _isLoading = true; _errorMsg = null; });
    try {
      final res = await ApiService.getOffAppCustomers();
      if (res['success'] == true) {
        final list = List<Map<String, dynamic>>.from(res['data'] ?? []);
        setState(() { _all = list; _isLoading = false; });
        _onSearch();
      } else {
        setState(() { _errorMsg = res['message'] ?? 'Failed'; _isLoading = false; });
      }
    } catch (e) {
      setState(() { _errorMsg = 'Connection failed.'; _isLoading = false; });
    }
  }

  void _onSearch() {
    final q = _searchCtrl.text.toLowerCase();
    setState(() {
      var base = _all;
      if (_activeFilter == 'Active')   base = _all.where((c) => c['status'] == 'active').toList();
      if (_activeFilter == 'Settled')  base = _all.where((c) => c['status'] == 'settled').toList();
      _filtered = q.isEmpty ? base : base.where((c) =>
        (c['full_name'] ?? '').toString().toLowerCase().contains(q) ||
        (c['phone'] ?? '').toString().contains(q) ||
        (c['nickname'] ?? '').toString().toLowerCase().contains(q)).toList();
    });
  }

  String _fmt(dynamic v) {
    final d = double.tryParse(v?.toString() ?? '0') ?? 0;
    if (d == 0) return 'Rs 0';
    final s = d.toStringAsFixed(0);
    final buf = StringBuffer();
    int start = s.length % 3;
    if (start > 0) buf.write(s.substring(0, start));
    for (int i = start; i < s.length; i += 3) { if (buf.isNotEmpty) buf.write(','); buf.write(s.substring(i, i + 3)); }
    return 'Rs $buf';
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          _buildHeader(),
          _buildFilters(),
          _buildSearch(),
          Expanded(child: _buildBody()),
        ]),
      ),
    );
  }

  Widget _buildHeader() => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [greenDark, greenMid]),
    ),
    child: SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
        child: Row(children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(width: 38, height: 38,
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5)),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_isUrdu ? 'بغیر ایپ ادھار' : 'Off-App Credit',
              style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
            Text('${_filtered.length} ${_isUrdu ? "ریکارڈز" : "records"}',
              style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 11, fontWeight: FontWeight.w600)),
          ])),
          GestureDetector(
            onTap: () => setState(() => _isUrdu = !_isUrdu),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5)),
              child: Text(_isUrdu ? 'EN' : 'اردو',
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ),
        ]),
      ),
    ),
  );

  Widget _buildFilters() {
    final filters = [
      {'key': 'All',     'en': 'All',     'ur': 'سب'},
      {'key': 'Active',  'en': 'Active',  'ur': 'فعال'},
      {'key': 'Settled', 'en': 'Settled', 'ur': 'ادا'},
    ];
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(children: filters.map((f) {
        final sel = _activeFilter == f['key'];
        const col = Color(0xFFEF4444);
        Color btnColor = f['key'] == 'Settled' ? greenAccent : f['key'] == 'Active' ? col : textMuted;
        return GestureDetector(
          onTap: () { setState(() => _activeFilter = f['key']!); _onSearch(); },
          child: Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: sel ? btnColor : btnColor.withOpacity(0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: sel ? Colors.transparent : btnColor.withOpacity(0.3), width: 1.5)),
            child: Text(_isUrdu ? (f['ur'] ?? '') : (f['en'] ?? ''),
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                color: sel ? Colors.white : btnColor)),
          ),
        );
      }).toList()),
    );
  }

  Widget _buildSearch() => Container(
    color: Colors.white,
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
    child: TextField(
      controller: _searchCtrl,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textDark),
      decoration: InputDecoration(
        hintText: _isUrdu ? 'نام یا فون سے تلاش...' : 'Search by name or phone...',
        hintStyle: const TextStyle(color: textMuted, fontSize: 13),
        prefixIcon: const Icon(Icons.search_rounded, color: textMuted, size: 20),
        suffixIcon: _searchCtrl.text.isNotEmpty
          ? GestureDetector(onTap: () { _searchCtrl.clear(); _onSearch(); },
              child: const Icon(Icons.close_rounded, color: textMuted, size: 18))
          : null,
        filled: true, fillColor: cream,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9), width: 1.5)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8EFE9), width: 1.5)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: greenAccent, width: 2)),
      ),
    ),
  );

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: greenAccent));
    if (_errorMsg != null) return _errorWidget(_errorMsg!, _load);
    if (_filtered.isEmpty) return _emptyWidget(Icons.person_off_rounded,
      _isUrdu ? 'کوئی ریکارڈ نہیں' : 'No records found');
    return RefreshIndicator(
      color: greenAccent,
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: _filtered.length,
        itemBuilder: (_, i) => _offAppCard(_filtered[i]),
      ),
    );
  }

  Widget _offAppCard(Map<String, dynamic> c) {
    final isSettled  = c['status'] == 'settled';
    final isLinked   = c['status'] == 'linked';
    final balance    = double.tryParse(c['balance_due']?.toString() ?? '0') ?? 0;
    final name       = c['full_name']?.toString() ?? '';
    final initial    = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final isOverdue  = c['due_date'] != null &&
      DateTime.tryParse(c['due_date'].toString())?.isBefore(DateTime.now()) == true && !isSettled;

    Color accentColor = isSettled ? greenAccent : isOverdue ? const Color(0xFFEF4444) : const Color(0xFFF59E0B);

    return GestureDetector(
      onTap: () async {
        await Navigator.push(context,
          MaterialPageRoute(builder: (_) => OffAppDetailScreen(customerId: c['id'], isUrdu: _isUrdu)));
        _load();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(18),
          border: Border.all(color: isOverdue ? const Color(0xFFEF4444).withOpacity(0.3) : Colors.transparent, width: 1.5),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 3))]),
        child: Row(children: [
          Container(width: 50, height: 50,
            decoration: BoxDecoration(color: accentColor.withOpacity(0.1), borderRadius: BorderRadius.circular(15)),
            child: Center(child: Text(initial,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: accentColor)))),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(child: Text(name,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textDark),
                overflow: TextOverflow.ellipsis)),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                child: Text(
                  isSettled ? (_isUrdu ? 'ادا' : 'Settled')
                    : isLinked ? (_isUrdu ? 'منسلک' : 'Linked')
                    : isOverdue ? (_isUrdu ? 'میعاد گزری' : 'Overdue')
                    : (_isUrdu ? 'فعال' : 'Active'),
                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: accentColor))),
            ]),
            const SizedBox(height: 2),
            if ((c['phone']?.toString() ?? '').isNotEmpty)
              Text(c['phone'].toString(),
                style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
            if ((c['area_reference']?.toString() ?? '').isNotEmpty)
              Row(children: [
                const Icon(Icons.location_on_rounded, size: 11, color: textMuted),
                const SizedBox(width: 2),
                Text(c['area_reference'].toString(),
                  style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
              ]),
            if (c['due_date'] != null)
              Row(children: [
                const Icon(Icons.calendar_today_rounded, size: 11, color: textMuted),
                const SizedBox(width: 2),
                Text(_fmtDate(c['due_date']?.toString()),
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                    color: isOverdue ? const Color(0xFFEF4444) : textMuted)),
              ]),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (!isSettled)
              Text(_fmt(balance),
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: accentColor))
            else
              const Icon(Icons.check_circle_rounded, color: greenAccent, size: 22),
            if (!isSettled) Text(_isUrdu ? 'واجب' : 'due',
              style: const TextStyle(fontSize: 10, color: textMuted, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            const Icon(Icons.chevron_right_rounded, color: textMuted, size: 18),
          ]),
        ]),
      ),
    );
  }

  String _fmtDate(String? d) {
    if (d == null) return 'N/A';
    try {
      final dt = DateTime.parse(d).toLocal();
      const mo = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${dt.day} ${mo[dt.month - 1]} ${dt.year}';
    } catch (_) { return d; }
  }
}

// ═══════════════════════════════════════════════════════════════
// SCREEN 6 — OFF-APP CUSTOMER DETAIL  (Owner)
// ═══════════════════════════════════════════════════════════════
class OffAppDetailScreen extends StatefulWidget {
  final int customerId;
  final bool isUrdu;
  const OffAppDetailScreen({super.key, required this.customerId, this.isUrdu = false});
  @override
  State<OffAppDetailScreen> createState() => _OffAppDetailScreenState();
}

class _OffAppDetailScreenState extends State<OffAppDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  bool _isUrdu = false;
  bool _isLoading = true;
  String? _errorMsg;
  Map<String, dynamic> _customer     = {};
  List<Map<String, dynamic>> _transactions = [];
  List<Map<String, dynamic>> _payments     = [];

  @override
  void initState() {
    super.initState();
    _isUrdu = widget.isUrdu;
    _tabs = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() { _tabs.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { _isLoading = true; _errorMsg = null; });
    try {
      final res = await ApiService.getOffAppDetail(widget.customerId);
      if (res['success'] == true) {
        final d = res['data'] as Map<String, dynamic>;
        setState(() {
          _customer     = Map<String, dynamic>.from(d['customer'] ?? {});
          _transactions = List<Map<String, dynamic>>.from(d['transactions'] ?? []);
          _payments     = List<Map<String, dynamic>>.from(d['payments'] ?? []);
          _isLoading = false;
        });
      } else {
        setState(() { _errorMsg = res['message'] ?? 'Failed'; _isLoading = false; });
      }
    } catch (e) {
      setState(() { _errorMsg = 'Connection failed.'; _isLoading = false; });
    }
  }

  Future<void> _recordPayment() async {
    final amtCtrl   = TextEditingController();
    final notesCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_isUrdu ? 'ادائیگی درج کریں' : 'Record Payment'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: amtCtrl, keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: _isUrdu ? 'رقم' : 'Amount', prefixText: 'Rs ',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
          const SizedBox(height: 12),
          TextField(controller: notesCtrl,
            decoration: InputDecoration(
              labelText: _isUrdu ? 'نوٹ (اختیاری)' : 'Notes (optional)',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
            child: Text(_isUrdu ? 'منسوخ' : 'Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white),
            child: Text(_isUrdu ? 'درج کریں' : 'Record')),
        ],
      ),
    );
    if (confirmed == true) {
      final amount = double.tryParse(amtCtrl.text.trim());
      if (amount == null || amount <= 0) return;
      final res = await ApiService.updateOffAppCustomerOwner(widget.customerId, {'payment': amount});
      if (res['success'] == true) {
        _snack(_isUrdu ? 'ادائیگی درج ہو گئی' : 'Payment recorded', false);
        _load();
      } else {
        _snack(res['message'] ?? 'Failed', true);
      }
    }
  }

  void _snack(String msg, bool isError) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? const Color(0xFFEF4444) : greenAccent,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  String _fmt(dynamic v) {
    final d = double.tryParse(v?.toString() ?? '0') ?? 0;
    final s = d.toStringAsFixed(0);
    final buf = StringBuffer();
    int start = s.length % 3;
    if (start > 0) buf.write(s.substring(0, start));
    for (int i = start; i < s.length; i += 3) { if (buf.isNotEmpty) buf.write(','); buf.write(s.substring(i, i + 3)); }
    return 'Rs $buf';
  }

  String _fmtDate(String? d) {
    if (d == null) return 'N/A';
    try {
      final dt = DateTime.parse(d).toLocal();
      const mo = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${dt.day} ${mo[dt.month - 1]} ${dt.year}';
    } catch (_) { return d; }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          _buildHeader(),
          if (!_isLoading) _buildTabBar(),
          Expanded(child: _buildBody()),
        ]),
      ),
    );
  }

  Widget _buildHeader() => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [greenDark, greenMid]),
    ),
    child: SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
        child: Row(children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(width: 38, height: 38,
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5)),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(_isUrdu ? 'بغیر ایپ گاہک' : 'Off-App Customer',
            style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800))),
          GestureDetector(
            onTap: () => setState(() => _isUrdu = !_isUrdu),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5)),
              child: Text(_isUrdu ? 'EN' : 'اردو',
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ),
          if (!_isLoading)
            GestureDetector(
              onTap: _recordPayment,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: greenAccent, borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: greenAccent.withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 3))]),
                child: Row(children: [
                  const Icon(Icons.add_rounded, color: Colors.white, size: 16),
                  const SizedBox(width: 4),
                  Text(_isUrdu ? 'ادائیگی' : 'Payment',
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
        ]),
      ),
    ),
  );

  Widget _buildTabBar() {
    final tabs = _isUrdu ? ['پروفائل', 'ٹرانزیکشن', 'ادائیگیاں'] : ['Profile', 'Transactions', 'Payments'];
    return Container(
      color: Colors.white,
      child: TabBar(
        controller: _tabs,
        labelColor: greenAccent,
        unselectedLabelColor: textMuted,
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
        unselectedLabelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        indicator: const UnderlineTabIndicator(
          borderSide: BorderSide(color: greenAccent, width: 3), insets: EdgeInsets.symmetric(horizontal: 16)),
        tabs: tabs.map((t) => Tab(text: t)).toList(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: greenAccent));
    if (_errorMsg != null) return _errorWidget(_errorMsg!, _load);
    return TabBarView(controller: _tabs, children: [
      _buildProfile(),
      _buildTransactions(),
      _buildPayments(),
    ]);
  }

  Widget _buildProfile() {
    final isSettled = _customer['status'] == 'settled';
    final balance   = double.tryParse(_customer['balance_due']?.toString() ?? '0') ?? 0;
    final name      = _customer['full_name']?.toString() ?? '';
    final initial   = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return RefreshIndicator(
      color: greenAccent,
      onRefresh: _load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4))]),
            child: Column(children: [
              Row(children: [
                Container(width: 64, height: 64,
                  decoration: BoxDecoration(
                    color: isSettled ? greenAccent.withOpacity(0.15) : const Color(0xFFEF4444).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20)),
                  child: Center(child: Text(initial,
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900,
                      color: isSettled ? greenAccent : const Color(0xFFEF4444))))),
                const SizedBox(width: 16),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: textDark)),
                  if ((_customer['phone']?.toString() ?? '').isNotEmpty)
                    Text(_customer['phone'].toString(),
                      style: const TextStyle(fontSize: 13, color: textMuted, fontWeight: FontWeight.w600)),
                  if ((_customer['area_reference']?.toString() ?? '').isNotEmpty)
                    Row(children: [
                      const Icon(Icons.location_on_rounded, size: 13, color: textMuted),
                      const SizedBox(width: 3),
                      Flexible(child: Text(_customer['area_reference'].toString(),
                        style: const TextStyle(fontSize: 12, color: textMuted, fontWeight: FontWeight.w600))),
                    ]),
                ])),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isSettled ? greenAccent.withOpacity(0.1) : const Color(0xFFEF4444).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(20)),
                  child: Text(isSettled ? (_isUrdu ? 'ادا' : 'Settled') : (_isUrdu ? 'فعال' : 'Active'),
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800,
                      color: isSettled ? greenAccent : const Color(0xFFEF4444)))),
              ]),
              const SizedBox(height: 16),
              Container(
                width: double.infinity, padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isSettled ? greenAccent.withOpacity(0.06) : const Color(0xFFEF4444).withOpacity(0.06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSettled ? greenAccent.withOpacity(0.25) : const Color(0xFFEF4444).withOpacity(0.25), width: 1.5)),
                child: Row(children: [
                  Icon(isSettled ? Icons.check_circle_rounded : Icons.account_balance_wallet_rounded,
                    color: isSettled ? greenAccent : const Color(0xFFEF4444), size: 22),
                  const SizedBox(width: 12),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(isSettled ? (_isUrdu ? 'کوئی بقایا نہیں' : 'Fully Settled')
                      : (_isUrdu ? 'واجب الادا' : 'Outstanding Balance'),
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                        color: isSettled ? greenAccent : const Color(0xFFEF4444))),
                    if (!isSettled)
                      Text(_fmt(balance),
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFFEF4444))),
                  ]),
                ]),
              ),
              const SizedBox(height: 12),
              _rowItem(_isUrdu ? 'کل ادھار' : 'Total Credit', _fmt(_customer['total_credit'])),
              _rowItem(_isUrdu ? 'کل ادا' : 'Total Paid', _fmt(_customer['total_paid'])),
              if (_customer['due_date'] != null)
                _rowItem(_isUrdu ? 'واجبی تاریخ' : 'Due Date', _fmtDate(_customer['due_date']?.toString())),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _buildTransactions() {
    if (_transactions.isEmpty) return _emptyWidget(Icons.receipt_long_rounded,
      _isUrdu ? 'کوئی ٹرانزیکشن نہیں' : 'No transactions');
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _transactions.length,
      itemBuilder: (_, i) {
        final t = _transactions[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.2), width: 1.5),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)]),
          child: Row(children: [
            Container(width: 44, height: 44,
              decoration: BoxDecoration(color: const Color(0xFFF59E0B).withOpacity(0.1), borderRadius: BorderRadius.circular(13)),
              child: const Center(child: Icon(Icons.receipt_rounded, color: Color(0xFFF59E0B), size: 20))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t['txn_ref']?.toString() ?? '',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textDark)),
              if ((t['itemsSummary']?.toString() ?? '').isNotEmpty)
                Text(t['itemsSummary'].toString(),
                  style: const TextStyle(fontSize: 11, color: textMuted), maxLines: 2, overflow: TextOverflow.ellipsis),
              Text(_fmtDate(t['created_at']?.toString()),
                style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
            ])),
            Text(_fmt(t['total_amount']),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFFF59E0B))),
          ]),
        );
      },
    );
  }

  Widget _buildPayments() {
    if (_payments.isEmpty) return _emptyWidget(Icons.payments_rounded,
      _isUrdu ? 'کوئی ادائیگی نہیں' : 'No payments yet');
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _payments.length,
      itemBuilder: (_, i) {
        final p = _payments[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
            border: Border.all(color: greenAccent.withOpacity(0.15), width: 1.5),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)]),
          child: Row(children: [
            Container(width: 44, height: 44,
              decoration: BoxDecoration(color: greenAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(13)),
              child: const Center(child: Icon(Icons.check_circle_rounded, color: greenAccent, size: 22))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_fmt(p['amount']),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: greenAccent)),
              Text(_fmtDate(p['paid_at']?.toString()),
                style: const TextStyle(fontSize: 12, color: textMuted, fontWeight: FontWeight.w600)),
              if ((p['receivedByName']?.toString() ?? '').isNotEmpty)
                Text('${_isUrdu ? "موصول کیا" : "By"}: ${p['receivedByName']}',
                  style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
            ])),
            Text('${_isUrdu ? "بعد" : "After"}: ${_fmt(p['balance_after'])}',
              style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
          ]),
        );
      },
    );
  }

  Widget _rowItem(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: const TextStyle(fontSize: 13, color: textMuted, fontWeight: FontWeight.w600)),
      Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textDark)),
    ]),
  );
}

// ═══════════════════════════════════════════════════════════════
// SHARED HELPERS
// ═══════════════════════════════════════════════════════════════
Widget _errorWidget(String msg, VoidCallback onRetry) => Center(
  child: Padding(padding: const EdgeInsets.all(32),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.wifi_off_rounded, size: 48, color: textMuted),
      const SizedBox(height: 12),
      Text(msg, textAlign: TextAlign.center,
        style: const TextStyle(color: textMuted, fontSize: 14, fontWeight: FontWeight.w600)),
      const SizedBox(height: 16),
      ElevatedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh_rounded),
        label: const Text('Retry'),
        style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white)),
    ])),
);

Widget _emptyWidget(IconData icon, String msg) => Center(
  child: Column(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 56, color: textMuted),
    const SizedBox(height: 12),
    Text(msg, style: const TextStyle(color: textMuted, fontSize: 15, fontWeight: FontWeight.w700)),
  ]),
);