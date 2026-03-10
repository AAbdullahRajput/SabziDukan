import 'owner_constants.dart';
import 'package:flutter/material.dart';

// ============================================================
// SCREEN 10 â€” Add / Edit Manager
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
    _nameCtrl.dispose(); _phoneCtrl.dispose(); _passwordCtrl.dispose(); _salaryCtrl.dispose();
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
          buildHeader(context: context, titleEn: isEdit ? 'Edit Manager' : 'Add Manager', titleUr: isEdit ? 'Ù…ÛŒÙ†ÛŒØ¬Ø± Ù…ÛŒÚº ØªØ±Ù…ÛŒÙ…' : 'Ù…ÛŒÙ†ÛŒØ¬Ø± Ø´Ø§Ù…Ù„ Ú©Ø±ÛŒÚº', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _field(_isUrdu ? 'Ù¾ÙˆØ±Ø§ Ù†Ø§Ù…' : 'Full Name', _nameCtrl, Icons.person_rounded, _isUrdu ? 'Ù†Ø§Ù… Ø¯Ø±Ø¬ Ú©Ø±ÛŒÚº' : 'Enter full name'),
                const SizedBox(height: 16),
                _field(_isUrdu ? 'ÙÙˆÙ† Ù†Ù…Ø¨Ø±' : 'Phone Number', _phoneCtrl, Icons.phone_rounded, '03XX-XXXXXXX', type: TextInputType.phone),
                const SizedBox(height: 16),
                _field(_isUrdu ? 'Ù¾Ø§Ø³ ÙˆØ±Úˆ' : 'Password', _passwordCtrl, Icons.lock_rounded, _isUrdu ? 'Ù¾Ø§Ø³ ÙˆØ±Úˆ Ø¯Ø±Ø¬ Ú©Ø±ÛŒÚº' : 'Assign password',
                  isPassword: true, obscure: _obscure, onToggle: () => setState(() => _obscure = !_obscure)),
                const SizedBox(height: 16),
                _field(_isUrdu ? 'Ù…Ø§ÛØ§Ù†Û ØªÙ†Ø®ÙˆØ§Û' : 'Monthly Salary', _salaryCtrl, Icons.payments_rounded, '25000', type: TextInputType.number),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity, height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : () { setState(() => _isLoading = true); Future.delayed(const Duration(seconds: 1), () { setState(() => _isLoading = false); Navigator.pop(context); }); },
                    style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white, elevation: 6, shadowColor: greenAccent.withOpacity(0.4), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
                    child: _isLoading
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                        : Text(isEdit ? (_isUrdu ? 'ØªØ¨Ø¯ÛŒÙ„ÛŒØ§Úº Ù…Ø­ÙÙˆØ¸ Ú©Ø±ÛŒÚº' : 'Save Changes') : (_isUrdu ? 'Ù…ÛŒÙ†ÛŒØ¬Ø± Ø´Ø§Ù…Ù„ Ú©Ø±ÛŒÚº' : 'Add Manager'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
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
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Color(0xFFB5CBB9), fontWeight: FontWeight.w600, fontSize: 14),
          prefixIcon: Icon(icon, color: textMuted, size: 20),
          suffixIcon: isPassword ? GestureDetector(onTap: onToggle, child: Icon(obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded, color: textMuted, size: 20)) : null,
          filled: true, fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE8EFE9), width: 2)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE8EFE9), width: 2)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: greenAccent, width: 2)),
        ),
      ),
    ]);
  }
}
