import 'owner_constants.dart';
// ============================================================
// Screen 08 â€” Manager List Screen
// ============================================================
import 'package:flutter/material.dart';
import 'Manager_Detail_Screen.dart';
import 'Add_Edit_Manager_Screen.dart';

// â”€â”€ SHARED THEME â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
const Color greenDark = Color(0xFF1A3D2B);
const Color greenMid = Color(0xFF2D6A4F);
const Color greenAccent = Color(0xFF40C074);
const Color cream = Color(0xFFF8F5EE);
const Color textDark = Color(0xFF1A2E1F);
const Color textMuted = Color(0xFF7A9E85);

// â”€â”€ MOCK DATA â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
final List<Map<String, dynamic>> mockManagers = [
  {'id': 'MGR001', 'name': 'Ahmed Khan', 'phone': '0312-3456789', 'status': 'active', 'employees': 3, 'sales': 145000, 'joined': 'Jan 2026'},
  {'id': 'MGR002', 'name': 'Usman Ali', 'phone': '0321-9876543', 'status': 'active', 'employees': 2, 'sales': 98000, 'joined': 'Feb 2026'},
  {'id': 'MGR003', 'name': 'Bilal Hassan', 'phone': '0333-1112233', 'status': 'removed', 'employees': 0, 'sales': 45000, 'joined': 'Dec 2025'},
];

final List<Map<String, dynamic>> mockEmployees = [
  {'id': 'EMP001', 'name': 'Kamran Malik', 'manager': 'Ahmed Khan', 'managerId': 'MGR001', 'status': 'active', 'salary': 18000, 'joined': 'Jan 2026'},
  {'id': 'EMP002', 'name': 'Tariq Mehmood', 'manager': 'Ahmed Khan', 'managerId': 'MGR001', 'status': 'active', 'salary': 16000, 'joined': 'Feb 2026'},
  {'id': 'EMP003', 'name': 'Shahid Iqbal', 'manager': 'Usman Ali', 'managerId': 'MGR002', 'status': 'active', 'salary': 15000, 'joined': 'Feb 2026'},
  {'id': 'EMP004', 'name': 'Rizwan Shah', 'manager': 'Bilal Hassan', 'managerId': 'MGR003', 'status': 'removed', 'salary': 14000, 'joined': 'Dec 2025'},
];

final List<Map<String, dynamic>> mockCustomers = [
  {'id': 'CUS001', 'name': 'Karim Store', 'phone': '0300-1234567', 'balance': 8500, 'overdue': true, 'dueDate': '01 Mar 2026'},
  {'id': 'CUS002', 'name': 'Tariq Vegetables', 'phone': '0311-9988776', 'balance': 3200, 'overdue': false, 'dueDate': '15 Mar 2026'},
  {'id': 'CUS003', 'name': 'Hamid Brothers', 'phone': '0322-5544332', 'balance': 0, 'overdue': false, 'dueDate': '-'},
  {'id': 'CUS004', 'name': 'Ali Fresh Mart', 'phone': '0333-6677889', 'balance': 12000, 'overdue': true, 'dueDate': '28 Feb 2026'},
];

final List<Map<String, dynamic>> mockVendors = [
  {'id': 'VND001', 'name': 'Lahore Mandi', 'type': 'registered', 'totalStock': 5000, 'totalSold': 4200, 'remaining': 800, 'commission': 12600, 'payout': 180000},
  {'id': 'VND002', 'name': 'Raza Brothers', 'type': 'registered', 'totalStock': 3000, 'totalSold': 2800, 'remaining': 200, 'commission': 8400, 'payout': 95000},
  {'id': 'VND003', 'name': 'Unknown Vendor', 'type': 'unregistered', 'totalStock': 1000, 'totalSold': 900, 'remaining': 100, 'commission': 2700, 'payout': 40000},
];

String fmtRs(int amount) => 'Rs ${amount.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';

// â”€â”€ SHARED HEADER â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
Widget buildHeader({
  required BuildContext context,
  required String titleEn,
  required String titleUr,
  required bool isUrdu,
  required VoidCallback onLangToggle,
  Widget? action,
}) {
  return Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [greenDark, greenMid]),
    ),
    child: SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Row(children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5)),
              child: Icon(isUrdu ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_rounded, color: Colors.white, size: 18),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(child: Text(isUrdu ? titleUr : titleEn, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800))),
          GestureDetector(
            onTap: onLangToggle,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5)),
              child: Text(isUrdu ? 'EN' : 'Ø§Ø±Ø¯Ùˆ', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ),
          if (action != null) ...[const SizedBox(width: 10), action],
        ]),
      ),
    ),
  );
}

// ============================================================
// SCREEN 08 â€” Manager List
// ============================================================
class ManagerListScreen extends StatefulWidget {
  const ManagerListScreen({super.key});
  @override
  State<ManagerListScreen> createState() => _ManagerListScreenState();
}

class _ManagerListScreenState extends State<ManagerListScreen> {
  bool _isUrdu = false;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(
            context: context,
            titleEn: 'Manager List',
            titleUr: 'Ù…ÛŒÙ†ÛŒØ¬Ø± Ú©ÛŒ ÙÛØ±Ø³Øª',
            isUrdu: _isUrdu,
            onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
            action: GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddEditManagerScreen(isUrdu: _isUrdu))),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(color: greenAccent, borderRadius: BorderRadius.circular(20)),
                child: Row(children: [
                  const Icon(Icons.add_rounded, color: Colors.white, size: 16),
                  const SizedBox(width: 4),
                  Text(_isUrdu ? 'Ø´Ø§Ù…Ù„ Ú©Ø±ÛŒÚº' : 'Add', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: mockManagers.length,
              itemBuilder: (_, i) {
                final m = mockManagers[i];
                final isActive = m['status'] == 'active';
                return GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ManagerDetailScreen(manager: m, isUrdu: _isUrdu))),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 3))],
                    ),
                    child: Row(children: [
                      Container(
                        width: 48, height: 48,
                        decoration: BoxDecoration(
                          color: isActive ? greenAccent.withOpacity(0.12) : Colors.grey.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Center(child: Text(m['name'].toString().substring(0, 1), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: isActive ? greenAccent : Colors.grey))),
                      ),
                      const SizedBox(width: 14),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Text(m['name'], style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textDark)),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: isActive ? greenAccent.withOpacity(0.12) : Colors.red.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              isActive ? (_isUrdu ? 'ÙØ¹Ø§Ù„' : 'Active') : (_isUrdu ? 'ÛÙ¹Ø§ÛŒØ§ Ú¯ÛŒØ§' : 'Removed'),
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: isActive ? greenAccent : Colors.red),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 3),
                        Text(m['id'], style: const TextStyle(fontSize: 12, color: textMuted, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 3),
                        Row(children: [
                          Icon(Icons.people_rounded, size: 12, color: textMuted),
                          const SizedBox(width: 4),
                          Text('${m['employees']} ${_isUrdu ? 'Ù…Ù„Ø§Ø²Ù…ÛŒÙ†' : 'employees'}', style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
                          const SizedBox(width: 12),
                          Icon(Icons.trending_up_rounded, size: 12, color: textMuted),
                          const SizedBox(width: 4),
                          Text(fmtRs(m['sales']), style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
                        ]),
                      ])),
                      const Icon(Icons.chevron_right_rounded, color: textMuted),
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

