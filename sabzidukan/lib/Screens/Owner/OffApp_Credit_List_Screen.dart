import 'owner_constants.dart';
import 'package:flutter/material.dart';
import 'OffApp_Credit_Detail_Screen.dart'; 

// ============================================================
// SCREEN 15 â€” Off-App Credit Customer List
// ============================================================
class OffAppCreditListScreen extends StatefulWidget {
  const OffAppCreditListScreen({super.key});
  @override
  State<OffAppCreditListScreen> createState() => _OffAppCreditListScreenState();
}

class _OffAppCreditListScreenState extends State<OffAppCreditListScreen> {
  bool _isUrdu = false;

  final List<Map<String, dynamic>> offApp = [
    {'name': 'Hussain Dera Wala', 'amount': 5600, 'date': '09 Mar 2026', 'manager': 'Ahmed Khan'},
    {'name': 'Gul Mohammad', 'amount': 2200, 'date': '07 Mar 2026', 'manager': 'Usman Ali'},
    {'name': 'Pathan Store', 'amount': 8900, 'date': '05 Mar 2026', 'manager': 'Ahmed Khan'},
  ];

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'Off-App Credit Customers', titleUr: 'Ø¨ØºÛŒØ± Ø§ÛŒÙ¾ Ø§Ø¯Ú¾Ø§Ø± Ú¯Ø§ÛÚ©', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFFFFFBEB), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.4), width: 1.5)),
              child: Row(children: [
                const Icon(Icons.info_outline_rounded, color: Color(0xFFF59E0B), size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(_isUrdu ? 'ÛŒÛ ÙˆÛ Ú¯Ø§ÛÚ© ÛÛŒÚº Ø¬Ùˆ Ø§ÛŒÙ¾ Ù¾Ø± Ø±Ø¬Ø³Ù¹Ø± Ù†ÛÛŒÚº' : 'These customers are not registered on the app', style: const TextStyle(fontSize: 12, color: Color(0xFFF59E0B), fontWeight: FontWeight.w600))),
              ]),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: offApp.length,
              itemBuilder: (_, i) {
                final o = offApp[i];
                return GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => OffAppCreditDetailScreen(record: o, isUrdu: _isUrdu))),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)]),
                    child: Row(children: [
                      Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(color: const Color(0xFFF59E0B).withOpacity(0.12), borderRadius: BorderRadius.circular(13)),
                        child: Center(child: Text(o['name'].toString().substring(0, 1), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFFF59E0B)))),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Text(o['name'], style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark)),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: const Color(0xFFF59E0B).withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
                            child: Text(_isUrdu ? 'Ø§ÛŒÙ¾ Ù¾Ø± Ù†ÛÛŒÚº' : 'Not on App', style: const TextStyle(color: Color(0xFFF59E0B), fontSize: 9, fontWeight: FontWeight.w700)),
                          ),
                        ]),
                        Text('${_isUrdu ? 'Ù…ÛŒÙ†ÛŒØ¬Ø±' : 'Manager'}: ${o['manager']} â€¢ ${o['date']}', style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
                      ])),
                      Text(fmtRs(o['amount']), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFFEF4444))),
                    ]),
                  ),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}
