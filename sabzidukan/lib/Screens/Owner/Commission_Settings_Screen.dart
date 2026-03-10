import 'owner_constants.dart';
import 'package:flutter/material.dart';

// ============================================================
// SCREEN 22 â€” Commission Settings
// ============================================================
class CommissionSettingsScreen extends StatefulWidget {
  const CommissionSettingsScreen({super.key});
  @override
  State<CommissionSettingsScreen> createState() => _CommissionSettingsScreenState();
}

class _CommissionSettingsScreenState extends State<CommissionSettingsScreen> {
  bool _isUrdu = false;
  bool _isEditing = false;
  final _ctrl = TextEditingController(text: '5');

  final List<Map<String, dynamic>> history = [
    {'rate': '5%', 'date': '01 Mar 2026', 'time': '09:00 AM', 'by': 'Owner'},
    {'rate': '4.5%', 'date': '01 Feb 2026', 'time': '10:30 AM', 'by': 'Owner'},
    {'rate': '4%', 'date': '01 Jan 2026', 'time': '08:00 AM', 'by': 'Owner'},
  ];

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'Commission Settings', titleUr: 'Ú©Ù…ÛŒØ´Ù† Ø³ÛŒÙ¹Ù†Ú¯Ø²', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          Expanded(child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [greenDark, greenMid]),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(children: [
                  Text(_isUrdu ? 'Ù…ÙˆØ¬ÙˆØ¯Û Ú©Ù…ÛŒØ´Ù† Ø±ÛŒÙ¹' : 'Current Commission Rate', style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  _isEditing
                      ? Row(children: [
                          Expanded(child: TextField(
                            controller: _ctrl,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900),
                            decoration: const InputDecoration(border: InputBorder.none, suffix: Text('%', style: TextStyle(color: greenAccent, fontSize: 28, fontWeight: FontWeight.w900))),
                          )),
                          GestureDetector(
                            onTap: () => setState(() => _isEditing = false),
                            child: Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), decoration: BoxDecoration(color: greenAccent, borderRadius: BorderRadius.circular(16)), child: Text(_isUrdu ? 'Ù…Ø­ÙÙˆØ¸ Ú©Ø±ÛŒÚº' : 'Save', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
                          ),
                        ])
                      : Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          Text('${_ctrl.text}%', style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.w900)),
                          GestureDetector(
                            onTap: () => setState(() => _isEditing = true),
                            child: Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.5)), child: Row(children: [const Icon(Icons.edit_rounded, color: Colors.white, size: 16), const SizedBox(width: 6), Text(_isUrdu ? 'ØªØ±Ù…ÛŒÙ…' : 'Edit', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))])),
                          ),
                        ]),
                ]),
              ),
              const SizedBox(height: 20),
              _buildSubSection(_isUrdu ? 'ØªØ¨Ø¯ÛŒÙ„ÛŒÙˆÚº Ú©ÛŒ ØªØ§Ø±ÛŒØ®' : 'Change History'),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)]),
                child: Column(children: history.asMap().entries.map((entry) {
                  final i = entry.key;
                  final h = entry.value;
                  return Column(children: [
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(children: [
                        Container(width: 40, height: 40, decoration: BoxDecoration(color: greenAccent.withOpacity(0.12), borderRadius: BorderRadius.circular(12)), child: const Center(child: Icon(Icons.percent_rounded, color: greenAccent, size: 20))),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${_isUrdu ? 'Ø±ÛŒÙ¹ ØªØ¨Ø¯ÛŒÙ„' : 'Rate changed to'} ${h['rate']}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textDark)),
                          Text('${h['date']} ${h['time']} â€¢ ${h['by']}', style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
                        ])),
                        Text(h['rate'], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: greenAccent)),
                      ]),
                    ),
                    if (i < history.length - 1) Divider(height: 1, color: const Color(0xFFE8EFE9), indent: 66),
                  ]);
                }).toList()),
              ),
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
