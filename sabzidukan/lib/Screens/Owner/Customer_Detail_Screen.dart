import 'owner_constants.dart';
import 'package:flutter/material.dart';


// ============================================================
// SCREEN 14 â€” Customer Detail (Owner View)
// ============================================================
class CustomerDetailScreen extends StatefulWidget {
  final Map<String, dynamic> customer;
  final bool isUrdu;
  const CustomerDetailScreen({super.key, required this.customer, this.isUrdu = false});
  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  late bool _isUrdu;
  @override
  void initState() { super.initState(); _isUrdu = widget.isUrdu; }

  final List<Map<String, dynamic>> txns = [
    {'type': 'sale', 'item': 'Tomatoes 10kg', 'amount': 2500, 'paid': 2500, 'credit': 0, 'date': '10 Mar 2026'},
    {'type': 'credit', 'item': 'Potatoes 20kg', 'amount': 3200, 'paid': 0, 'credit': 3200, 'date': '08 Mar 2026'},
    {'type': 'payment', 'item': 'Payment received', 'amount': 1500, 'paid': 1500, 'credit': 0, 'date': '05 Mar 2026'},
    {'type': 'sale', 'item': 'Onions 15kg', 'amount': 1800, 'paid': 1800, 'credit': 0, 'date': '03 Mar 2026'},
  ];

  @override
  Widget build(BuildContext context) {
    final c = widget.customer;
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'Customer Detail', titleUr: 'Ú¯Ø§ÛÚ© Ú©ÛŒ ØªÙØµÛŒÙ„', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          Expanded(child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)]),
                child: Column(children: [
                  Row(children: [
                    Container(width: 56, height: 56, decoration: BoxDecoration(color: greenAccent.withOpacity(0.15), borderRadius: BorderRadius.circular(16)), child: Center(child: Text(c['name'].toString().substring(0, 1), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: greenAccent)))),
                    const SizedBox(width: 14),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(c['name'], style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: textDark)),
                      Text('${c['id']} â€¢ ${c['phone']}', style: const TextStyle(fontSize: 12, color: textMuted, fontWeight: FontWeight.w600)),
                    ])),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text(c['balance'] > 0 ? fmtRs(c['balance']) : (_isUrdu ? 'Ú©Ù„ÛŒØ¦Ø±' : 'Clear'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: c['balance'] > 0 ? const Color(0xFFEF4444) : greenAccent)),
                      Text(_isUrdu ? 'Ø¨Ù‚Ø§ÛŒØ§ Ø±Ù‚Ù…' : 'Outstanding', style: const TextStyle(fontSize: 10, color: textMuted)),
                    ]),
                  ]),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: cream, borderRadius: BorderRadius.circular(14)),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                      _miniStat(_isUrdu ? 'Ø¢Ø®Ø±ÛŒ Ø®Ø±ÛŒØ¯Ø§Ø±ÛŒ' : 'Last Purchase', '10 Mar'),
                      _miniStat(_isUrdu ? 'Ø§Ø¯Ø§Ø¦ÛŒÚ¯ÛŒ Ú©ÛŒ ØªØ§Ø±ÛŒØ®' : 'Due Date', c['dueDate']),
                      _miniStat(_isUrdu ? 'Ú©Ù„ Ø®Ø±ÛŒØ¯Ø§Ø±ÛŒ' : 'Total Purchases', 'Rs 9,000'),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: 14),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(_isUrdu ? 'Ù„ÛŒÙ† Ø¯ÛŒÙ† Ú©ÛŒ ØªØ§Ø±ÛŒØ®' : 'Transaction History', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textDark)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: greenAccent, borderRadius: BorderRadius.circular(20)),
                  child: Text(_isUrdu ? 'Ø±Ø³ÛŒØ¯ Ø¨Ù†Ø§Ø¦ÛŒÚº' : 'Receipt', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              ]),
              const SizedBox(height: 10),
              ...txns.map((t) => _txnRow(t)),
              const SizedBox(height: 30),
            ]),
          )),
        ]),
      ),
    );
  }

  Widget _miniStat(String label, String value) => Column(children: [
    Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textDark)),
    Text(label, style: const TextStyle(fontSize: 10, color: textMuted, fontWeight: FontWeight.w600)),
  ]);

  Widget _txnRow(Map<String, dynamic> t) {
    final isCredit = t['type'] == 'credit';
    final isPayment = t['type'] == 'payment';
    final color = isPayment ? greenAccent : (isCredit ? const Color(0xFFF59E0B) : textDark);
    final icon = isPayment ? Icons.payments_rounded : (isCredit ? Icons.credit_card_rounded : Icons.shopping_cart_rounded);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)]),
      child: Row(children: [
        Container(width: 36, height: 36, decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)), child: Center(child: Icon(icon, color: color, size: 18))),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t['item'], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textDark)),
          Text(t['date'], style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
        ])),
        Text(fmtRs(t['amount']), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color)),
      ]),
    );
  }
}
