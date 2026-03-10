import 'owner_constants.dart';
import 'package:flutter/material.dart';
import 'Add_Edit_Manager_Screen.dart';
import 'Employee_Detail_Screen.dart';

// ============================================================
// SCREEN 09 â€” Manager Detail
// ============================================================
class ManagerDetailScreen extends StatefulWidget {
  final Map<String, dynamic> manager;
  final bool isUrdu;
  const ManagerDetailScreen({super.key, required this.manager, this.isUrdu = false});
  @override
  State<ManagerDetailScreen> createState() => _ManagerDetailScreenState();
}

class _ManagerDetailScreenState extends State<ManagerDetailScreen> {
  late bool _isUrdu;

  final List<Map<String, dynamic>> activityLog = [
    {'action': 'Sale recorded', 'urdu': 'ÙØ±ÙˆØ®Øª Ø¯Ø±Ø¬ Ú©ÛŒ', 'amount': 'Rs 3,200', 'date': '10 Mar 2026', 'time': '10:45 AM'},
    {'action': 'Customer added', 'urdu': 'Ú¯Ø§ÛÚ© Ø´Ø§Ù…Ù„ Ú©ÛŒØ§', 'amount': '', 'date': '10 Mar 2026', 'time': '09:30 AM'},
    {'action': 'Credit given', 'urdu': 'Ø§Ø¯Ú¾Ø§Ø± Ø¯ÛŒØ§', 'amount': 'Rs 1,800', 'date': '09 Mar 2026', 'time': '04:15 PM'},
    {'action': 'Stock updated', 'urdu': 'Ø§Ø³Ù¹Ø§Ú© Ø§Ù¾ ÚˆÛŒÙ¹ Ú©ÛŒØ§', 'amount': '', 'date': '09 Mar 2026', 'time': '02:00 PM'},
  ];

  @override
  void initState() {
    super.initState();
    _isUrdu = widget.isUrdu;
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.manager;
    final isActive = m['status'] == 'active';
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'Manager Detail', titleUr: 'Ù…ÛŒÙ†ÛŒØ¬Ø± Ú©ÛŒ ØªÙØµÛŒÙ„', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                // Profile card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 3))]),
                  child: Column(children: [
                    Row(children: [
                      Container(
                        width: 60, height: 60,
                        decoration: BoxDecoration(color: greenAccent.withOpacity(0.15), borderRadius: BorderRadius.circular(18)),
                        child: Center(child: Text(m['name'].toString().substring(0, 1), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: greenAccent))),
                      ),
                      const SizedBox(width: 16),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(m['name'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: textDark)),
                        Text(m['id'], style: const TextStyle(fontSize: 13, color: textMuted, fontWeight: FontWeight.w600)),
                        Text(m['phone'], style: const TextStyle(fontSize: 13, color: textMuted, fontWeight: FontWeight.w600)),
                      ])),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(color: isActive ? greenAccent.withOpacity(0.12) : Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                        child: Text(isActive ? (_isUrdu ? 'ÙØ¹Ø§Ù„' : 'Active') : (_isUrdu ? 'ÛÙ¹Ø§ÛŒØ§' : 'Removed'), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: isActive ? greenAccent : Colors.red)),
                      ),
                    ]),
                    const SizedBox(height: 16),
                    Row(children: [
                      _statBox(_isUrdu ? 'Ú©Ù„ ÙØ±ÙˆØ®Øª' : 'Total Sales', fmtRs(m['sales']), Icons.trending_up_rounded, greenAccent),
                      const SizedBox(width: 10),
                      _statBox(_isUrdu ? 'Ù…Ù„Ø§Ø²Ù…ÛŒÙ†' : 'Employees', '${m['employees']}', Icons.people_rounded, const Color(0xFF3B82F6)),
                      const SizedBox(width: 10),
                      _statBox(_isUrdu ? 'Ø´Ù…ÙˆÙ„ÛŒØª' : 'Joined', m['joined'], Icons.calendar_today_rounded, const Color(0xFF8B5CF6)),
                    ]),
                  ]),
                ),
                const SizedBox(height: 16),

                // Salary card
                _sectionCard(_isUrdu ? 'ØªÙ†Ø®ÙˆØ§Û Ú©ÛŒ ØªÙØµÛŒÙ„' : 'Salary Details', [
                  _rowItem(_isUrdu ? 'Ù…Ø§ÛØ§Ù†Û ØªÙ†Ø®ÙˆØ§Û' : 'Monthly Salary', 'Rs 25,000'),
                  _rowItem(_isUrdu ? 'Ø¢Ø®Ø±ÛŒ Ø§Ø¯Ø§Ø¦ÛŒÚ¯ÛŒ' : 'Last Payment', '01 Mar 2026'),
                  _rowItem(_isUrdu ? 'Ø§Ú¯Ù„ÛŒ Ø§Ø¯Ø§Ø¦ÛŒÚ¯ÛŒ' : 'Next Payment', '01 Apr 2026'),
                  _rowItem(_isUrdu ? 'Ú©Ù„ Ø§Ø¯Ø§ Ú©ÛŒØ§' : 'Total Paid', 'Rs 75,000'),
                ]),
                const SizedBox(height: 16),

                // Employees under this manager
                _buildSubSection(_isUrdu ? 'Ø²ÛŒØ± Ù†Ú¯Ø±Ø§Ù†ÛŒ Ù…Ù„Ø§Ø²Ù…ÛŒÙ†' : 'Employees Under This Manager'),
                const SizedBox(height: 8),
                ...mockEmployees.where((e) => e['managerId'] == m['id']).map((e) => _employeeRow(e)),
                const SizedBox(height: 16),

                // Activity log
                _buildSubSection(_isUrdu ? 'Ø³Ø±Ú¯Ø±Ù…ÛŒ Ù„Ø§Ú¯' : 'Activity Log'),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 3))]),
                  child: Column(
                    children: activityLog.asMap().entries.map((entry) {
                      final i = entry.key;
                      final a = entry.value;
                      return Column(children: [
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(children: [
                            Container(
                              width: 8, height: 8,
                              decoration: const BoxDecoration(color: greenAccent, shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(_isUrdu ? a['urdu'] : a['action'], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textDark)),
                              Text('${a['date']} â€¢ ${a['time']}', style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
                            ])),
                            if ((a['amount'] as String).isNotEmpty)
                              Text(a['amount'], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: greenAccent)),
                          ]),
                        ),
                        if (i < activityLog.length - 1) Divider(height: 1, color: const Color(0xFFE8EFE9), indent: 32),
                      ]);
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 20),

                // Action buttons
                Row(children: [
                  Expanded(child: _actionBtn(_isUrdu ? 'ØªØ±Ù…ÛŒÙ… Ú©Ø±ÛŒÚº' : 'Edit', Icons.edit_rounded, greenAccent, () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddEditManagerScreen(manager: m, isUrdu: _isUrdu))))),
                  const SizedBox(width: 10),
                  Expanded(child: _actionBtn(_isUrdu ? 'ØºÛŒØ± ÙØ¹Ø§Ù„ Ú©Ø±ÛŒÚº' : 'Deactivate', Icons.pause_circle_rounded, const Color(0xFFF59E0B), () {})),
                  const SizedBox(width: 10),
                  Expanded(child: _actionBtn(_isUrdu ? 'ÛÙ¹Ø§Ø¦ÛŒÚº' : 'Remove', Icons.delete_rounded, const Color(0xFFEF4444), () {})),
                ]),
                const SizedBox(height: 30),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _statBox(String label, String value, IconData icon, Color color) {
    return Expanded(child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(14)),
      child: Column(children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(height: 6),
        Text(value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: color)),
        Text(label, style: const TextStyle(fontSize: 10, color: textMuted, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
      ]),
    ));
  }

  Widget _employeeRow(Map<String, dynamic> e) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)]),
      child: Row(children: [
        Container(width: 36, height: 36, decoration: BoxDecoration(color: greenAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: Center(child: Text(e['name'].toString().substring(0, 1), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: greenAccent)))),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(e['name'], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textDark)),
          Text(e['id'], style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
        ])),
        Text(fmtRs(e['salary']), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: greenAccent)),
      ]),
    );
  }

  Widget _actionBtn(String label, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(14), border: Border.all(color: color.withOpacity(0.3), width: 1.5)),
        child: Column(children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
        ]),
      ),
    );
  }
}

Widget _sectionCard(String title, List<Widget> rows) {
  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 3))]),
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

Widget _buildSubSection(String title) {
  return Align(
    alignment: Alignment.centerLeft,
    child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textDark)),
  );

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

  Widget _buildSubSection(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textDark)),
    );
  }
}
