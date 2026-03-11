import 'package:flutter/material.dart';
import 'owner_constants.dart';

// ============================================================
// SCREEN 17 — All Sales Records
// ============================================================
class AllSalesScreen extends StatefulWidget {
  const AllSalesScreen({super.key});
  @override
  State<AllSalesScreen> createState() => _AllSalesScreenState();
}

class _AllSalesScreenState extends State<AllSalesScreen> {
  bool _isUrdu = false;
  String _filterType = 'All';

  final List<Map<String, dynamic>> sales = [
    {'item': 'Tomatoes 10kg', 'manager': 'Ahmed', 'customer': 'Karim Store', 'amount': 2500, 'type': 'cash', 'date': '11 Mar 2026', 'time': '10:45 AM'},
    {'item': 'Potatoes 20kg', 'manager': 'Usman', 'customer': 'Tariq Veg', 'amount': 3200, 'type': 'credit', 'date': '11 Mar 2026', 'time': '09:30 AM'},
    {'item': 'Onions 15kg', 'manager': 'Ahmed', 'customer': 'Ali Mart', 'amount': 1800, 'type': 'cash', 'date': '10 Mar 2026', 'time': '04:15 PM'},
    {'item': 'Spinach 5kg', 'manager': 'Usman', 'customer': 'Hamid Bros', 'amount': 900, 'type': 'cash', 'date': '10 Mar 2026', 'time': '02:00 PM'},
    {'item': 'Carrots 8kg', 'manager': 'Ahmed', 'customer': 'Karim Store', 'amount': 1200, 'type': 'credit', 'date': '09 Mar 2026', 'time': '11:20 AM'},
  ];

  List<Map<String, dynamic>> get filtered => _filterType == 'All'
      ? sales
      : sales.where((s) => s['type'] == _filterType.toLowerCase()).toList();

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(
            context: context,
            titleEn: 'All Sales Records',
            titleUr: 'تمام فروخت ریکارڈ',
            isUrdu: _isUrdu,
            onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
          ),

          // Filter chips
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(children: [
              ...['All', 'Cash', 'Credit'].map((f) {
                final sel = _filterType == f;
                String label = f;
                if (_isUrdu) {
                  label = f == 'All' ? 'سب' : f == 'Cash' ? 'نقد' : 'ادھار';
                }
                return GestureDetector(
                  onTap: () => setState(() => _filterType = f),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                    decoration: BoxDecoration(
                      color: sel ? greenAccent : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: sel ? greenAccent : const Color(0xFFE8EFE9), width: 1.5),
                    ),
                    child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: sel ? Colors.white : textMuted)),
                  ),
                );
              }),
            ]),
          ),
          const SizedBox(height: 10),

          // Sales list
          Expanded(
            child: filtered.isEmpty
                ? Center(child: Text(_isUrdu ? 'کوئی ریکارڈ نہیں' : 'No records found', style: const TextStyle(color: textMuted, fontWeight: FontWeight.w600)))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final s = filtered[i];
                      final isCash = s['type'] == 'cash';
                      final color = isCash ? greenAccent : const Color(0xFFF59E0B);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)],
                        ),
                        child: Row(children: [
                          Container(
                            width: 42, height: 42,
                            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(13)),
                            child: Center(child: Icon(isCash ? Icons.payments_rounded : Icons.credit_card_rounded, color: color, size: 20)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(s['item'], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textDark)),
                            Text('${s['customer']} • ${s['manager']}', style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
                            Text('${s['date']}  ${s['time']}', style: const TextStyle(fontSize: 10, color: textMuted, fontWeight: FontWeight.w600)),
                          ])),
                          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                            Text(fmtRs(s['amount']), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: textDark)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
                              child: Text(
                                _isUrdu ? (isCash ? 'نقد' : 'ادھار') : (isCash ? 'Cash' : 'Credit'),
                                style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: color),
                              ),
                            ),
                          ]),
                        ]),
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }
}

// ============================================================
// SCREEN 21 — Activity Log
// ============================================================
class ActivityLogScreen extends StatefulWidget {
  const ActivityLogScreen({super.key});
  @override
  State<ActivityLogScreen> createState() => _ActivityLogScreenState();
}

class _ActivityLogScreenState extends State<ActivityLogScreen> {
  bool _isUrdu = false;
  String _filterMgr = 'All';

  final List<Map<String, dynamic>> logs = [
    {'manager': 'Ahmed Khan', 'action': 'Sale recorded',     'urdu': 'فروخت درج',       'before': '',             'after': 'Rs 3,200',       'date': '11 Mar 2026', 'time': '10:45 AM', 'type': 'sale'},
    {'manager': 'Ahmed Khan', 'action': 'Customer edited',   'urdu': 'گاہک میں ترمیم', 'before': 'Balance: 5000', 'after': 'Balance: 3200', 'date': '11 Mar 2026', 'time': '09:30 AM', 'type': 'edit'},
    {'manager': 'Usman Ali',  'action': 'Credit given',      'urdu': 'ادھار دیا',       'before': '',             'after': 'Rs 1,800',       'date': '10 Mar 2026', 'time': '04:15 PM', 'type': 'credit'},
    {'manager': 'Usman Ali',  'action': 'Stock updated',     'urdu': 'اسٹاک اپ ڈیٹ',  'before': '50kg',         'after': '80kg',            'date': '10 Mar 2026', 'time': '02:00 PM', 'type': 'stock'},
    {'manager': 'Ahmed Khan', 'action': 'Payment collected', 'urdu': 'ادائیگی وصول',   'before': '',             'after': 'Rs 5,000',       'date': '09 Mar 2026', 'time': '11:00 AM', 'type': 'sale'},
  ];

  List<Map<String, dynamic>> get filtered => _filterMgr == 'All'
      ? logs
      : logs.where((l) => l['manager'] == _filterMgr).toList();

  Color _typeColor(String type) {
    switch (type) {
      case 'sale': return greenAccent;
      case 'credit': return const Color(0xFFF59E0B);
      case 'edit': return const Color(0xFF3B82F6);
      case 'stock': return const Color(0xFF8B5CF6);
      default: return textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final managers = ['All', ...mockManagers.map((m) => m['name'] as String)];
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(
            context: context,
            titleEn: 'Activity Log',
            titleUr: 'سرگرمی لاگ',
            isUrdu: _isUrdu,
            onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
          ),

          // Manager filter chips
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: managers.map((m) {
                  final sel = _filterMgr == m;
                  return GestureDetector(
                    onTap: () => setState(() => _filterMgr = m),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: sel ? greenAccent : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: sel ? greenAccent : const Color(0xFFE8EFE9), width: 1.5),
                      ),
                      child: Text(
                        m == 'All' ? (_isUrdu ? 'سب' : 'All') : m,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: sel ? Colors.white : textMuted),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Log list
          Expanded(
            child: filtered.isEmpty
                ? Center(child: Text(_isUrdu ? 'کوئی سرگرمی نہیں' : 'No activity found', style: const TextStyle(color: textMuted, fontWeight: FontWeight.w600)))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final l = filtered[i];
                      final color = _typeColor(l['type']);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)],
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                            const SizedBox(width: 10),
                            Expanded(child: Text(
                              _isUrdu ? l['urdu'] : l['action'],
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textDark),
                            )),
                            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                              Text(l['date'], style: const TextStyle(fontSize: 10, color: textMuted, fontWeight: FontWeight.w600)),
                              Text(l['time'], style: const TextStyle(fontSize: 10, color: textMuted, fontWeight: FontWeight.w600)),
                            ]),
                          ]),
                          const SizedBox(height: 6),
                          Padding(
                            padding: const EdgeInsets.only(left: 20),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                const Icon(Icons.manage_accounts_rounded, size: 12, color: textMuted),
                                const SizedBox(width: 4),
                                Text(l['manager'], style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
                              ]),
                              if ((l['before'] as String).isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Row(children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                                    child: Text('${_isUrdu ? 'پہلے' : 'Before'}: ${l['before']}', style: const TextStyle(fontSize: 10, color: Colors.red, fontWeight: FontWeight.w700)),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(Icons.arrow_forward_rounded, size: 12, color: textMuted),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(color: greenAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                                    child: Text('${_isUrdu ? 'بعد' : 'After'}: ${l['after']}', style: const TextStyle(fontSize: 10, color: greenAccent, fontWeight: FontWeight.w700)),
                                  ),
                                ]),
                              ] else if ((l['after'] as String).isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                                  child: Text(l['after'], style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
                                ),
                              ],
                            ]),
                          ),
                        ]),
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }
}

// ============================================================
// SCREEN 20 — Daily Report
// ============================================================
class DailyReportScreen extends StatefulWidget {
  const DailyReportScreen({super.key});
  @override
  State<DailyReportScreen> createState() => _DailyReportScreenState();
}

class _DailyReportScreenState extends State<DailyReportScreen> {
  bool _isUrdu = false;
  String _selectedDate = '11 Mar 2026';

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(
            context: context,
            titleEn: 'Daily Report',
            titleUr: 'روزانہ رپورٹ',
            isUrdu: _isUrdu,
            onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
          ),
          Expanded(child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(children: [

              // Date picker row
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
                ),
                child: Row(children: [
                  const Icon(Icons.calendar_today_rounded, color: greenAccent, size: 20),
                  const SizedBox(width: 10),
                  Text(_selectedDate, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textDark)),
                  const Spacer(),
                  GestureDetector(
                    onTap: () async {
                      final d = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime(2025),
                        lastDate: DateTime.now(),
                      );
                      if (d != null) {
                        final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
                        setState(() => _selectedDate = '${d.day} ${months[d.month - 1]} ${d.year}');
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: greenAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                      child: Text(_isUrdu ? 'تاریخ بدلیں' : 'Change Date', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: greenAccent)),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 14),

              _sectionCard(_isUrdu ? 'فروخت کا خلاصہ' : 'Sales Summary', [
                _rowItem(_isUrdu ? 'کل فروخت' : 'Total Sales', 'Rs 45,800'),
                _rowItem(_isUrdu ? 'نقد وصولی' : 'Cash Collected', 'Rs 32,500'),
                _rowItem(_isUrdu ? 'ادھار دیا' : 'Credit Given', 'Rs 13,300'),
                _rowItem(_isUrdu ? 'کل آرڈر' : 'Total Orders', '24'),
              ]),
              const SizedBox(height: 12),

              _sectionCard(_isUrdu ? 'سبزی وار تفصیل' : 'Vegetable-wise Breakdown', [
                _rowItem('Tomatoes', 'Rs 12,500 • 50kg'),
                _rowItem('Potatoes', 'Rs 9,600 • 80kg'),
                _rowItem('Onions', 'Rs 7,200 • 60kg'),
                _rowItem('Carrots', 'Rs 4,800 • 40kg'),
                _rowItem(_isUrdu ? 'دیگر' : 'Others', 'Rs 11,700'),
              ]),
              const SizedBox(height: 12),

              _sectionCard(_isUrdu ? 'وینڈر خلاصہ' : 'Vendor Summary', [
                _rowItem('Lahore Mandi', '120kg supplied'),
                _rowItem('Raza Brothers', '80kg supplied'),
              ]),
              const SizedBox(height: 12),

              _sectionCard(_isUrdu ? 'مینیجر سرگرمی' : 'Manager Activity Summary', [
                _rowItem('Ahmed Khan', '14 transactions'),
                _rowItem('Usman Ali', '10 transactions'),
              ]),
              const SizedBox(height: 20),

              // Action buttons
              Row(children: [
                Expanded(child: ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: Text(_isUrdu ? 'PDF ڈاؤن لوڈ' : 'Download PDF', style: const TextStyle(fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: greenAccent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                )),
                const SizedBox(width: 12),
                Expanded(child: ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: Text(_isUrdu ? 'واٹس ایپ شیئر' : 'WhatsApp Share', style: const TextStyle(fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF25D366),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                )),
              ]),
              const SizedBox(height: 30),
            ]),
          )),
        ]),
      ),
    );
  }

  Widget _sectionCard(String title, List<Widget> rows) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 3))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark)),
        const SizedBox(height: 12),
        ...rows,
      ]),
    );
  }

  Widget _rowItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: const TextStyle(fontSize: 13, color: textMuted, fontWeight: FontWeight.w600)),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textDark)),
      ]),
    );
  }
}