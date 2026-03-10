import 'owner_constants.dart';
import 'package:flutter/material.dart';
import 'Customer_Detail_Screen.dart';


// ============================================================
// SCREEN 13 â€” Customer List (Owner View)
// ============================================================
class CustomerListScreen extends StatefulWidget {
  const CustomerListScreen({super.key});
  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen> {
  bool _isUrdu = false;
  final _searchCtrl = TextEditingController();
  String _search = '';

  List<Map<String, dynamic>> get filtered => mockCustomers.where((c) =>
    c['name'].toString().toLowerCase().contains(_search.toLowerCase()) ||
    c['id'].toString().toLowerCase().contains(_search.toLowerCase()) ||
    c['phone'].toString().contains(_search)
  ).toList();

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'All Customers', titleUr: 'ØªÙ…Ø§Ù… Ú¯Ø§ÛÚ©', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _search = v),
              decoration: InputDecoration(
                hintText: _isUrdu ? 'Ù†Ø§Ù…ØŒ ÙÙˆÙ†ØŒ ÛŒØ§ Ø¢Ø¦ÛŒ ÚˆÛŒ Ø³Û’ ØªÙ„Ø§Ø´ Ú©Ø±ÛŒÚº' : 'Search by name, phone or ID...',
                hintStyle: const TextStyle(color: Color(0xFFB5CBB9), fontSize: 13),
                prefixIcon: const Icon(Icons.search_rounded, color: textMuted, size: 20),
                filled: true, fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE8EFE9), width: 2)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE8EFE9), width: 2)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: greenAccent, width: 2)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: filtered.length,
              itemBuilder: (_, i) {
                final c = filtered[i];
                final isOverdue = c['overdue'] as bool;
                return GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CustomerDetailScreen(customer: c, isUrdu: _isUrdu))),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isOverdue ? const Color(0xFFFEF2F2) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: isOverdue ? const Color(0xFFEF4444).withOpacity(0.3) : const Color(0xFFE8EFE9), width: 1.5),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)],
                    ),
                    child: Row(children: [
                      Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(color: isOverdue ? const Color(0xFFEF4444).withOpacity(0.12) : greenAccent.withOpacity(0.12), borderRadius: BorderRadius.circular(13)),
                        child: Center(child: Text(c['name'].toString().substring(0, 1), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: isOverdue ? const Color(0xFFEF4444) : greenAccent))),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Text(c['name'], style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark)),
                          if (isOverdue) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(color: const Color(0xFFEF4444), borderRadius: BorderRadius.circular(10)),
                              child: Text(_isUrdu ? 'ÙˆØ§Ø¬Ø¨' : 'Overdue', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ]),
                        Text('${c['id']} â€¢ ${c['phone']}', style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
                      ])),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text(c['balance'] > 0 ? fmtRs(c['balance']) : (_isUrdu ? 'Ú©Ù„ÛŒØ¦Ø±' : 'Clear'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: c['balance'] > 0 ? const Color(0xFFEF4444) : greenAccent)),
                        Text(_isUrdu ? 'Ø¨Ù‚Ø§ÛŒØ§' : 'Balance', style: const TextStyle(fontSize: 10, color: textMuted, fontWeight: FontWeight.w600)),
                      ]),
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
