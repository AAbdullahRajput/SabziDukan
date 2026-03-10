import 'owner_constants.dart';
import 'package:flutter/material.dart';


// ============================================================
// SCREEN 17 â€” All Sales Records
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
    {'item': 'Tomatoes 10kg', 'manager': 'Ahmed', 'customer': 'Karim Store', 'amount': 2500, 'type': 'cash', 'date': '10 Mar 2026', 'time': '10:45 AM'},
    {'item': 'Potatoes 20kg', 'manager': 'Usman', 'customer': 'Tariq Veg', 'amount': 3200, 'type': 'credit', 'date': '10 Mar 2026', 'time': '09:30 AM'},
    {'item': 'Onions 15kg', 'manager': 'Ahmed', 'customer': 'Ali Mart', 'amount': 1800, 'type': 'cash', 'date': '09 Mar 2026', 'time': '04:15 PM'},
    {'item': 'Spinach 5kg', 'manager': 'Usman', 'customer': 'Hamid Bros', 'amount': 900, 'type': 'cash', 'date': '09 Mar 2026', 'time': '02:00 PM'},
    {'item': 'Carrots 8kg', 'manager': 'Ahmed', 'customer': 'Karim Store', 'amount': 1200, 'type': 'credit', 'date': '08 Mar 2026', 'time': '11:20 AM'},
  ];

  List<Map<String, dynamic>> get filtered => _filterType == 'All' ? sales : sales.where((s) => s['type'] == _filterType.toLowerCase()).toList();

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'All Sales Records', titleUr: 'ØªÙ…Ø§Ù… ÙØ±ÙˆØ®Øª Ø±ÛŒÚ©Ø§Ø±Úˆ', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(children: [
              ...['All', 'Cash', 'Credit'].map((f) {
                final sel = _filterType == f;
                return GestureDetector(
                  onTap: () => setState(() => _filterType = f),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                    decoration: BoxDecoration(color: sel ? greenAccent : Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: sel ? greenAccent : const Color(0xFFE8EFE9), width: 1.5)),
                    child: Text(_isUrdu ? (f == 'All' ? 'Ø³Ø¨' : f == 'Cash' ? 'Ù†Ù‚Ø¯' : 'Ø§Ø¯Ú¾Ø§Ø±') : f, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: sel ? Colors.white : textMuted)),
                  ),
                );
              }),
            ]),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: filtered.length,
              itemBuilder: (_, i) {
                final s = filtered[i];
                final isCash = s['type'] == 'cash';
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)]),
                  child: Row(children: [
                    Container(
                      width: 42, height: 42,
                      decoration: BoxDecoration(color: isCash ? greenAccent.withOpacity(0.12) : const Color(0xFFF59E0B).withOpacity(0.12), borderRadius: BorderRadius.circular(13)),
                      child: Center(child: Icon(isCash ? Icons.payments_rounded : Icons.credit_card_rounded, color: isCash ? greenAccent : const Color(0xFFF59E0B), size: 20)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(s['item'], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textDark)),
                      Text('${s['customer']} â€¢ ${s['manager']}', style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
                      Text('${s['date']} ${s['time']}', style: const TextStyle(fontSize: 10, color: textMuted, fontWeight: FontWeight.w600)),
                    ])),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text(fmtRs(s['amount']), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: textDark)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(color: isCash ? greenAccent.withOpacity(0.12) : const Color(0xFFF59E0B).withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
                        child: Text(_isUrdu ? (isCash ? 'Ù†Ù‚Ø¯' : 'Ø§Ø¯Ú¾Ø§Ø±') : (isCash ? 'Cash' : 'Credit'), style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: isCash ? greenAccent : const Color(0xFFF59E0B))),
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
