import 'package:flutter/material.dart';
import 'owner_constants.dart';

// ============================================================
// SCREEN 18 — Vendor List (Owner View)
// ============================================================
class VendorListScreen extends StatefulWidget {
  final bool embedded;
  const VendorListScreen({super.key, this.embedded = false});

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
          buildHeader(
            context: context,
            titleEn: 'All Vendors',
            titleUr: 'تمام وینڈرز',
            isUrdu: _isUrdu,
            onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
          ),
          Expanded(
            child: mockVendors.isEmpty
                ? Center(
                    child: Text(
                      _isUrdu ? 'کوئی وینڈر نہیں ملا' : 'No vendors found',
                      style: const TextStyle(color: textMuted, fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: mockVendors.length,
                    itemBuilder: (_, i) {
                      final v = mockVendors[i];
                      final isReg = v['type'] == 'registered';
                      return GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => VendorDetailScreen(vendor: v, isUrdu: _isUrdu),
                          ),
                        ),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)],
                          ),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF8B5CF6).withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Center(
                                  child: Icon(Icons.local_shipping_rounded, color: Color(0xFF8B5CF6), size: 22),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(v['name'], style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textDark)),
                                  Text(v['id'], style: const TextStyle(fontSize: 12, color: textMuted, fontWeight: FontWeight.w600)),
                                ]),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isReg
                                      ? greenAccent.withOpacity(0.12)
                                      : const Color(0xFFF59E0B).withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  isReg
                                      ? (_isUrdu ? 'رجسٹرڈ' : 'Registered')
                                      : (_isUrdu ? 'غیر رجسٹرڈ' : 'Unregistered'),
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: isReg ? greenAccent : const Color(0xFFF59E0B),
                                  ),
                                ),
                              ),
                            ]),
                            const SizedBox(height: 12),
                            Row(children: [
                              _vendorStat(_isUrdu ? 'کل اسٹاک' : 'Total Stock', '${v['totalStock']}kg', textDark),
                              _vendorStat(_isUrdu ? 'فروخت' : 'Sold', '${v['totalSold']}kg', greenAccent),
                              _vendorStat(_isUrdu ? 'باقی' : 'Remaining', '${v['remaining']}kg', const Color(0xFFF59E0B)),
                              _vendorStat(_isUrdu ? 'ادائیگی' : 'Payout', fmtRs(v['payout']), const Color(0xFF8B5CF6)),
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
    return Expanded(
      child: Column(children: [
        Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: color)),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: textMuted, fontWeight: FontWeight.w600),
          textAlign: TextAlign.center,
        ),
      ]),
    );
  }
}

// ============================================================
// SCREEN 19 — Vendor Detail (Owner View)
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
  void initState() {
    super.initState();
    _isUrdu = widget.isUrdu;
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.vendor;
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(
            context: context,
            titleEn: 'Vendor Detail',
            titleUr: 'وینڈر کی تفصیل',
            isUrdu: _isUrdu,
            onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                // ── Profile Card ──
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)],
                  ),
                  child: Row(children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: const Color(0xFF8B5CF6).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Center(
                        child: Icon(Icons.local_shipping_rounded, color: Color(0xFF8B5CF6), size: 26),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(v['name'], style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: textDark)),
                        Text(v['id'], style: const TextStyle(fontSize: 12, color: textMuted, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: v['type'] == 'registered'
                                ? greenAccent.withOpacity(0.12)
                                : const Color(0xFFF59E0B).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            v['type'] == 'registered'
                                ? (_isUrdu ? 'رجسٹرڈ' : 'Registered')
                                : (_isUrdu ? 'غیر رجسٹرڈ' : 'Unregistered'),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: v['type'] == 'registered' ? greenAccent : const Color(0xFFF59E0B),
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ]),
                ),

                const SizedBox(height: 14),

                // ── Stock Summary ──
                _sectionCard(
                  _isUrdu ? 'اسٹاک کا خلاصہ' : 'Stock Summary',
                  [
                    _rowItem(_isUrdu ? 'کل اسٹاک آیا' : 'Total Stock In', '${v['totalStock']}kg'),
                    _rowItem(_isUrdu ? 'کل فروخت ہوا' : 'Total Sold', '${v['totalSold']}kg'),
                    _rowItem(_isUrdu ? 'باقی اسٹاک' : 'Remaining Stock', '${v['remaining']}kg'),
                  ],
                ),

                const SizedBox(height: 14),

                // ── Financial Details ──
                _sectionCard(
                  _isUrdu ? 'مالی تفصیل' : 'Financial Details',
                  [
                    _rowItem(_isUrdu ? 'کل کمیشن (خفیہ)' : 'Total Commission (Internal)', fmtRs(v['commission'])),
                    _rowItem(_isUrdu ? 'کل ادائیگی' : 'Total Payout', fmtRs(v['payout'])),
                    _rowItem(_isUrdu ? 'باقی واجبات' : 'Balance Owed', fmtRs((v['commission'] ?? 0) - (v['payout'] ?? 0))),
                  ],
                ),

                const SizedBox(height: 30),
              ]),
            ),
          ),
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
}