import 'owner_constants.dart';
import 'package:flutter/material.dart';

// â”€â”€ CONSTANTS â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
const Color greenDark = Color(0xFF1A3D2B);
const Color greenMid = Color(0xFF2D6A4F);
const Color greenAccent = Color(0xFF40C074);
const Color cream = Color(0xFFF8F5EE);
const Color textDark = Color(0xFF1A2E1F);
const Color textMuted = Color(0xFF7A9E85);

// â”€â”€ MOCK DATA â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
final List<Map<String, dynamic>> mockManagers = [
  {'id': 'MGR001', 'name': 'Ahmed Khan', 'phone': '0312-3456789', 'status': 'active', 'employees': 3, 'sales': 145000, 'joined': 'Jan 2026'},
  {'id': 'MGR002', 'name': 'Usman Ali', 'phone': '0321-9876543', 'status': 'active', 'employees': 2, 'sales': 98000, 'joined': 'Feb 2026'},
  {'id': 'MGR003', 'name': 'Bilal Hassan', 'phone': '0333-1112233', 'status': 'removed', 'employees': 0, 'sales': 45000, 'joined': 'Dec 2025'},
];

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
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [greenDark, greenMid],
      ),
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
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5),
              ),
              child: Icon(
                isUrdu ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_rounded,
                color: Colors.white, size: 18,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              isUrdu ? titleUr : titleEn,
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
          GestureDetector(
            onTap: onLangToggle,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5),
              ),
              child: Text(
                isUrdu ? 'EN' : 'Ø§Ø±Ø¯Ùˆ',
                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          if (action != null) ...[const SizedBox(width: 10), action],
        ]),
      ),
    ),
  );
}

// ============================================================
// SCREEN 21 â€” Activity Log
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
    {'manager': 'Ahmed Khan', 'action': 'Sale recorded', 'urdu': 'ÙØ±ÙˆØ®Øª Ø¯Ø±Ø¬', 'before': '', 'after': 'Rs 3,200', 'date': '10 Mar 2026', 'time': '10:45 AM', 'type': 'sale'},
    {'manager': 'Ahmed Khan', 'action': 'Customer edited', 'urdu': 'Ú¯Ø§ÛÚ© Ù…ÛŒÚº ØªØ±Ù…ÛŒÙ…', 'before': 'Balance: 5000', 'after': 'Balance: 3200', 'date': '10 Mar 2026', 'time': '09:30 AM', 'type': 'edit'},
    {'manager': 'Usman Ali', 'action': 'Credit given', 'urdu': 'Ø§Ø¯Ú¾Ø§Ø± Ø¯ÛŒØ§', 'before': '', 'after': 'Rs 1,800', 'date': '09 Mar 2026', 'time': '04:15 PM', 'type': 'credit'},
    {'manager': 'Usman Ali', 'action': 'Stock updated', 'urdu': 'Ø§Ø³Ù¹Ø§Ú© Ø§Ù¾ ÚˆÛŒÙ¹', 'before': '50kg', 'after': '80kg', 'date': '09 Mar 2026', 'time': '02:00 PM', 'type': 'stock'},
  ];

  List<Map<String, dynamic>> get filtered => _filterMgr == 'All'
      ? logs
      : logs.where((l) => l['manager'] == _filterMgr).toList();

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
            titleUr: 'Ø³Ø±Ú¯Ø±Ù…ÛŒ Ù„Ø§Ú¯',
            isUrdu: _isUrdu,
            onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
          ),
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
                        m == 'All' ? (_isUrdu ? 'Ø³Ø¨' : 'All') : m,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: sel ? Colors.white : textMuted),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: filtered.length,
              itemBuilder: (_, i) {
                final l = filtered[i];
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
                      Container(
                        width: 8, height: 8,
                        decoration: const BoxDecoration(color: greenAccent, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _isUrdu ? l['urdu'] : l['action'],
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textDark),
                        ),
                      ),
                      Text(
                        '${l['date']} ${l['time']}',
                        style: const TextStyle(fontSize: 10, color: textMuted, fontWeight: FontWeight.w600),
                      ),
                    ]),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.only(left: 18),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(l['manager'], style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
                        if ((l['before'] as String).isNotEmpty)
                          Row(children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                              child: Text('${_isUrdu ? 'Ù¾ÛÙ„Û’' : 'Before'}: ${l['before']}', style: const TextStyle(fontSize: 10, color: Colors.red, fontWeight: FontWeight.w700)),
                            ),
                            const SizedBox(width: 6),
                            const Icon(Icons.arrow_forward_rounded, size: 12, color: textMuted),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(color: greenAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                              child: Text('${_isUrdu ? 'Ø¨Ø¹Ø¯' : 'After'}: ${l['after']}', style: const TextStyle(fontSize: 10, color: greenAccent, fontWeight: FontWeight.w700)),
                            ),
                          ]),
                        if ((l['before'] as String).isEmpty && (l['after'] as String).isNotEmpty)
                          Text(l['after'], style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: greenAccent)),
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
