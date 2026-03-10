import 'owner_constants.dart';
import 'package:flutter/material.dart';


// ============================================================
// SCREEN 12 â€” Employee Detail (Owner View)
// ============================================================
class EmployeeDetailScreen extends StatefulWidget {
  final Map<String, dynamic> employee;
  final bool isUrdu;
  const EmployeeDetailScreen({super.key, required this.employee, this.isUrdu = false});
  @override
  State<EmployeeDetailScreen> createState() => _EmployeeDetailScreenState();
}

class _EmployeeDetailScreenState extends State<EmployeeDetailScreen> {
  late bool _isUrdu;
  @override
  void initState() { super.initState(); _isUrdu = widget.isUrdu; }

  @override
  Widget build(BuildContext context) {
    final e = widget.employee;
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'Employee Detail', titleUr: 'Ù…Ù„Ø§Ø²Ù… Ú©ÛŒ ØªÙØµÛŒÙ„', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          Expanded(child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)]),
                child: Row(children: [
                  Container(width: 60, height: 60, decoration: BoxDecoration(color: greenAccent.withOpacity(0.15), borderRadius: BorderRadius.circular(18)), child: Center(child: Text(e['name'].toString().substring(0, 1), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: greenAccent)))),
                  const SizedBox(width: 16),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(e['name'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: textDark)),
                    Text(e['id'], style: const TextStyle(fontSize: 13, color: textMuted, fontWeight: FontWeight.w600)),
                    Text('${_isUrdu ? 'Ù…ÛŒÙ†ÛŒØ¬Ø±' : 'Manager'}: ${e['manager']}', style: const TextStyle(fontSize: 13, color: textMuted, fontWeight: FontWeight.w600)),
                  ])),
                ]),
              ),
              const SizedBox(height: 14),
              _sectionCard(_isUrdu ? 'ØªÙ†Ø®ÙˆØ§Û Ú©ÛŒ ØªÙØµÛŒÙ„' : 'Salary Details', [
                _rowItem(_isUrdu ? 'Ù…Ø§ÛØ§Ù†Û ØªÙ†Ø®ÙˆØ§Û' : 'Monthly Salary', fmtRs(e['salary'])),
                _rowItem(_isUrdu ? 'Ø¢Ø®Ø±ÛŒ Ø§Ø¯Ø§Ø¦ÛŒÚ¯ÛŒ' : 'Last Payment', '01 Mar 2026'),
                _rowItem(_isUrdu ? 'Ú©Ù„ Ø§Ø¯Ø§ Ú©ÛŒØ§' : 'Total Paid', 'Rs 32,000'),
              ]),
              const SizedBox(height: 14),
              _sectionCard(_isUrdu ? 'Ú©Ø§Ù… Ú©Ø§ Ø±ÛŒÚ©Ø§Ø±Úˆ' : 'Work Record', [
                _rowItem(_isUrdu ? 'Ø´Ù…ÙˆÙ„ÛŒØª' : 'Date Joined', e['joined']),
                _rowItem(_isUrdu ? 'Ú©Ù„ Ø­Ø§Ø¶Ø±ÛŒ' : 'Total Attendance', '45 days'),
                _rowItem(_isUrdu ? 'ØºÛŒØ± Ø­Ø§Ø¶Ø±ÛŒ' : 'Absences', '3 days'),
                if (e['status'] == 'removed') _rowItem(_isUrdu ? 'ÛÙ¹Ø§Ù†Û’ Ú©ÛŒ ØªØ§Ø±ÛŒØ®' : 'Removal Date', '01 Mar 2026'),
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

  Widget _buildSubSection(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textDark)),
    );
  }
}
