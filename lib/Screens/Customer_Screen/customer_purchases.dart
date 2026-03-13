// ============================================================
// SABZIDUKAN — CUSTOMER SCREENS
// File 2: customer_purchases.dart
// Screens: 53 (Purchase History) + 54 (Purchase Detail)
// ============================================================
import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import 'Customer_Dashboard_Screen.dart';
import 'customer_dues.dart' show CustomerReceiptScreen, CustomerDuesScreen;
import '../Owner/owner_constants.dart' hide statusBadge, sectionCard, rowItem;

// ─────────────────────────────────────────────────────────────────────────────
// SCREEN 53 — PURCHASE HISTORY
// ─────────────────────────────────────────────────────────────────────────────
class CustomerPurchaseHistoryScreen extends StatefulWidget {
  final bool isUrdu;
  final bool standalone;
  const CustomerPurchaseHistoryScreen({
    super.key,
    this.isUrdu = false,
    this.standalone = false,
  });

  @override
  State<CustomerPurchaseHistoryScreen> createState() =>
      _CustomerPurchaseHistoryScreenState();
}

class _CustomerPurchaseHistoryScreenState
    extends State<CustomerPurchaseHistoryScreen> {
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _purchases = [];
  String _filter = 'All'; // All | Cash | Credit | Return | Paid | Unpaid

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    final r = await ApiService.getMyTransactions();
    if (!mounted) return;
    if (r['success'] == true) {
      setState(() {
        _purchases = List<Map<String, dynamic>>.from(r['data'] ?? []);
        _isLoading = false;
      });
    } else {
      setState(() { _error = r['message']; _isLoading = false; });
    }
  }

  List<Map<String, dynamic>> get _filtered {
    switch (_filter) {
      case 'Cash':
        return _purchases.where((p) => p['payment_type'] == 'cash' && p['is_return'] != 1).toList();
      case 'Credit':
        return _purchases.where((p) => p['payment_type'] == 'credit' && p['is_return'] != 1).toList();
      case 'Return':
        return _purchases.where((p) => p['is_return'] == 1 || p['is_return'] == true).toList();
      case 'Paid':
        return _purchases.where((p) => p['status'] == 'paid').toList();
      case 'Unpaid':
        return _purchases.where((p) =>
          p['status'] == 'unpaid' || p['status'] == 'partial').toList();
      default:
        return _purchases;
    }
  }

  final _filters = ['All', 'Cash', 'Credit', 'Return', 'Paid', 'Unpaid'];

  @override
  Widget build(BuildContext context) {
    final body = Column(children: [
      // ── Header ───────────────────────────────────────────────────
      buildCustomerHeader(
        context: context,
        titleEn: 'Purchase History',
        titleUr: 'خریداری کی تاریخ',
        isUrdu: widget.isUrdu,
        showBack: widget.standalone,
      ),

      // ── Summary chips ────────────────────────────────────────────
      if (!_isLoading && _error == null)
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Row(children: [
            _summaryChip(
              widget.isUrdu ? 'کل' : 'Total',
              _purchases.length.toString(),
              textDark,
            ),
            const SizedBox(width: 8),
            _summaryChip(
              widget.isUrdu ? 'ادھار' : 'Credit',
              _purchases.where((p) =>
                p['payment_type'] == 'credit' && p['is_return'] != 1).length.toString(),
              const Color(0xFFEF4444),
            ),
            const SizedBox(width: 8),
            _summaryChip(
              widget.isUrdu ? 'واپسی' : 'Returns',
              _purchases.where((p) =>
                p['is_return'] == 1 || p['is_return'] == true).length.toString(),
              const Color(0xFFF59E0B),
            ),
          ]),
        ),

      // ── Filter chips ─────────────────────────────────────────────
      Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _filters.map((f) {
              final isSelected = _filter == f;
              return GestureDetector(
                onTap: () => setState(() => _filter = f),
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: isSelected ? greenAccent : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected ? greenAccent : textMuted.withOpacity(0.3)),
                  ),
                  child: Text(
                    _localFilter(f, widget.isUrdu),
                    style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700,
                      color: isSelected ? Colors.white : textMuted,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),

      // ── List ─────────────────────────────────────────────────────
      Expanded(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: greenAccent))
            : _error != null
                ? _errorView()
                : _filtered.isEmpty
                    ? _emptyView()
                    : RefreshIndicator(
                        color: greenAccent,
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(0, 10, 0, 16),
                          itemCount: _filtered.length,
                          itemBuilder: (_, i) {
                            final p = _filtered[i];
                            return _PurchaseHistoryTile(
                              purchase: p,
                              isUrdu: widget.isUrdu,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => CustomerPurchaseDetailScreen(
                                    transactionId: toInt(p['id']),
                                    isUrdu: widget.isUrdu,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
      ),
    ]);

    return widget.standalone
        ? Directionality(
            textDirection: widget.isUrdu ? TextDirection.rtl : TextDirection.ltr,
            child: Scaffold(backgroundColor: cream, body: body),
          )
        : body;
  }

  Widget _summaryChip(String label, String count, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withOpacity(0.08),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(children: [
      Text(count,
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: color)),
      const SizedBox(width: 4),
      Text(label,
          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color)),
    ]),
  );

  String _localFilter(String f, bool ur) {
    if (!ur) return f;
    switch (f) {
      case 'All': return 'سب';
      case 'Cash': return 'نقد';
      case 'Credit': return 'ادھار';
      case 'Return': return 'واپسی';
      case 'Paid': return 'ادا';
      case 'Unpaid': return 'باقی';
      default: return f;
    }
  }

  Widget _errorView() => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.wifi_off_rounded, color: textMuted, size: 44),
        const SizedBox(height: 12),
        Text(_error!, style: const TextStyle(color: textMuted, fontWeight: FontWeight.w600)),
        const SizedBox(height: 14),
        GestureDetector(
          onTap: _load,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            decoration: BoxDecoration(color: greenAccent, borderRadius: BorderRadius.circular(10)),
            child: Text(
              widget.isUrdu ? 'دوبارہ کوشش' : 'Retry',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ]),
    ),
  );

  Widget _emptyView() => Center(
    child: Padding(
      padding: const EdgeInsets.all(40),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.receipt_long_outlined, size: 52, color: textMuted.withOpacity(0.35)),
        const SizedBox(height: 14),
        Text(
          widget.isUrdu ? 'کوئی خریداری نہیں ملی' : 'No purchases found',
          style: const TextStyle(color: textMuted, fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ]),
    ),
  );
}


// ─────────────────────────────────────────────────────────────────────────────
// Purchase History List Tile
// ─────────────────────────────────────────────────────────────────────────────
class _PurchaseHistoryTile extends StatelessWidget {
  final Map<String, dynamic> purchase;
  final bool isUrdu;
  final VoidCallback onTap;

  const _PurchaseHistoryTile({
    required this.purchase,
    required this.isUrdu,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = purchase;
    final isCredit = p['payment_type'] == 'credit';
    final isReturn = p['is_return'] == 1 || p['is_return'] == true;
    final isPaid = p['status'] == 'paid';
    final isPartial = p['status'] == 'partial';
    final overdueFlag = isCredit && !isPaid && isOverdue(p['due_date']);

    Color typeColor = isReturn
        ? const Color(0xFFF59E0B)
        : isCredit
            ? const Color(0xFFEF4444)
            : greenAccent;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: overdueFlag
              ? Border.all(color: const Color(0xFFEF4444).withOpacity(0.35))
              : null,
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Main row
          Row(children: [
            Container(
              width: 42, height: 42,
              decoration: BoxDecoration(
                color: typeColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isReturn
                    ? Icons.undo_rounded
                    : isCredit
                        ? Icons.credit_card_rounded
                        : Icons.payments_rounded,
                color: typeColor, size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                p['items_summary'] ?? (isReturn ? 'Return' : 'Purchase'),
                style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w700, color: textDark),
                maxLines: 2, overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Row(children: [
                const Icon(Icons.access_time_rounded, size: 11, color: textMuted),
                const SizedBox(width: 3),
                Expanded(
                  child: Text(
                    fmtDateTime(p['created_at']),
                    style: const TextStyle(fontSize: 11, color: textMuted),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ]),
            ])),
            const SizedBox(width: 8),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(
                fmtRs(toDouble(p['total_amount'])),
                style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w900, color: textDark),
              ),
              const SizedBox(height: 5),
              if (isReturn)
                statusBadge(isUrdu ? 'واپسی' : 'Return', const Color(0xFFF59E0B))
              else
                Row(mainAxisSize: MainAxisSize.min, children: [
                  statusBadge(
                    isCredit ? (isUrdu ? 'ادھار' : 'Credit') : (isUrdu ? 'نقد' : 'Cash'),
                    typeColor,
                  ),
                  if (isCredit) ...[
                    const SizedBox(width: 4),
                    statusBadge(
                      isPaid
                          ? (isUrdu ? 'ادا' : 'Paid')
                          : isPartial
                              ? (isUrdu ? 'جزوی' : 'Partial')
                              : (isUrdu ? 'باقی' : 'Unpaid'),
                      isPaid
                          ? greenAccent
                          : isPartial
                              ? const Color(0xFF6366F1)
                              : const Color(0xFFF59E0B),
                    ),
                  ],
                ]),
            ]),
          ]),

          // Remaining amount for partial
          if (isPartial && !isPaid) ...[
            const SizedBox(height: 8),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(
                isUrdu ? 'ادا شدہ:' : 'Paid:',
                style: const TextStyle(fontSize: 11, color: textMuted)),
              Text(
                fmtRs(toDouble(p['amount_paid'])),
                style: const TextStyle(fontSize: 11, color: greenAccent, fontWeight: FontWeight.w700)),
              Text(
                isUrdu ? 'باقی:' : 'Remaining:',
                style: const TextStyle(fontSize: 11, color: textMuted)),
              Text(
                fmtRs(toDouble(p['total_amount']) - toDouble(p['amount_paid'])),
                style: const TextStyle(
                  fontSize: 11, color: Color(0xFFEF4444), fontWeight: FontWeight.w700)),
            ]),
          ],

          // Due date
          if (p['due_date'] != null && isCredit && !isPaid) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: overdueFlag
                    ? const Color(0xFFEF4444).withOpacity(0.08)
                    : const Color(0xFFF59E0B).withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(children: [
                Icon(
                  overdueFlag ? Icons.warning_amber_rounded : Icons.calendar_today_rounded,
                  size: 12,
                  color: overdueFlag ? const Color(0xFFEF4444) : const Color(0xFFF59E0B),
                ),
                const SizedBox(width: 6),
                Text(
                  '${overdueFlag ? (isUrdu ? '⚠ مدت گزر گئی:' : '⚠ Overdue:') : (isUrdu ? 'واجب تاریخ:' : 'Due:')} ${fmtDate(p['due_date'])}',
                  style: TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w700,
                    color: overdueFlag ? const Color(0xFFEF4444) : const Color(0xFFF59E0B),
                  ),
                ),
              ]),
            ),
          ],
        ]),
      ),
    );
  }
}


// ─────────────────────────────────────────────────────────────────────────────
// SCREEN 54 — PURCHASE DETAIL
// ─────────────────────────────────────────────────────────────────────────────
class CustomerPurchaseDetailScreen extends StatefulWidget {
  final int transactionId;
  final bool isUrdu;
  const CustomerPurchaseDetailScreen({
    super.key,
    required this.transactionId,
    this.isUrdu = false,
  });

  @override
  State<CustomerPurchaseDetailScreen> createState() =>
      _CustomerPurchaseDetailScreenState();
}

class _CustomerPurchaseDetailScreenState
    extends State<CustomerPurchaseDetailScreen> {
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic> _txn = {};
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    final r = await ApiService.getMyTransactionDetail(widget.transactionId);
    if (!mounted) return;
    if (r['success'] == true) {
      setState(() {
        _txn = Map<String, dynamic>.from(r['data'] ?? {});
        _items = List<Map<String, dynamic>>.from(r['data']?['items'] ?? []);
        _isLoading = false;
      });
    } else {
      setState(() { _error = r['message']; _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isReturn = _txn['is_return'] == 1 || _txn['is_return'] == true;
    final isCredit = _txn['payment_type'] == 'credit';
    final status = _txn['status'] ?? 'unpaid';
    final total = toDouble(_txn['total_amount']);
    final amtPaid = toDouble(_txn['amount_paid']);
    final remaining = total - amtPaid;

    return Directionality(
      textDirection: widget.isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildCustomerHeader(
            context: context,
            titleEn: isReturn ? 'Return Detail' : 'Purchase Detail',
            titleUr: isReturn ? 'واپسی تفصیل' : 'خریداری تفصیل',
            isUrdu: widget.isUrdu,
          ),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: greenAccent))
                : _error != null
                    ? Center(child: Text(_error!,
                        style: const TextStyle(color: textMuted)))
                    : RefreshIndicator(
                        color: greenAccent,
                        onRefresh: _load,
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [

                            // ── Status Banner ────────────────────────────
                            _statusBanner(isReturn, isCredit, status, total, amtPaid, remaining),

                            const SizedBox(height: 14),

                            // ── Return tag if applicable ─────────────────
                            if (isReturn) ...[
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF59E0B).withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFF59E0B).withOpacity(0.3)),
                                ),
                                child: Row(children: [
                                  const Icon(Icons.undo_rounded,
                                      color: Color(0xFFF59E0B), size: 18),
                                  const SizedBox(width: 10),
                                  Expanded(child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        widget.isUrdu ? 'واپسی کا ریکارڈ' : 'Return Record',
                                        style: const TextStyle(
                                          fontSize: 12, fontWeight: FontWeight.w800,
                                          color: Color(0xFFF59E0B))),
                                      if (_txn['original_txn_ref'] != null)
                                        Text(
                                          '${widget.isUrdu ? 'اصل Ref:' : 'Original Ref:'} ${_txn['original_txn_ref']}',
                                          style: const TextStyle(
                                            fontSize: 11, color: textMuted)),
                                    ],
                                  )),
                                ]),
                              ),
                              const SizedBox(height: 14),
                            ],

                            // ── Items ────────────────────────────────────
                            sectionCard(
                              widget.isUrdu ? 'خریدی گئی اشیاء' : 'Items',
                              _items.isEmpty
                                  ? [Text(
                                      widget.isUrdu ? 'کوئی آئٹم نہیں' : 'No items',
                                      style: const TextStyle(color: textMuted))]
                                  : List.generate(_items.length, (i) {
                                      final item = _items[i];
                                      final hasVendor = item['vendor_name'] != null;
                                      return Column(children: [
                                        Padding(
                                          padding: const EdgeInsets.only(bottom: 4),
                                          child: Row(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              // Veg icon
                                              Container(
                                                width: 36, height: 36,
                                                decoration: BoxDecoration(
                                                  color: greenAccent.withOpacity(0.08),
                                                  borderRadius: BorderRadius.circular(10),
                                                ),
                                                child: const Icon(Icons.grass_rounded,
                                                    color: greenAccent, size: 18),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    item['vegetable_name'] ?? '—',
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      fontWeight: FontWeight.w700,
                                                      color: textDark)),
                                                  // Vendor tag (FR-12 compliant — no commission shown)
                                                  if (hasVendor)
                                                    Container(
                                                      margin: const EdgeInsets.only(top: 2),
                                                      padding: const EdgeInsets.symmetric(
                                                          horizontal: 6, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: const Color(0xFF6366F1)
                                                            .withOpacity(0.08),
                                                        borderRadius: BorderRadius.circular(6),
                                                      ),
                                                      child: Text(
                                                        '🏷 ${item['vendor_name']}\'s ${widget.isUrdu ? 'مال' : 'produce'}',
                                                        style: const TextStyle(
                                                          fontSize: 10,
                                                          fontWeight: FontWeight.w700,
                                                          color: Color(0xFF6366F1))),
                                                    ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    '${toDouble(item['quantity_kg'])}kg × ${fmtRs(toDouble(item['price_per_kg']))}',
                                                    style: const TextStyle(
                                                      fontSize: 11, color: textMuted)),
                                                ],
                                              )),
                                              Text(
                                                fmtRs(toDouble(item['line_total'])),
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w800,
                                                  color: textDark)),
                                            ],
                                          ),
                                        ),
                                        if (i < _items.length - 1)
                                          const Divider(height: 14),
                                      ]);
                                    }),
                            ),

                            const SizedBox(height: 12),

                            // ── Transaction Info ─────────────────────────
                            sectionCard(
                              widget.isUrdu ? 'لین دین کی معلومات' : 'Transaction Info',
                              [
                                rowItem(
                                  widget.isUrdu ? 'تاریخ' : 'Date',
                                  fmtDateTime(_txn['created_at'])),
                                if (_txn['manager_name'] != null)
                                  rowItem(
                                    widget.isUrdu ? 'ریکارڈ کیا' : 'Recorded by',
                                    _txn['manager_name']),
                                if (_txn['txn_ref'] != null)
                                  rowItem(
                                    widget.isUrdu ? 'حوالہ نمبر' : 'Ref #',
                                    _txn['txn_ref']),
                                rowItem(
                                  widget.isUrdu ? 'طریقہ ادائیگی' : 'Payment Type',
                                  isCredit
                                      ? (widget.isUrdu ? 'ادھار' : 'Credit')
                                      : (widget.isUrdu ? 'نقد' : 'Cash')),
                              ],
                            ),

                            const SizedBox(height: 12),

                            // ── Payment Info (credit only) ───────────────
                            if (isCredit) ...[
                              sectionCard(
                                widget.isUrdu ? 'ادائیگی کی تفصیل' : 'Payment Details',
                                [
                                  rowItem(
                                    widget.isUrdu ? 'کل رقم' : 'Total',
                                    fmtRs(total)),
                                  rowItem(
                                    widget.isUrdu ? 'ادا شدہ' : 'Paid',
                                    fmtRs(amtPaid)),
                                  const Divider(height: 8),
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          widget.isUrdu ? 'باقی' : 'Remaining',
                                          style: const TextStyle(
                                            fontSize: 13, fontWeight: FontWeight.w800,
                                            color: textDark)),
                                        Text(
                                          fmtRs(remaining),
                                          style: TextStyle(
                                            fontSize: 15, fontWeight: FontWeight.w900,
                                            color: remaining > 0
                                                ? const Color(0xFFEF4444)
                                                : greenAccent)),
                                      ],
                                    ),
                                  ),
                                  if (_txn['due_date'] != null) ...[
                                    const SizedBox(height: 8),
                                    const Divider(height: 1),
                                    const SizedBox(height: 10),
                                    Row(children: [
                                      Icon(
                                        isOverdue(_txn['due_date'])
                                            ? Icons.warning_amber_rounded
                                            : Icons.calendar_today_rounded,
                                        size: 14,
                                        color: isOverdue(_txn['due_date'])
                                            ? const Color(0xFFEF4444)
                                            : const Color(0xFFF59E0B),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '${isOverdue(_txn['due_date']) ? (widget.isUrdu ? '⚠ مدت گزر گئی' : '⚠ Overdue') : (widget.isUrdu ? 'واجب تاریخ' : 'Due Date')}: ${fmtDate(_txn['due_date'])}',
                                        style: TextStyle(
                                          fontSize: 12, fontWeight: FontWeight.w700,
                                          color: isOverdue(_txn['due_date'])
                                              ? const Color(0xFFEF4444)
                                              : const Color(0xFFF59E0B)),
                                      ),
                                    ]),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 12),
                            ],

                            // ── View Receipt Button ──────────────────────
                            if (!isReturn)
                              GestureDetector(
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => CustomerReceiptScreen(
                                      transactionId: toInt(_txn['id']),
                                      isUrdu: widget.isUrdu,
                                    ),
                                  ),
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: greenAccent,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.receipt_rounded,
                                          color: Colors.white, size: 20),
                                      const SizedBox(width: 8),
                                      Text(
                                        widget.isUrdu ? 'رسید دیکھیں' : 'View Receipt',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15)),
                                    ],
                                  ),
                                ),
                              ),

                            const SizedBox(height: 8),
                          ],
                        ),
                      ),
          ),
        ]),
      ),
    );
  }

  Widget _statusBanner(bool isReturn, bool isCredit, String status,
      double total, double paid, double remaining) {
    Color gradA, gradB;
    if (isReturn) {
      gradA = const Color(0xFFF59E0B);
      gradB = const Color(0xFFD97706);
    } else if (status == 'paid') {
      gradA = greenDark;
      gradB = greenMid;
    } else {
      gradA = const Color(0xFF991B1B);
      gradB = const Color(0xFFEF4444);
    }

    Widget statusChip() {
      Color c; String label;
      if (isReturn) { c = const Color(0xFFF59E0B); label = widget.isUrdu ? 'واپسی' : 'Return'; }
      else if (status == 'paid') { c = greenAccent; label = widget.isUrdu ? 'ادا' : 'Paid'; }
      else if (status == 'partial') { c = const Color(0xFFF59E0B); label = widget.isUrdu ? 'جزوی' : 'Partial'; }
      else { c = const Color(0xFFEF4444); label = widget.isUrdu ? 'باقی' : 'Unpaid'; }
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: c.withOpacity(0.2),
          borderRadius: BorderRadius.circular(12)),
        child: Text(label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c)),
      );
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [gradA, gradB]),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(
            widget.isUrdu ? 'کل رقم' : 'Total Amount',
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const Spacer(),
          statusChip(),
        ]),
        const SizedBox(height: 4),
        Text(
          fmtRs(total),
          style: const TextStyle(
            color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        Row(children: [
          const Icon(Icons.access_time_rounded, color: Colors.white60, size: 12),
          const SizedBox(width: 5),
          Text(fmtDateTime(_txn['created_at']),
              style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ]),
      ]),
    );
  }
}
