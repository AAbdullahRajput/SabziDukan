import 'package:flutter/material.dart';

// ── COLORS ────────────────────────────────────────────────────
const Color greenDark = Color(0xFF1A3D2B);
const Color greenMid = Color(0xFF2D6A4F);
const Color greenAccent = Color(0xFF40C074);
const Color cream = Color(0xFFF8F5EE);
const Color textDark = Color(0xFF1A2E1F);
const Color textMuted = Color(0xFF7A9E85);

// ── MOCK DATA ─────────────────────────────────────────────────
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

// ── FORMAT AMOUNT ─────────────────────────────────────────────
// Accepts dynamic so it works with both mock int data and real API responses
String fmtRs(dynamic amount) {
  final value = (amount ?? 0) is int ? (amount ?? 0) : int.tryParse(amount.toString()) ?? 0;
  return 'Rs ${value.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';
}

// ── SHARED HEADER ─────────────────────────────────────────────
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
          // ── Back Button ──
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
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
          const SizedBox(width: 14),

          // ── Title ──
          Expanded(
            child: Text(
              isUrdu ? titleUr : titleEn,
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),

          // ── Language Toggle ──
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
                isUrdu ? 'EN' : 'اردو',
                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ),

          // ── Optional Action Button ──
          if (action != null) ...[const SizedBox(width: 10), action],
        ]),
      ),
    ),
  );
}

// ── SHARED SECTION CARD ───────────────────────────────────────
Widget sectionCard(String title, List<Widget> rows) {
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

// ── SHARED ROW ITEM ───────────────────────────────────────────
Widget rowItem(String label, String value) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: const TextStyle(fontSize: 13, color: textMuted, fontWeight: FontWeight.w600)),
      Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textDark)),
    ]),
  );
}

// ── STATUS BADGE ──────────────────────────────────────────────
Widget statusBadge(String status, {bool isUrdu = false}) {
  final isActive = status == 'active';
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: isActive ? greenAccent.withOpacity(0.12) : const Color(0xFFEF4444).withOpacity(0.12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      isActive
          ? (isUrdu ? 'فعال' : 'Active')
          : (isUrdu ? 'ہٹایا گیا' : 'Removed'),
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: isActive ? greenAccent : const Color(0xFFEF4444),
      ),
    ),
  );
}

// ── EMPTY STATE ───────────────────────────────────────────────
Widget emptyState(String messageEn, String messageUr, {bool isUrdu = false}) {
  return Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.inbox_rounded, size: 48, color: textMuted.withOpacity(0.4)),
      const SizedBox(height: 12),
      Text(
        isUrdu ? messageUr : messageEn,
        style: const TextStyle(color: textMuted, fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ]),
  );
}