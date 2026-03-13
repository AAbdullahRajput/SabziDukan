// ============================================================
// SABZIDUKAN — CUSTOMER SCREENS
// File 3: customer_dues.dart
// Screens: 55 (My Dues) + 56 (Payment History) + 57 (Receipt)
// ============================================================
import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import 'Customer_Dashboard_Screen.dart';
import '../Owner/owner_constants.dart' hide statusBadge, sectionCard, rowItem;
import 'customer_purchases.dart' show CustomerPurchaseDetailScreen;  

// ─────────────────────────────────────────────────────────────────────────────
// SCREEN 55 — MY DUES
// ─────────────────────────────────────────────────────────────────────────────
class CustomerDuesScreen extends StatefulWidget {
  final bool isUrdu;
  final bool standalone;
  const CustomerDuesScreen({super.key, this.isUrdu = false, this.standalone = false});

  @override
  State<CustomerDuesScreen> createState() => _CustomerDuesScreenState();
}

class _CustomerDuesScreenState extends State<CustomerDuesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic> _dues = {};
  List<Map<String, dynamic>> _unpaid = [];
  List<Map<String, dynamic>> _payments = [];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    final r = await ApiService.getMyDues();
    if (!mounted) return;
    if (r['success'] == true) {
      setState(() {
        _dues = Map<String, dynamic>.from(r['data'] ?? {});
        _unpaid = List<Map<String, dynamic>>.from(
            r['data']?['unpaidTransactions'] ?? []);
        _payments = List<Map<String, dynamic>>.from(
            r['data']?['paymentHistory'] ?? []);
        _isLoading = false;
      });
    } else {
      setState(() { _error = r['message']; _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final outstanding = toDouble(_dues['outstandingBalance']);
    final totalPaid = toDouble(_dues['totalPaid']);
    final overdueCount = _unpaid
        .where((p) => isOverdue(p['due_date']) && p['status'] != 'paid')
        .length;

    final body = Column(children: [

      // ── Gradient Header ───────────────────────────────────────────
      Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [greenDark, greenMid],
          ),
        ),
        child: SafeArea(bottom: false, child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Row(children: [
              if (widget.standalone) ...[
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12)),
                    child: Icon(
                      widget.isUrdu
                          ? Icons.arrow_forward_ios_rounded
                          : Icons.arrow_back_ios_rounded,
                      color: Colors.white, size: 18),
                  ),
                ),
                const SizedBox(width: 14),
              ],
              Expanded(child: Text(
                widget.isUrdu ? 'میرے واجبات' : 'My Dues',
                style: const TextStyle(
                  color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
              )),
              // Generate receipt shortcut
              GestureDetector(
                onTap: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => CustomerReceiptScreen(
                    isUrdu: widget.isUrdu, isDuesReceipt: true),
                )),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12)),
                  child: Row(children: [
                    const Icon(Icons.receipt_long_rounded, color: Colors.white, size: 14),
                    const SizedBox(width: 5),
                    Text(
                      widget.isUrdu ? 'رسید' : 'Receipt',
                      style: const TextStyle(
                        color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
            ]),
          ),

          const SizedBox(height: 16),

          // Balance summary card
          if (!_isLoading)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white.withOpacity(0.2)),
                ),
                child: Column(children: [
                  Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(
                        widget.isUrdu ? 'کل واجب رقم' : 'Total Outstanding',
                        style: const TextStyle(color: Colors.white70, fontSize: 12)),
                      Text(
                        fmtRs(outstanding),
                        style: const TextStyle(
                          color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
                    ])),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text(
                        widget.isUrdu ? 'کل ادا کیا' : 'Total Paid',
                        style: const TextStyle(color: Colors.white70, fontSize: 11)),
                      Text(
                        fmtRs(totalPaid),
                        style: const TextStyle(
                          color: greenAccent, fontSize: 18, fontWeight: FontWeight.w800)),
                    ]),
                  ]),
                  if (overdueCount > 0) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10)),
                      child: Row(children: [
                        const Icon(Icons.warning_amber_rounded,
                            color: Color(0xFFEF4444), size: 14),
                        const SizedBox(width: 6),
                        Text(
                          '$overdueCount ${widget.isUrdu ? 'واجبات کی مدت گزر گئی' : 'overdue payment(s)'}',
                          style: const TextStyle(
                            color: Color(0xFFEF4444),
                            fontSize: 12, fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  ],
                ]),
              ),
            ),

          const SizedBox(height: 12),

          // Tab bar
          TabBar(
            controller: _tabCtrl,
            indicatorColor: greenAccent,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            tabs: [
              Tab(text: widget.isUrdu ? 'باقی' : 'Unpaid'),
              Tab(text: widget.isUrdu ? 'ادائیگیاں' : 'Payments'),
              Tab(text: widget.isUrdu ? 'تاریخ' : 'History'),
            ],
          ),
        ])),
      ),

      // ── Tab content ───────────────────────────────────────────────
      Expanded(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: greenAccent))
            : _error != null
                ? Center(child: Text(_error!,
                    style: const TextStyle(color: textMuted)))
                : TabBarView(
                    controller: _tabCtrl,
                    children: [
                      _UnpaidTab(
                        unpaid: _unpaid,
                        isUrdu: widget.isUrdu,
                        onRefresh: _load,
                      ),
                      _PaymentHistoryTab(
                        payments: _payments,
                        isUrdu: widget.isUrdu,
                        onRefresh: _load,
                      ),
                      _PaymentHistoryDetailTab(
                        payments: _payments,
                        isUrdu: widget.isUrdu,
                        onRefresh: _load,
                      ),
                    ],
                  ),
      ),
    ]);

    return widget.standalone
        ? Directionality(
            textDirection: widget.isUrdu ? TextDirection.rtl : TextDirection.ltr,
            child: Scaffold(backgroundColor: cream, body: body))
        : body;
  }
}


// ── Unpaid transactions tab ───────────────────────────────────────────────────
class _UnpaidTab extends StatelessWidget {
  final List<Map<String, dynamic>> unpaid;
  final bool isUrdu;
  final VoidCallback onRefresh;
  const _UnpaidTab({required this.unpaid, required this.isUrdu, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    if (unpaid.isEmpty) {
      return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.check_circle_rounded, color: greenAccent, size: 64),
        const SizedBox(height: 14),
        Text(
          isUrdu ? 'واجبات صاف ہیں!' : 'All clear! No dues.',
          style: const TextStyle(
            fontSize: 18, fontWeight: FontWeight.w800, color: textDark)),
        const SizedBox(height: 6),
        Text(
          isUrdu ? 'آپ کا کوئی واجب نہیں ہے' : 'You have no outstanding balance.',
          style: const TextStyle(color: textMuted, fontSize: 13)),
      ]));
    }

    return RefreshIndicator(
      color: greenAccent,
      onRefresh: () async => onRefresh(),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: unpaid.length + 1, // +1 for receipt button
        itemBuilder: (ctx, i) {
          // Generate receipt button at end
          if (i == unpaid.length) {
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: GestureDetector(
                onTap: () => Navigator.push(ctx, MaterialPageRoute(
                  builder: (_) => CustomerReceiptScreen(
                    isUrdu: isUrdu, isDuesReceipt: true),
                )),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: greenAccent,
                    borderRadius: BorderRadius.circular(16)),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Icon(Icons.receipt_long_rounded, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      isUrdu ? 'مکمل واجبات رسید' : 'Generate Full Dues Receipt',
                      style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
                  ]),
                ),
              ),
            );
          }

          final p = unpaid[i];
          final overdueFlag = isOverdue(p['due_date']) && p['status'] != 'paid';
          final remaining = toDouble(p['remaining_amount'] ?? p['balance_due'] ?? p['total_amount']);
          final isPartial = p['status'] == 'partial';

          return GestureDetector(
            onTap: () => Navigator.push(ctx, MaterialPageRoute(
              builder: (_) => CustomerPurchaseDetailScreen(
                transactionId: toInt(p['id']), isUrdu: isUrdu),
            )),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: overdueFlag
                    ? Border.all(color: const Color(0xFFEF4444).withOpacity(0.4))
                    : null,
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)
                ],
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(
                    p['items_summary'] ?? 'Purchase',
                    style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700, color: textDark),
                    maxLines: 2, overflow: TextOverflow.ellipsis,
                  )),
                  const SizedBox(width: 8),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(
                      fmtRs(remaining),
                      style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w900,
                        color: Color(0xFFEF4444))),
                    if (isPartial)
                      Text(
                        isUrdu ? 'جزوی' : 'Partial',
                        style: const TextStyle(
                          fontSize: 10, color: Color(0xFF6366F1),
                          fontWeight: FontWeight.w700)),
                  ]),
                ]),
                const SizedBox(height: 4),
                Row(children: [
                  const Icon(Icons.access_time_rounded, size: 11, color: textMuted),
                  const SizedBox(width: 4),
                  Text(fmtDate(p['created_at']),
                      style: const TextStyle(fontSize: 11, color: textMuted)),
                  if (isPartial) ...[
                    const Spacer(),
                    Text(
                      '${isUrdu ? 'ادا:' : 'Paid:'} ${fmtRs(toDouble(p['amount_paid']))}',
                      style: const TextStyle(
                        fontSize: 10, color: greenAccent, fontWeight: FontWeight.w600)),
                  ],
                ]),
                if (p['due_date'] != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: overdueFlag
                          ? const Color(0xFFEF4444).withOpacity(0.08)
                          : const Color(0xFFF59E0B).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(8)),
                    child: Row(children: [
                      Icon(
                        overdueFlag ? Icons.warning_amber_rounded : Icons.calendar_today_rounded,
                        size: 12,
                        color: overdueFlag
                            ? const Color(0xFFEF4444)
                            : const Color(0xFFF59E0B)),
                      const SizedBox(width: 6),
                      Text(
                        '${overdueFlag ? (isUrdu ? '⚠ مدت گزر گئی:' : '⚠ Overdue:') : (isUrdu ? 'واجب تاریخ:' : 'Due:')} ${fmtDate(p['due_date'])}',
                        style: TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w700,
                          color: overdueFlag
                              ? const Color(0xFFEF4444)
                              : const Color(0xFFF59E0B))),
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


// ── Payment History (quick list) ─────────────────────────────────────────────
class _PaymentHistoryTab extends StatelessWidget {
  final List<Map<String, dynamic>> payments;
  final bool isUrdu;
  final VoidCallback onRefresh;
  const _PaymentHistoryTab({
    required this.payments,
    required this.isUrdu,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (payments.isEmpty) {
      return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.payments_outlined, size: 48, color: textMuted.withOpacity(0.35)),
        const SizedBox(height: 12),
        Text(
          isUrdu ? 'ابھی تک کوئی ادائیگی نہیں' : 'No payments yet',
          style: const TextStyle(color: textMuted, fontWeight: FontWeight.w600)),
      ]));
    }

    return RefreshIndicator(
      color: greenAccent,
      onRefresh: () async => onRefresh(),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: payments.length,
        itemBuilder: (_, i) => _PaymentTile(payment: payments[i], isUrdu: isUrdu),
      ),
    );
  }
}


// ── Screen 56 — Payment History Detail Tab ───────────────────────────────────
class _PaymentHistoryDetailTab extends StatelessWidget {
  final List<Map<String, dynamic>> payments;
  final bool isUrdu;
  final VoidCallback onRefresh;
  const _PaymentHistoryDetailTab({
    required this.payments,
    required this.isUrdu,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (payments.isEmpty) {
      return Center(child: Text(
        isUrdu ? 'کوئی ادائیگی نہیں' : 'No payment history',
        style: const TextStyle(color: textMuted, fontWeight: FontWeight.w600)));
    }

    // Running total display
    double runningBalance = 0;
    for (final p in payments) {
      runningBalance += toDouble(p['amount']);
    }

    return RefreshIndicator(
      color: greenAccent,
      onRefresh: () async => onRefresh(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Summary bar
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: greenAccent.withOpacity(0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: greenAccent.withOpacity(0.2)),
            ),
            child: Row(children: [
              const Icon(Icons.bar_chart_rounded, color: greenAccent, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  isUrdu ? 'کل ادا کی گئی رقم' : 'Total Amount Paid',
                  style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
                Text(
                  fmtRs(runningBalance),
                  style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w900, color: greenAccent)),
              ])),
              Text(
                '${payments.length} ${isUrdu ? 'ادائیگیاں' : 'payments'}',
                style: const TextStyle(fontSize: 12, color: textMuted, fontWeight: FontWeight.w600)),
            ]),
          ),

          ...payments.map((pay) => _PaymentTile(payment: pay, isUrdu: isUrdu, showDetail: true)),
        ],
      ),
    );
  }
}


// ── SCREEN 56 standalone (Payment History) ────────────────────────────────────
class CustomerPaymentHistoryScreen extends StatefulWidget {
  final bool isUrdu;
  const CustomerPaymentHistoryScreen({super.key, this.isUrdu = false});

  @override
  State<CustomerPaymentHistoryScreen> createState() =>
      _CustomerPaymentHistoryScreenState();
}

class _CustomerPaymentHistoryScreenState
    extends State<CustomerPaymentHistoryScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _payments = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final r = await ApiService.getMyPayments();
    if (!mounted) return;
    if (r['success'] == true) {
      setState(() {
        _payments = List<Map<String, dynamic>>.from(r['data'] ?? []);
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: widget.isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildCustomerHeader(
            context: context,
            titleEn: 'Payment History',
            titleUr: 'ادائیگیوں کی تاریخ',
            isUrdu: widget.isUrdu,
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: greenAccent))
                : _payments.isEmpty
                    ? Center(child: Text(
                        widget.isUrdu ? 'کوئی ادائیگی نہیں' : 'No payments yet',
                        style: const TextStyle(color: textMuted, fontWeight: FontWeight.w600)))
                    : RefreshIndicator(
                        color: greenAccent,
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _payments.length,
                          itemBuilder: (_, i) => _PaymentTile(
                            payment: _payments[i],
                            isUrdu: widget.isUrdu,
                            showDetail: true,
                          ),
                        ),
                      ),
          ),
        ]),
      ),
    );
  }
}


// ── Shared Payment Tile ───────────────────────────────────────────────────────
class _PaymentTile extends StatelessWidget {
  final Map<String, dynamic> payment;
  final bool isUrdu;
  final bool showDetail;
  const _PaymentTile({
    required this.payment,
    required this.isUrdu,
    this.showDetail = false,
  });

  @override
  Widget build(BuildContext context) {
    final pay = payment;
    final amount = toDouble(pay['amount']);
    final before = toDouble(pay['balance_before']);
    final after = toDouble(pay['balance_after']);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
      ),
      child: Column(children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: greenAccent.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.payments_rounded, color: greenAccent, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              isUrdu ? 'ادائیگی موصول' : 'Payment Received',
              style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w700, color: textDark)),
            const SizedBox(height: 2),
            Text(fmtDateTime(pay['created_at']),
                style: const TextStyle(fontSize: 11, color: textMuted)),
          ])),
          Text(
            fmtRs(amount),
            style: const TextStyle(
              fontSize: 16, fontWeight: FontWeight.w900, color: greenAccent)),
        ]),

        if (showDetail && (before > 0 || after >= 0)) ...[
          const SizedBox(height: 10),
          const Divider(height: 1),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _miniInfo(
              isUrdu ? 'پہلے' : 'Balance Before',
              fmtRs(before),
              const Color(0xFFEF4444),
            )),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: greenAccent.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.arrow_forward_rounded, color: greenAccent, size: 14),
            ),
            Expanded(child: _miniInfo(
              isUrdu ? 'بعد' : 'Balance After',
              fmtRs(after),
              after == 0 ? greenAccent : const Color(0xFFF59E0B),
              alignEnd: true,
            )),
          ]),
        ],

        if (pay['manager_name'] != null) ...[
          const SizedBox(height: 8),
          Row(children: [
            const Icon(Icons.person_rounded, size: 12, color: textMuted),
            const SizedBox(width: 4),
            Text(
              '${isUrdu ? 'وصول کیا:' : 'Received by:'} ${pay['manager_name']}',
              style: const TextStyle(fontSize: 11, color: textMuted)),
          ]),
        ],
      ]),
    );
  }

  Widget _miniInfo(String label, String value, Color color, {bool alignEnd = false}) =>
      Column(
        crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 10, color: textMuted, fontWeight: FontWeight.w500)),
          Text(value,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color)),
        ],
      );
}


// ─────────────────────────────────────────────────────────────────────────────
// SCREEN 57 — RECEIPT
// ─────────────────────────────────────────────────────────────────────────────
class CustomerReceiptScreen extends StatefulWidget {
  final int? transactionId;
  final bool isDuesReceipt;
  final bool isUrdu;
  const CustomerReceiptScreen({
    super.key,
    this.transactionId,
    this.isDuesReceipt = false,
    this.isUrdu = false,
  });

  @override
  State<CustomerReceiptScreen> createState() => _CustomerReceiptScreenState();
}

class _CustomerReceiptScreenState extends State<CustomerReceiptScreen> {
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic> _receipt = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    final r = widget.isDuesReceipt
        ? await ApiService.getMyReceipt()
        : await ApiService.getMyTransactionReceipt(widget.transactionId!);
    if (!mounted) return;
    if (r['success'] == true) {
      setState(() {
        _receipt = Map<String, dynamic>.from(r['data'] ?? {});
        _isLoading = false;
      });
    } else {
      setState(() { _error = r['message']; _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: widget.isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildCustomerHeader(
            context: context,
            titleEn: widget.isDuesReceipt ? 'Dues Receipt' : 'Purchase Receipt',
            titleUr: widget.isDuesReceipt ? 'واجبات رسید' : 'خریداری رسید',
            isUrdu: widget.isUrdu,
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: greenAccent))
                : _error != null
                    ? _errorView()
                    : RefreshIndicator(
                        color: greenAccent,
                        onRefresh: _load,
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            _receiptCard(),
                            const SizedBox(height: 16),
                            _actionButtons(),
                          ],
                        ),
                      ),
          ),
        ]),
      ),
    );
  }

  Widget _receiptCard() {
    final r = _receipt;
    final items = List<Map<String, dynamic>>.from(r['items'] ?? []);
    final outstanding = toDouble(r['outstandingBalance'] ?? r['totalAmount'] ?? 0);
    final totalAmount = toDouble(r['totalAmount'] ?? 0);
    final amtPaid = toDouble(r['amountPaidToday'] ?? 0);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.07), blurRadius: 16)
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        // Shop header
        Center(child: Column(children: [
          Container(
            width: 60, height: 60,
            decoration: BoxDecoration(
              color: greenAccent.withOpacity(0.1),
              shape: BoxShape.circle),
            child: const Icon(Icons.store_rounded, color: greenAccent, size: 28),
          ),
          const SizedBox(height: 8),
          Text(
            r['shopName'] ?? 'SabziDukan',
            style: const TextStyle(
              fontSize: 18, fontWeight: FontWeight.w900, color: textDark)),
          Text(
            fmtRs(toDouble(r['shopPhone'])),
            style: const TextStyle(fontSize: 11, color: textMuted)),
          const SizedBox(height: 4),
          Text(
            fmtDateTime(r['generatedAt']),
            style: const TextStyle(fontSize: 11, color: textMuted)),
        ])),

        const SizedBox(height: 16),
        const Divider(),
        const SizedBox(height: 10),

        // Customer info
        _receiptRow(widget.isUrdu ? 'گاہک' : 'Customer',
            r['customerName'] ?? '—'),
        _receiptRow(widget.isUrdu ? 'شناختی نمبر' : 'Customer ID',
            r['uniqueId'] ?? '—'),
        if (r['txnRef'] != null)
          _receiptRow(widget.isUrdu ? 'حوالہ #' : 'Ref #', r['txnRef']),

        const SizedBox(height: 8),
        const Divider(),
        const SizedBox(height: 8),

        // Items (single purchase receipt)
        if (!widget.isDuesReceipt && items.isNotEmpty) ...[
          Text(
            widget.isUrdu ? 'خریدی گئی اشیاء' : 'Items Purchased',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textDark)),
          const SizedBox(height: 10),
          ...items.map((item) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              Container(
                width: 6, height: 6,
                decoration: const BoxDecoration(
                  color: greenAccent, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  item['vegetable_name'] ?? '—',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textDark)),
                Text(
                  '${toDouble(item['quantity_kg'])}kg × ${fmtRs(toDouble(item['price_per_kg']))}',
                  style: const TextStyle(fontSize: 11, color: textMuted)),
                if (item['vendor_name'] != null)
                  Text(
                    '🏷 ${item['vendor_name']}',
                    style: const TextStyle(fontSize: 10, color: Color(0xFF6366F1))),
              ])),
              Text(
                fmtRs(toDouble(item['line_total'])),
                style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w800, color: textDark)),
            ]),
          )),
          const SizedBox(height: 4),
          const Divider(),
          const SizedBox(height: 10),
        ],

        // Dues receipt breakdown
        if (widget.isDuesReceipt) ...[
          Text(
            widget.isUrdu ? 'واجبات کی تفصیل' : 'Dues Breakdown',
            style: const TextStyle(
              fontSize: 13, fontWeight: FontWeight.w800, color: textDark)),
          const SizedBox(height: 10),
          if (r['previousBalance'] != null)
            _receiptRow(widget.isUrdu ? 'پرانا واجب' : 'Previous Balance',
                fmtRs(toDouble(r['previousBalance']))),
          if (r['newPurchases'] != null)
            _receiptRow(widget.isUrdu ? 'نئی خریداری' : 'New Purchases',
                fmtRs(toDouble(r['newPurchases']))),
          if (r['amountPaidToday'] != null && amtPaid > 0)
            _receiptRow(widget.isUrdu ? 'آج ادا کیا' : 'Paid Today',
                '− ${fmtRs(amtPaid)}', valueColor: greenAccent),
          const SizedBox(height: 6),
          const Divider(),
          const SizedBox(height: 8),
        ],

        // Total
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: outstanding > 0
                  ? [const Color(0xFF991B1B), const Color(0xFFEF4444)]
                  : [greenDark, greenMid]),
            borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            Expanded(child: Text(
              widget.isUrdu ? 'کل باقی رقم' : 'Total Outstanding',
              style: const TextStyle(
                color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600))),
            Text(
              fmtRs(outstanding),
              style: const TextStyle(
                color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
          ]),
        ),
      ]),
    );
  }

  Widget _receiptRow(String label, String value, {Color? valueColor}) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: const TextStyle(fontSize: 12, color: textMuted, fontWeight: FontWeight.w500)),
      Text(value,
          style: TextStyle(
            fontSize: 12,
            color: valueColor ?? textDark,
            fontWeight: FontWeight.w700)),
    ]),
  );

  Widget _actionButtons() => Row(children: [
    Expanded(child: _actionBtn(
      Icons.picture_as_pdf_rounded,
      widget.isUrdu ? 'PDF' : 'PDF',
      const Color(0xFF6366F1),
      _onDownloadPdf,
    )),
    const SizedBox(width: 10),
    Expanded(child: _actionBtn(
      Icons.share_rounded,
      widget.isUrdu ? 'واٹس ایپ' : 'WhatsApp',
      const Color(0xFF25D366),
      _onShareWhatsapp,
    )),
  ]);

  Widget _actionBtn(IconData icon, String label, Color color, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(label,
                style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
          ]),
        ),
      );

  void _onDownloadPdf() {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(widget.isUrdu ? 'PDF بنایا جا رہا ہے...' : 'Generating PDF...'),
      backgroundColor: const Color(0xFF6366F1),
    ));
    // TODO: implement PDF generation with flutter_html_to_pdf or similar
  }

  void _onShareWhatsapp() {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(widget.isUrdu ? 'واٹس ایپ کھل رہا ہے...' : 'Opening WhatsApp...'),
      backgroundColor: const Color(0xFF25D366),
    ));
    // TODO: implement url_launcher with whatsapp deep link
  }

  Widget _errorView() => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.receipt_long_outlined, color: textMuted, size: 44),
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
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ),
      ]),
    ),
  );
}