import 'package:flutter/material.dart';
import 'owner_constants.dart';

// ============================================================
// SCREEN 08 — Manager List
// ============================================================
class ManagerListScreen extends StatefulWidget {
  const ManagerListScreen({super.key});
  @override
  State<ManagerListScreen> createState() => _ManagerListScreenState();
}

class _ManagerListScreenState extends State<ManagerListScreen> {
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
            titleEn: 'Manager List',
            titleUr: 'مینیجر کی فہرست',
            isUrdu: _isUrdu,
            onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
            action: GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddEditManagerScreen(isUrdu: _isUrdu))),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(color: greenAccent, borderRadius: BorderRadius.circular(20)),
                child: Row(children: [
                  const Icon(Icons.add_rounded, color: Colors.white, size: 16),
                  const SizedBox(width: 4),
                  Text(_isUrdu ? 'شامل کریں' : 'Add', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: mockManagers.length,
              itemBuilder: (_, i) {
                final m = mockManagers[i];
                final isActive = m['status'] == 'active';
                return GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ManagerDetailScreen(manager: m, isUrdu: _isUrdu))),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 3))],
                    ),
                    child: Row(children: [
                      Container(
                        width: 48, height: 48,
                        decoration: BoxDecoration(
                          color: isActive ? greenAccent.withOpacity(0.12) : Colors.grey.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Center(child: Text(
                          m['name'].toString().substring(0, 1),
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: isActive ? greenAccent : Colors.grey),
                        )),
                      ),
                      const SizedBox(width: 14),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Flexible(child: Text(m['name'], style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textDark))),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: isActive ? greenAccent.withOpacity(0.12) : Colors.red.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              isActive ? (_isUrdu ? 'فعال' : 'Active') : (_isUrdu ? 'ہٹایا گیا' : 'Removed'),
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: isActive ? greenAccent : Colors.red),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 3),
                        Text(m['id'], style: const TextStyle(fontSize: 12, color: textMuted, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 3),
                        Row(children: [
                          const Icon(Icons.people_rounded, size: 12, color: textMuted),
                          const SizedBox(width: 4),
                          Text('${m['employees']} ${_isUrdu ? 'ملازمین' : 'employees'}', style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
                          const SizedBox(width: 12),
                          const Icon(Icons.trending_up_rounded, size: 12, color: textMuted),
                          const SizedBox(width: 4),
                          Text(fmtRs(m['sales']), style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
                        ]),
                      ])),
                      const Icon(Icons.chevron_right_rounded, color: textMuted),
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
}

// ============================================================
// SCREEN 09 — Manager Detail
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
    {'action': 'Sale recorded', 'urdu': 'فروخت درج کی', 'amount': 'Rs 3,200', 'date': '11 Mar 2026', 'time': '10:45 AM'},
    {'action': 'Customer added', 'urdu': 'گاہک شامل کیا', 'amount': '', 'date': '11 Mar 2026', 'time': '09:30 AM'},
    {'action': 'Credit given', 'urdu': 'ادھار دیا', 'amount': 'Rs 1,800', 'date': '10 Mar 2026', 'time': '04:15 PM'},
    {'action': 'Stock updated', 'urdu': 'اسٹاک اپ ڈیٹ کیا', 'amount': '', 'date': '10 Mar 2026', 'time': '02:00 PM'},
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
          buildHeader(
            context: context,
            titleEn: 'Manager Detail',
            titleUr: 'مینیجر کی تفصیل',
            isUrdu: _isUrdu,
            onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(children: [

                // Profile card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 3))],
                  ),
                  child: Column(children: [
                    Row(children: [
                      Container(
                        width: 60, height: 60,
                        decoration: BoxDecoration(color: greenAccent.withOpacity(0.15), borderRadius: BorderRadius.circular(18)),
                        child: Center(child: Text(
                          m['name'].toString().substring(0, 1),
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: greenAccent),
                        )),
                      ),
                      const SizedBox(width: 16),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(m['name'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: textDark)),
                        Text(m['id'], style: const TextStyle(fontSize: 13, color: textMuted, fontWeight: FontWeight.w600)),
                        Text(m['phone'], style: const TextStyle(fontSize: 13, color: textMuted, fontWeight: FontWeight.w600)),
                      ])),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: isActive ? greenAccent.withOpacity(0.12) : Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isActive ? (_isUrdu ? 'فعال' : 'Active') : (_isUrdu ? 'ہٹایا' : 'Removed'),
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: isActive ? greenAccent : Colors.red),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 16),
                    Row(children: [
                      _statBox(_isUrdu ? 'کل فروخت' : 'Total Sales', fmtRs(m['sales']), Icons.trending_up_rounded, greenAccent),
                      const SizedBox(width: 10),
                      _statBox(_isUrdu ? 'ملازمین' : 'Employees', '${m['employees']}', Icons.people_rounded, const Color(0xFF3B82F6)),
                      const SizedBox(width: 10),
                      _statBox(_isUrdu ? 'شمولیت' : 'Joined', m['joined'], Icons.calendar_today_rounded, const Color(0xFF8B5CF6)),
                    ]),
                  ]),
                ),
                const SizedBox(height: 16),

                // Salary
                _sectionCard(_isUrdu ? 'تنخواہ کی تفصیل' : 'Salary Details', [
                  _rowItem(_isUrdu ? 'ماہانہ تنخواہ' : 'Monthly Salary', 'Rs 25,000'),
                  _rowItem(_isUrdu ? 'آخری ادائیگی' : 'Last Payment', '01 Mar 2026'),
                  _rowItem(_isUrdu ? 'اگلی ادائیگی' : 'Next Payment', '01 Apr 2026'),
                  _rowItem(_isUrdu ? 'کل ادا کیا' : 'Total Paid', 'Rs 75,000'),
                ]),
                const SizedBox(height: 16),

                // Employees under manager
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _isUrdu ? 'زیر نگرانی ملازمین' : 'Employees Under This Manager',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textDark),
                  ),
                ),
                const SizedBox(height: 8),
                ...mockEmployees
                    .where((e) => e['managerId'] == m['id'])
                    .map((e) => _employeeRow(e)),
                const SizedBox(height: 16),

                // Activity log
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _isUrdu ? 'سرگرمی لاگ' : 'Activity Log',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textDark),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 3))],
                  ),
                  child: Column(
                    children: activityLog.asMap().entries.map((entry) {
                      final i = entry.key;
                      final a = entry.value;
                      return Column(children: [
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(children: [
                            Container(width: 8, height: 8, decoration: const BoxDecoration(color: greenAccent, shape: BoxShape.circle)),
                            const SizedBox(width: 12),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(_isUrdu ? a['urdu'] : a['action'], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textDark)),
                              Text('${a['date']} • ${a['time']}', style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
                            ])),
                            if ((a['amount'] as String).isNotEmpty)
                              Text(a['amount'], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: greenAccent)),
                          ]),
                        ),
                        if (i < activityLog.length - 1)
                          const Divider(height: 1, color: Color(0xFFE8EFE9), indent: 32),
                      ]);
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 20),

                // Action buttons
                Row(children: [
                  Expanded(child: _actionBtn(
                    _isUrdu ? 'ترمیم کریں' : 'Edit',
                    Icons.edit_rounded, greenAccent,
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddEditManagerScreen(manager: m, isUrdu: _isUrdu))),
                  )),
                  const SizedBox(width: 10),
                  Expanded(child: _actionBtn(_isUrdu ? 'غیر فعال' : 'Deactivate', Icons.pause_circle_rounded, const Color(0xFFF59E0B), () {})),
                  const SizedBox(width: 10),
                  Expanded(child: _actionBtn(_isUrdu ? 'ہٹائیں' : 'Remove', Icons.delete_rounded, const Color(0xFFEF4444), () {})),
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
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)],
      ),
      child: Row(children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(color: greenAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
          child: Center(child: Text(e['name'].toString().substring(0, 1), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: greenAccent))),
        ),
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
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.3), width: 1.5),
        ),
        child: Column(children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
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

// ============================================================
// SCREEN 10 — Add / Edit Manager
// ============================================================
class AddEditManagerScreen extends StatefulWidget {
  final Map<String, dynamic>? manager;
  final bool isUrdu;
  const AddEditManagerScreen({super.key, this.manager, this.isUrdu = false});
  @override
  State<AddEditManagerScreen> createState() => _AddEditManagerScreenState();
}

class _AddEditManagerScreenState extends State<AddEditManagerScreen> {
  late bool _isUrdu;
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _salaryCtrl = TextEditingController();
  bool _obscure = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _isUrdu = widget.isUrdu;
    if (widget.manager != null) {
      _nameCtrl.text = widget.manager!['name'];
      _phoneCtrl.text = widget.manager!['phone'];
      _salaryCtrl.text = '25000';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    _salaryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.manager != null;
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(
            context: context,
            titleEn: isEdit ? 'Edit Manager' : 'Add Manager',
            titleUr: isEdit ? 'مینیجر میں ترمیم' : 'مینیجر شامل کریں',
            isUrdu: _isUrdu,
            onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _field(_isUrdu ? 'پورا نام' : 'Full Name', _nameCtrl, Icons.person_rounded, _isUrdu ? 'نام درج کریں' : 'Enter full name'),
                const SizedBox(height: 16),
                _field(_isUrdu ? 'فون نمبر' : 'Phone Number', _phoneCtrl, Icons.phone_rounded, '03XX-XXXXXXX', type: TextInputType.phone),
                const SizedBox(height: 16),
                _field(
                  _isUrdu ? 'پاس ورڈ' : 'Password',
                  _passwordCtrl,
                  Icons.lock_rounded,
                  _isUrdu ? 'پاس ورڈ درج کریں' : 'Assign password',
                  isPassword: true,
                  obscure: _obscure,
                  onToggle: () => setState(() => _obscure = !_obscure),
                ),
                const SizedBox(height: 16),
                _field(_isUrdu ? 'ماہانہ تنخواہ' : 'Monthly Salary', _salaryCtrl, Icons.payments_rounded, '25000', type: TextInputType.number),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity, height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : () {
                      setState(() => _isLoading = true);
                      Future.delayed(const Duration(seconds: 1), () {
                        setState(() => _isLoading = false);
                        Navigator.pop(context);
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: greenAccent,
                      foregroundColor: Colors.white,
                      elevation: 6,
                      shadowColor: greenAccent.withOpacity(0.4),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    ),
                    child: _isLoading
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                        : Text(
                            isEdit ? (_isUrdu ? 'تبدیلیاں محفوظ کریں' : 'Save Changes') : (_isUrdu ? 'مینیجر شامل کریں' : 'Add Manager'),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                          ),
                  ),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _field(String label, TextEditingController ctrl, IconData icon, String hint, {TextInputType? type, bool isPassword = false, bool obscure = false, VoidCallback? onToggle}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: textDark, letterSpacing: 0.8)),
      const SizedBox(height: 8),
      TextFormField(
        controller: ctrl,
        keyboardType: type,
        obscureText: isPassword ? obscure : false,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textDark),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Color(0xFFB5CBB9), fontWeight: FontWeight.w600, fontSize: 14),
          prefixIcon: Icon(icon, color: textMuted, size: 20),
          suffixIcon: isPassword
              ? GestureDetector(onTap: onToggle, child: Icon(obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded, color: textMuted, size: 20))
              : null,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE8EFE9), width: 2)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE8EFE9), width: 2)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: greenAccent, width: 2)),
        ),
      ),
    ]);
  }
}