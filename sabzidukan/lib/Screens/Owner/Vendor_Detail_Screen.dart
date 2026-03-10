import 'owner_constants.dart';
import 'package:flutter/material.dart';

// ============================================================
// SCREEN 19 â€” Vendor Detail (Owner View)
// ============================================================
class VendorDetailScreen extends StatefulWidget {
  final Map<String, dynamic> vendor;
  final bool isUrdu;
  const VendorDetailScreen({super.key, required this.vendor, this.isUrdu = false});
  @override
  State<VendorDetailScreen> createState() => _VendorDetailScreenState();
}

class _VendorDetailScreenState extends State<VendorDetailScreen> {
  late bool _isUrdu;
  @override
  void initState() { super.initState(); _isUrdu = widget.isUrdu; }

  @override
  Widget build(BuildContext context) {
    final v = widget.vendor;
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'Vendor Detail', titleUr: 'ÙˆÛŒÙ†ÚˆØ± Ú©ÛŒ ØªÙØµÛŒÙ„', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          Expanded(child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)]),
                child: Row(children: [
                  Container(width: 56, height: 56, decoration: BoxDecoration(color: const Color(0xFF8B5CF6).withOpacity(0.15), borderRadius: BorderRadius.circular(16)), child: const Center(child: Icon(Icons.local_shipping_rounded, color: Color(0xFF8B5CF6), size: 26))),
                  const SizedBox(width: 14),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(v['name'], style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: textDark)),
                    Text(v['id'], style: const TextStyle(fontSize: 12, color: textMuted, fontWeight: FontWeight.w600)),
                  ])),
                ]),
              ),
              const SizedBox(height: 14),
              _sectionCard(_isUrdu ? 'Ø§Ø³Ù¹Ø§Ú© Ú©Ø§ Ø®Ù„Ø§ØµÛ' : 'Stock Summary', [
                _rowItem(_isUrdu ? 'Ú©Ù„ Ø§Ø³Ù¹Ø§Ú© Ø¢ÛŒØ§' : 'Total Stock In', '${v['totalStock']}kg'),
                _rowItem(_isUrdu ? 'Ú©Ù„ ÙØ±ÙˆØ®Øª ÛÙˆØ§' : 'Total Sold', '${v['totalSold']}kg'),
                _rowItem(_isUrdu ? 'Ø¨Ø§Ù‚ÛŒ Ø§Ø³Ù¹Ø§Ú©' : 'Remaining Stock', '${v['remaining']}kg'),
              ]),
              const SizedBox(height: 14),
              _sectionCard(_isUrdu ? 'Ù…Ø§Ù„ÛŒ ØªÙØµÛŒÙ„' : 'Financial Details', [
                _rowItem(_isUrdu ? 'Ú©Ù„ Ú©Ù…ÛŒØ´Ù† (Ø®ÙÛŒÛ)' : 'Total Commission (Internal)', fmtRs(v['commission'])),
                _rowItem(_isUrdu ? 'Ú©Ù„ Ø§Ø¯Ø§Ø¦ÛŒÚ¯ÛŒ' : 'Total Payout', fmtRs(v['payout'])),
                _rowItem(_isUrdu ? 'Ø¨Ø§Ù‚ÛŒ ÙˆØ§Ø¬Ø¨Ø§Øª' : 'Balance Owed', 'Rs 12,000'),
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
