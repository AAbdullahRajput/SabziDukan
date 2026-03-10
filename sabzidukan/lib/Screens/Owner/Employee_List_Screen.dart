import 'owner_constants.dart';
import 'package:flutter/material.dart';
import 'Employee_Detail_Screen.dart';

// ============================================================
// SCREEN 11 â€” Employee List (Owner View)
// ============================================================
class EmployeeListScreen extends StatefulWidget {
  const EmployeeListScreen({super.key});
  @override
  State<EmployeeListScreen> createState() => _EmployeeListScreenState();
}

class _EmployeeListScreenState extends State<EmployeeListScreen> {
  bool _isUrdu = false;
  String _filterManager = 'All';

  List<Map<String, dynamic>> get filtered => _filterManager == 'All'
      ? mockEmployees
      : mockEmployees.where((e) => e['manager'] == _filterManager).toList();

  @override
  Widget build(BuildContext context) {
    final managers = ['All', ...mockManagers.map((m) => m['name'] as String)];
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'All Employees', titleUr: 'ØªÙ…Ø§Ù… Ù…Ù„Ø§Ø²Ù…ÛŒÙ†', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: managers.map((mgr) {
                  final sel = _filterManager == mgr;
                  return GestureDetector(
                    onTap: () => setState(() => _filterManager = mgr),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: sel ? greenAccent : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: sel ? greenAccent : const Color(0xFFE8EFE9), width: 1.5),
                      ),
                      child: Text(mgr == 'All' ? (_isUrdu ? 'Ø³Ø¨' : 'All') : mgr, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: sel ? Colors.white : textMuted)),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: filtered.length,
              itemBuilder: (_, i) {
                final e = filtered[i];
                final isActive = e['status'] == 'active';
                return GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EmployeeDetailScreen(employee: e, isUrdu: _isUrdu))),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)]),
                    child: Row(children: [
                      Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(color: isActive ? greenAccent.withOpacity(0.12) : Colors.grey.withOpacity(0.1), borderRadius: BorderRadius.circular(13)),
                        child: Center(child: Text(e['name'].toString().substring(0, 1), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: isActive ? greenAccent : Colors.grey))),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(e['name'], style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark)),
                        Text('${e['id']} â€¢ ${e['manager']}', style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
                      ])),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: isActive ? greenAccent.withOpacity(0.12) : Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                          child: Text(isActive ? (_isUrdu ? 'ÙØ¹Ø§Ù„' : 'Active') : (_isUrdu ? 'ÛÙ¹Ø§ÛŒØ§' : 'Removed'), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: isActive ? greenAccent : Colors.red)),
                        ),
                        const SizedBox(height: 4),
                        Text(fmtRs(e['salary']), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: textDark)),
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

