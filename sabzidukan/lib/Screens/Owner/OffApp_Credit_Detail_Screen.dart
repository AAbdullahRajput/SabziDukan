import 'owner_constants.dart';
import 'package:flutter/material.dart';


// ============================================================
// SCREEN 16 â€” Off-App Credit Detail
// ============================================================
class OffAppCreditDetailScreen extends StatefulWidget {
  final Map<String, dynamic> record;
  final bool isUrdu;
  const OffAppCreditDetailScreen({super.key, required this.record, this.isUrdu = false});
  @override
  State<OffAppCreditDetailScreen> createState() => _OffAppCreditDetailScreenState();
}

class _OffAppCreditDetailScreenState extends State<OffAppCreditDetailScreen> {
  late bool _isUrdu;
  @override
  void initState() { super.initState(); _isUrdu = widget.isUrdu; }

  @override
  Widget build(BuildContext context) {
    final r = widget.record;
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'Off-App Credit Detail', titleUr: 'ØªÙØµÛŒÙ„', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          Expanded(child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)]),
                child: Column(children: [
                  Row(children: [
                    Container(width: 54, height: 54, decoration: BoxDecoration(color: const Color(0xFFF59E0B).withOpacity(0.15), borderRadius: BorderRadius.circular(16)), child: Center(child: Text(r['name'].toString().substring(0, 1), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFFF59E0B))))),
                    const SizedBox(width: 14),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(r['name'], style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: textDark)),
                      Container(
                        margin: const EdgeInsets.only(top: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: const Color(0xFFF59E0B).withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
                        child: Text(_isUrdu ? 'Ø§ÛŒÙ¾ Ù¾Ø± Ù†ÛÛŒÚº' : 'Not on App', style: const TextStyle(color: Color(0xFFF59E0B), fontSize: 10, fontWeight: FontWeight.w700)),
                      ),
                    ])),
                    Text(fmtRs(r['amount']), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFFEF4444))),
                  ]),
                ]),
              ),
              const SizedBox(height: 14),
              _sectionCard(_isUrdu ? 'ØªÙØµÛŒÙ„' : 'Record Details', [
                _rowItem(_isUrdu ? 'Ù…ÛŒÙ†ÛŒØ¬Ø±' : 'Recorded By', r['manager']),
                _rowItem(_isUrdu ? 'Ø¢Ø®Ø±ÛŒ Ø§Ù¾ ÚˆÛŒÙ¹' : 'Last Updated', r['date']),
                _rowItem(_isUrdu ? 'Ú©Ù„ Ø§Ø¯Ú¾Ø§Ø±' : 'Total Credit', fmtRs(r['amount'])),
                _rowItem(_isUrdu ? 'Ù…ÙˆØµÙˆÙ„ Ø§Ø¯Ø§Ø¦ÛŒÚ¯ÛŒ' : 'Payments Received', 'Rs 0'),
              ]),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity, height: 50,
                child: ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.edit_rounded, size: 18),
                  label: Text(_isUrdu ? 'Ø±ÛŒÚ©Ø§Ø±Úˆ Ø§Ù¾ ÚˆÛŒÙ¹ Ú©Ø±ÛŒÚº' : 'Update Record', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                ),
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
