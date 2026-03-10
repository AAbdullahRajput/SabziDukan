import 'owner_constants.dart';
import 'package:flutter/material.dart';

// ============================================================
// SCREEN 20 â€” Daily Report
// ============================================================
class DailyReportScreen extends StatefulWidget {
  const DailyReportScreen({super.key});
  @override
  State<DailyReportScreen> createState() => _DailyReportScreenState();
}

class _DailyReportScreenState extends State<DailyReportScreen> {
  bool _isUrdu = false;
  String _selectedDate = '10 Mar 2026';

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'Daily Report', titleUr: 'Ø±ÙˆØ²Ø§Ù†Û Ø±Ù¾ÙˆØ±Ù¹', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          Expanded(child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              // Date picker
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)]),
                child: Row(children: [
                  const Icon(Icons.calendar_today_rounded, color: greenAccent, size: 20),
                  const SizedBox(width: 10),
                  Text(_selectedDate, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textDark)),
                  const Spacer(),
                  GestureDetector(
                    onTap: () async {
                      final d = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime(2025), lastDate: DateTime.now());
                      if (d != null) setState(() => _selectedDate = '${d.day} ${['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][d.month-1]} ${d.year}');
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: greenAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                      child: Text(_isUrdu ? 'ØªØ§Ø±ÛŒØ® Ø¨Ø¯Ù„ÛŒÚº' : 'Change Date', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: greenAccent)),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 14),
              _sectionCard(_isUrdu ? 'ÙØ±ÙˆØ®Øª Ú©Ø§ Ø®Ù„Ø§ØµÛ' : 'Sales Summary', [
                _rowItem(_isUrdu ? 'Ú©Ù„ ÙØ±ÙˆØ®Øª' : 'Total Sales', 'Rs 45,800'),
                _rowItem(_isUrdu ? 'Ù†Ù‚Ø¯ ÙˆØµÙˆÙ„ÛŒ' : 'Cash Collected', 'Rs 32,500'),
                _rowItem(_isUrdu ? 'Ø§Ø¯Ú¾Ø§Ø± Ø¯ÛŒØ§' : 'Credit Given', 'Rs 13,300'),
                _rowItem(_isUrdu ? 'Ú©Ù„ Ø¢Ø±ÚˆØ±' : 'Total Orders', '24'),
              ]),
              const SizedBox(height: 12),
              _sectionCard(_isUrdu ? 'Ø³Ø¨Ø²ÛŒ ÙˆØ§Ø± ØªÙØµÛŒÙ„' : 'Vegetable-wise Breakdown', [
                _rowItem('Tomatoes', 'Rs 12,500 â€¢ 50kg'),
                _rowItem('Potatoes', 'Rs 9,600 â€¢ 80kg'),
                _rowItem('Onions', 'Rs 7,200 â€¢ 60kg'),
                _rowItem('Carrots', 'Rs 4,800 â€¢ 40kg'),
                _rowItem('Others', 'Rs 11,700'),
              ]),
              const SizedBox(height: 12),
              _sectionCard(_isUrdu ? 'ÙˆÛŒÙ†ÚˆØ± Ø®Ù„Ø§ØµÛ' : 'Vendor Summary', [
                _rowItem('Lahore Mandi', '120kg supplied'),
                _rowItem('Raza Brothers', '80kg supplied'),
              ]),
              const SizedBox(height: 12),
              _sectionCard(_isUrdu ? 'Ù…ÛŒÙ†ÛŒØ¬Ø± Ø³Ø±Ú¯Ø±Ù…ÛŒ' : 'Manager Activity Summary', [
                _rowItem('Ahmed Khan', '14 transactions'),
                _rowItem('Usman Ali', '10 transactions'),
              ]),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(child: ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: Text(_isUrdu ? 'PDF ÚˆØ§Ø¤Ù† Ù„ÙˆÚˆ' : 'Download PDF', style: const TextStyle(fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                )),
                const SizedBox(width: 12),
                Expanded(child: ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: Text(_isUrdu ? 'ÙˆØ§Ù¹Ø³ Ø§ÛŒÙ¾ Ø´ÛŒØ¦Ø±' : 'WhatsApp Share', style: const TextStyle(fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF25D366), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                )),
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
