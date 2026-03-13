// ============================================================
// SABZIDUKAN — CUSTOMER SCREENS
// File 1: customer_dashboard.dart
// Screens: 52 (Dashboard Shell + Home Tab)
// ============================================================
import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../Owner/owner_constants.dart';
import 'customer_purchases.dart';
import 'customer_dues.dart';
import 'customer_profile.dart';

// ─────────────────────────────────────────────────────────────────────────────
// SHARED HELPERS
// ─────────────────────────────────────────────────────────────────────────────
double toDouble(dynamic v) =>
    v == null ? 0.0 : double.tryParse(v.toString()) ?? 0.0;
int toInt(dynamic v) =>
    v == null ? 0 : int.tryParse(v.toString()) ?? 0;

String fmtDate(dynamic v) {
  if (v == null) return '—';
  try {
    final d = DateTime.parse(v.toString());
    return '${d.day.toString().padLeft(2, '0')} ${[
      'Jan','Feb','Mar','Apr','May','Jun',
      'Jul','Aug','Sep','Oct','Nov','Dec'
    ][d.month - 1]} ${d.year}';
  } catch (_) { return v.toString(); }
}

String fmtDateTime(dynamic v) {
  if (v == null) return '—';
  try {
    final d = DateTime.parse(v.toString());
    final h = d.hour > 12 ? d.hour - 12 : (d.hour == 0 ? 12 : d.hour);
    final ampm = d.hour >= 12 ? 'PM' : 'AM';
    return '${fmtDate(v)}  ${h.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')} $ampm';
  } catch (_) { return v.toString(); }
}

String relTime(dynamic v) {
  if (v == null) return '';
  try {
    final d = DateTime.parse(v.toString());
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return fmtDate(v);
  } catch (_) { return ''; }
}

bool isOverdue(dynamic dueDate) {
  if (dueDate == null) return false;
  final d = DateTime.tryParse(dueDate.toString());
  return d != null && d.isBefore(DateTime.now());
}

// Shared section card builder
Widget sectionCard(String title, List<Widget> children) => Container(
  margin: const EdgeInsets.only(bottom: 4),
  padding: const EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
  ),
  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark)),
    const SizedBox(height: 12),
    ...children,
  ]),
);

// Shared row item
Widget rowItem(String label, String value) => Padding(
  padding: const EdgeInsets.only(bottom: 8),
  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
    Text(label, style: const TextStyle(fontSize: 12, color: textMuted, fontWeight: FontWeight.w500)),
    Text(value, style: const TextStyle(fontSize: 12, color: textDark, fontWeight: FontWeight.w700)),
  ]),
);

// Badge widget
Widget statusBadge(String text, Color color) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
  decoration: BoxDecoration(
    color: color.withOpacity(0.12),
    borderRadius: BorderRadius.circular(8),
  ),
  child: Text(text, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
);

// Shared header builder
Widget buildCustomerHeader({
  required BuildContext context,
  required String titleEn,
  required String titleUr,
  required bool isUrdu,
  bool showBack = true,
}) => Container(
  decoration: const BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [greenDark, greenMid],
    ),
  ),
  child: SafeArea(bottom: false, child: Padding(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
    child: Row(children: [
      if (showBack)
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isUrdu ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_rounded,
              color: Colors.white, size: 18,
            ),
          ),
        ),
      if (showBack) const SizedBox(width: 14),
      Expanded(
        child: Text(
          isUrdu ? titleUr : titleEn,
          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ),
    ]),
  )),
);


// ─────────────────────────────────────────────────────────────────────────────
// SCREEN 52 — CUSTOMER DASHBOARD (Shell + Bottom Nav)
// ─────────────────────────────────────────────────────────────────────────────
class CustomerDashboardScreen extends StatefulWidget {
  final bool isUrdu;
  const CustomerDashboardScreen({super.key, this.isUrdu = false});

  @override
  State<CustomerDashboardScreen> createState() => _CustomerDashboardScreenState();
}

class _CustomerDashboardScreenState extends State<CustomerDashboardScreen> {
  int _tab = 0;
  bool _isUrdu = false;
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _isUrdu = widget.isUrdu;
    _loadUnreadCount();
  }

  Future<void> _loadUnreadCount() async {
    final r = await ApiService.getCustomerNotifications();
    if (!mounted) return;
    if (r['success'] == true) {
      final list = List<Map<String, dynamic>>.from(r['data'] ?? []);
      setState(() => _unreadCount = list.where((n) => n['is_read'] == 0).length);
    }
  }

  Widget _buildBody() {
    switch (_tab) {
      case 0:
        return _CustomerHomeTab(
          isUrdu: _isUrdu,
          onNotificationTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => CustomerNotificationScreen(isUrdu: _isUrdu)),
          ).then((_) => _loadUnreadCount()),
        );
      case 1:
        return CustomerPurchaseHistoryScreen(isUrdu: _isUrdu);
      case 2:
        return CustomerDuesScreen(isUrdu: _isUrdu);
      case 3:
        return CustomerProfileScreen(
          isUrdu: _isUrdu,
          onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
        );
      default:
        return const SizedBox();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      (_isUrdu ? 'ہوم' : 'Home', Icons.home_rounded),
      (_isUrdu ? 'خریداری' : 'Purchases', Icons.receipt_long_rounded),
      (_isUrdu ? 'واجبات' : 'Dues', Icons.account_balance_wallet_rounded),
      (_isUrdu ? 'پروفائل' : 'Profile', Icons.person_rounded),
    ];

    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: _buildBody(),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 20,
                offset: const Offset(0, -4),
              )
            ],
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(tabs.length, (i) {
                  final selected = _tab == i;
                  return GestureDetector(
                    onTap: () => setState(() => _tab = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: EdgeInsets.symmetric(
                        horizontal: selected ? 16 : 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? greenAccent.withOpacity(0.12) : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Icon(
                                tabs[i].$2,
                                color: selected ? greenAccent : textMuted,
                                size: 22,
                              ),
                              // Notification dot on Profile tab
                              if (i == 3 && _unreadCount > 0)
                                Positioned(
                                  right: -3, top: -3,
                                  child: Container(
                                    width: 8, height: 8,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFEF4444),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            tabs[i].$1,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: selected ? greenAccent : textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}


// ─────────────────────────────────────────────────────────────────────────────
// HOME TAB — Screen 52 content
// ─────────────────────────────────────────────────────────────────────────────
class _CustomerHomeTab extends StatefulWidget {
  final bool isUrdu;
  final VoidCallback onNotificationTap;
  const _CustomerHomeTab({required this.isUrdu, required this.onNotificationTap});

  @override
  State<_CustomerHomeTab> createState() => _CustomerHomeTabState();
}

class _CustomerHomeTabState extends State<_CustomerHomeTab> {
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic> _dashboard = {};
  List<Map<String, dynamic>> _recent = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    final r = await ApiService.getCustomerDashboard();
    if (!mounted) return;
    if (r['success'] == true) {
      setState(() {
        _dashboard = Map<String, dynamic>.from(r['data'] ?? {});
        _recent = List<Map<String, dynamic>>.from(r['data']?['recentPurchases'] ?? []);
        _isLoading = false;
      });
    } else {
      setState(() { _error = r['message']; _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _dashboard;
    final outstanding = toDouble(d['outstandingBalance']);
    final hasBalance = outstanding > 0;

    return RefreshIndicator(
      color: greenAccent,
      onRefresh: _load,
      child: CustomScrollView(
        slivers: [

          // ── Gradient Header ──────────────────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [greenDark, greenMid],
                ),
              ),
              child: SafeArea(bottom: false, child: Column(children: [

                // Top row: name + notification bell
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(
                        widget.isUrdu ? 'خوش آمدید 👋' : 'Welcome back 👋',
                        style: const TextStyle(color: Colors.white60, fontSize: 12),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        d['fullName'] ?? '—',
                        style: const TextStyle(
                          color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (d['uniqueId'] != null)
                        Text(
                          d['uniqueId'],
                          style: const TextStyle(color: Colors.white54, fontSize: 11),
                        ),
                    ])),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: widget.onNotificationTap,
                      child: Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.notifications_rounded,
                          color: Colors.white, size: 22,
                        ),
                      ),
                    ),
                  ]),
                ),

                const SizedBox(height: 18),

                // ── Balance Card ─────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withOpacity(0.2)),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Text(
                          widget.isUrdu ? 'کل واجبات' : 'Total Outstanding',
                          style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: hasBalance
                                ? const Color(0xFFEF4444).withOpacity(0.2)
                                : greenAccent.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(children: [
                            Icon(
                              hasBalance ? Icons.warning_amber_rounded : Icons.check_circle_rounded,
                              color: hasBalance ? const Color(0xFFEF4444) : greenAccent,
                              size: 12,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              hasBalance
                                  ? (widget.isUrdu ? 'باقی' : 'Pending')
                                  : (widget.isUrdu ? 'صاف' : 'Clear'),
                              style: TextStyle(
                                fontSize: 10, fontWeight: FontWeight.w700,
                                color: hasBalance ? const Color(0xFFEF4444) : greenAccent,
                              ),
                            ),
                          ]),
                        ),
                      ]),
                      const SizedBox(height: 6),
                      Text(
                        fmtRs(outstanding),
                        style: const TextStyle(
                          color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (hasBalance) ...[
                        const SizedBox(height: 8),
                        const Divider(color: Colors.white24, height: 1),
                        const SizedBox(height: 10),
                        Row(children: [
                          _balanceInfoChip(
                            widget.isUrdu ? 'کل خریداری' : 'Total Bought',
                            fmtRs(toDouble(d['totalCreditPurchases'])),
                          ),
                          const SizedBox(width: 12),
                          _balanceInfoChip(
                            widget.isUrdu ? 'کل ادا' : 'Total Paid',
                            fmtRs(toDouble(d['totalPaid'])),
                          ),
                        ]),
                      ],
                    ]),
                  ),
                ),

              ])),
            ),
          ),

          // ── Stats Row ────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(children: [
                _statCard(
                  widget.isUrdu ? 'کل خریداری' : 'Total Purchases',
                  toInt(d['totalPurchases']).toString(),
                  Icons.shopping_bag_rounded,
                  greenAccent,
                ),
                const SizedBox(width: 10),
                _statCard(
                  widget.isUrdu ? 'ادائیگیاں' : 'Payments',
                  toInt(d['totalPayments']).toString(),
                  Icons.payments_rounded,
                  const Color(0xFF6366F1),
                ),
                const SizedBox(width: 10),
                _statCard(
                  widget.isUrdu ? 'واپسی' : 'Returns',
                  toInt(d['totalReturns'] ?? 0).toString(),
                  Icons.undo_rounded,
                  const Color(0xFFF59E0B),
                ),
              ]),
            ),
          ),

          // ── Quick Action Buttons ─────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(children: [
                _quickAction(
                  widget.isUrdu ? 'واجبات' : 'My Dues',
                  Icons.account_balance_wallet_rounded,
                  const Color(0xFFEF4444),
                  () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => CustomerDuesScreen(isUrdu: widget.isUrdu, standalone: true),
                  )),
                ),
                const SizedBox(width: 10),
                _quickAction(
                  widget.isUrdu ? 'خریداری' : 'Purchases',
                  Icons.receipt_long_rounded,
                  const Color(0xFF6366F1),
                  () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => CustomerPurchaseHistoryScreen(isUrdu: widget.isUrdu, standalone: true),
                  )),
                ),
                const SizedBox(width: 10),
                _quickAction(
                  widget.isUrdu ? 'رسید' : 'Receipt',
                  Icons.receipt_rounded,
                  greenAccent,
                  () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => CustomerReceiptScreen(isUrdu: widget.isUrdu, isDuesReceipt: true),
                  )),
                ),
              ]),
            ),
          ),

          // ── Recent Purchases Header ──────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.isUrdu ? 'حالیہ خریداری' : 'Recent Purchases',
                    style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800, color: textDark,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => CustomerPurchaseHistoryScreen(
                        isUrdu: widget.isUrdu, standalone: true),
                    )),
                    child: Text(
                      widget.isUrdu ? 'سب دیکھیں ›' : 'See all ›',
                      style: const TextStyle(
                        fontSize: 12, color: greenAccent, fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Loading / Error / Empty / List ───────────────────────────
          if (_isLoading)
            const SliverToBoxAdapter(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator(color: greenAccent),
                ),
              ),
            )
          else if (_error != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Center(
                  child: Column(children: [
                    const Icon(Icons.wifi_off_rounded, color: textMuted, size: 40),
                    const SizedBox(height: 10),
                    Text(_error!, style: const TextStyle(color: textMuted, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: _load,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        decoration: BoxDecoration(
                          color: greenAccent, borderRadius: BorderRadius.circular(10)),
                        child: Text(
                          widget.isUrdu ? 'دوبارہ کوشش' : 'Retry',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            )
          else if (_recent.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Center(
                  child: Column(children: [
                    Icon(Icons.shopping_bag_outlined, color: textMuted.withOpacity(0.4), size: 48),
                    const SizedBox(height: 12),
                    Text(
                      widget.isUrdu ? 'ابھی تک کوئی خریداری نہیں' : 'No purchases yet',
                      style: const TextStyle(color: textMuted, fontWeight: FontWeight.w600),
                    ),
                  ]),
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (_, i) => _PurchaseTile(
                  purchase: _recent[i],
                  isUrdu: widget.isUrdu,
                  onTap: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => CustomerPurchaseDetailScreen(
                      transactionId: toInt(_recent[i]['id']),
                      isUrdu: widget.isUrdu,
                    ),
                  )),
                ),
                childCount: _recent.length,
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }

  Widget _balanceInfoChip(String label, String value) => Expanded(
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: Colors.white60, fontSize: 10)),
      Text(value, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
    ]),
  );

  Widget _statCard(String label, String value, IconData icon, Color color) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 6),
        Text(value,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color)),
        Text(label,
            style: const TextStyle(fontSize: 10, color: textMuted, fontWeight: FontWeight.w600),
            maxLines: 1, overflow: TextOverflow.ellipsis),
      ]),
    ),
  );

  Widget _quickAction(String label, IconData icon, Color color, VoidCallback onTap) =>
      Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: color.withOpacity(0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withOpacity(0.15)),
            ),
            child: Column(children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 6),
              Text(label,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
                  textAlign: TextAlign.center),
            ]),
          ),
        ),
      );
}


// ─────────────────────────────────────────────────────────────────────────────
// REUSABLE PURCHASE TILE (used in Home + Purchase History)
// ─────────────────────────────────────────────────────────────────────────────
class _PurchaseTile extends StatelessWidget {
  final Map<String, dynamic> purchase;
  final bool isUrdu;
  final VoidCallback onTap;

  const _PurchaseTile({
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
              ? Border.all(color: const Color(0xFFEF4444).withOpacity(0.3))
              : null,
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            // Icon
            Container(
              width: 44, height: 44,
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

            // Summary + date
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                p['items_summary'] ?? (isReturn ? 'Return' : 'Purchase'),
                style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w700, color: textDark),
                maxLines: 2, overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(fmtDate(p['created_at']),
                  style: const TextStyle(fontSize: 11, color: textMuted)),
            ])),

            const SizedBox(width: 8),

            // Amount + badges
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(
                fmtRs(toDouble(p['total_amount'])),
                style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w900, color: textDark),
              ),
              const SizedBox(height: 4),
              Row(children: [
                if (isReturn)
                  statusBadge(isUrdu ? 'واپسی' : 'Return', const Color(0xFFF59E0B))
                else ...[
                  statusBadge(
                    isCredit ? (isUrdu ? 'ادھار' : 'Credit') : (isUrdu ? 'نقد' : 'Cash'),
                    typeColor,
                  ),
                  if (isCredit) ...[
                    const SizedBox(width: 4),
                    statusBadge(
                      isPaid
                          ? (isUrdu ? 'ادا' : 'Paid')
                          : (isUrdu ? 'باقی' : 'Unpaid'),
                      isPaid ? greenAccent : const Color(0xFFF59E0B),
                    ),
                  ],
                ],
              ]),
            ]),
          ]),

          // Overdue warning
          if (overdueFlag) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444).withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(children: [
                const Icon(Icons.warning_amber_rounded,
                    color: Color(0xFFEF4444), size: 13),
                const SizedBox(width: 6),
                Text(
                  '${isUrdu ? '⚠ مدت گزر گئی:' : '⚠ Overdue:'} ${fmtDate(p['due_date'])}',
                  style: const TextStyle(
                    fontSize: 11, color: Color(0xFFEF4444), fontWeight: FontWeight.w700),
                ),
              ]),
            ),
          ] else if (p['due_date'] != null && isCredit && !isPaid) ...[
            const SizedBox(height: 8),
            Row(children: [
              const Icon(Icons.calendar_today_rounded,
                  size: 11, color: Color(0xFFF59E0B)),
              const SizedBox(width: 5),
              Text(
                '${isUrdu ? 'واجب تاریخ:' : 'Due:'} ${fmtDate(p['due_date'])}',
                style: const TextStyle(
                  fontSize: 11, color: Color(0xFFF59E0B), fontWeight: FontWeight.w600),
              ),
            ]),
          ],
        ]),
      ),
    );
  }
}