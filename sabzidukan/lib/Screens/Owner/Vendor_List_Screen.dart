import 'owner_constants.dart';
import 'package:flutter/material.dart';
import 'Vendor_Detail_Screen.dart';

// ============================================================
// SCREEN 18 â€” Vendor List (Owner View)
// ============================================================
class VendorListScreen extends StatefulWidget {
  const VendorListScreen({super.key});
  @override
  State<VendorListScreen> createState() => _VendorListScreenState();
}

class _VendorListScreenState extends State<VendorListScreen> {
  bool _isUrdu = false;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'All Vendors', titleUr: 'ØªÙ…Ø§Ù… ÙˆÛŒÙ†ÚˆØ±Ø²', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: mockVendors.length,
              itemBuilder: (_, i) {
                final v = mockVendors[i];
                final isReg = v['type'] == 'registered';
                return GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => VendorDetailScreen(vendor: v, isUrdu: _isUrdu))),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)]),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Container(
                          width: 46, height: 46,
                          decoration: BoxDecoration(color: const Color(0xFF8B5CF6).withOpacity(0.12), borderRadius: BorderRadius.circular(14)),
                          child: const Center(child: Icon(Icons.local_shipping_rounded, color: Color(0xFF8B5CF6), size: 22)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(v['name'], style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textDark)),
                          Text(v['id'], style: const TextStyle(fontSize: 12, color: textMuted, fontWeight: FontWeight.w600)),
                        ])),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: isReg ? greenAccent.withOpacity(0.12) : const Color(0xFFF59E0B).withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
                          child: Text(isReg ? (_isUrdu ? 'Ø±Ø¬Ø³Ù¹Ø±Úˆ' : 'Registered') : (_isUrdu ? 'ØºÛŒØ± Ø±Ø¬Ø³Ù¹Ø±Úˆ' : 'Unregistered'), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: isReg ? greenAccent : const Color(0xFFF59E0B))),
                        ),
                      ]),
                      const SizedBox(height: 12),
                      Row(children: [
                        _vendorStat(_isUrdu ? 'Ú©Ù„ Ø§Ø³Ù¹Ø§Ú©' : 'Total Stock', '${v['totalStock']}kg', textDark),
                        _vendorStat(_isUrdu ? 'ÙØ±ÙˆØ®Øª' : 'Sold', '${v['totalSold']}kg', greenAccent),
                        _vendorStat(_isUrdu ? 'Ø¨Ø§Ù‚ÛŒ' : 'Remaining', '${v['remaining']}kg', const Color(0xFFF59E0B)),
                        _vendorStat(_isUrdu ? 'Ø§Ø¯Ø§Ø¦ÛŒÚ¯ÛŒ' : 'Payout', fmtRs(v['payout']), const Color(0xFF8B5CF6)),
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

  Widget _vendorStat(String label, String value, Color color) {
    return Expanded(child: Column(children: [
      Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: color)),
      Text(label, style: const TextStyle(fontSize: 10, color: textMuted, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
    ]));
  }
}
