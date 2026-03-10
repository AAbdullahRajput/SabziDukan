import 'owner_constants.dart';
import 'package:flutter/material.dart';

// ============================================================
// SCREEN 23 â€” Owner Profile & Settings
// ============================================================
class OwnerProfileScreen extends StatefulWidget {
  const OwnerProfileScreen({super.key});
  @override
  State<OwnerProfileScreen> createState() => _OwnerProfileScreenState();
}

class _OwnerProfileScreenState extends State<OwnerProfileScreen> {
  bool _isUrdu = false;
  bool _notifications = true;
  bool _overdueAlerts = true;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(context: context, titleEn: 'Profile & Settings', titleUr: 'Ù¾Ø±ÙˆÙØ§Ø¦Ù„ Ø§ÙˆØ± Ø³ÛŒÙ¹Ù†Ú¯Ø²', isUrdu: _isUrdu, onLangToggle: () => setState(() => _isUrdu = !_isUrdu)),
          Expanded(child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)]),
                child: Row(children: [
                  Container(
                    width: 64, height: 64,
                    decoration: BoxDecoration(gradient: const LinearGradient(colors: [greenAccent, greenMid]), borderRadius: BorderRadius.circular(20)),
                    child: const Center(child: Text('ðŸ‘¨â€ðŸ’¼', style: TextStyle(fontSize: 30))),
                  ),
                  const SizedBox(width: 16),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_isUrdu ? 'Ù…Ø§Ù„Ú© ØµØ§Ø­Ø¨' : 'Shop Owner', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: textDark)),
                    const Text('OWN001', style: TextStyle(fontSize: 13, color: textMuted, fontWeight: FontWeight.w600)),
                    Text(_isUrdu ? 'Ø³Ø¨Ø²ÛŒ Ø¯Ú©Ø§Ù†' : 'SabziDukan', style: const TextStyle(fontSize: 13, color: greenAccent, fontWeight: FontWeight.w700)),
                  ])),
                ]),
              ),
              const SizedBox(height: 16),
              _settingsSection(_isUrdu ? 'Ø¯Ú©Ø§Ù† Ú©ÛŒ Ù…Ø¹Ù„ÙˆÙ…Ø§Øª' : 'Shop Details', [
                _settingsItem(Icons.store_rounded, _isUrdu ? 'Ø¯Ú©Ø§Ù† Ú©Ø§ Ù†Ø§Ù…' : 'Shop Name', 'SabziDukan', () {}),
                _settingsItem(Icons.location_on_rounded, _isUrdu ? 'Ù¾ØªÛ' : 'Address', 'Lahore, Pakistan', () {}),
                _settingsItem(Icons.phone_rounded, _isUrdu ? 'ÙÙˆÙ† Ù†Ù…Ø¨Ø±' : 'Phone Number', '0312-3456789', () {}),
              ]),
              const SizedBox(height: 12),
              _settingsSection(_isUrdu ? 'Ø§Ú©Ø§Ø¤Ù†Ù¹' : 'Account', [
                _settingsItem(Icons.lock_rounded, _isUrdu ? 'Ù¾Ø§Ø³ ÙˆØ±Úˆ ØªØ¨Ø¯ÛŒÙ„ Ú©Ø±ÛŒÚº' : 'Change Password', '', () {}),
                _settingsItem(Icons.language_rounded, _isUrdu ? 'Ø²Ø¨Ø§Ù†' : 'Language', _isUrdu ? 'Ø§Ø±Ø¯Ùˆ' : 'English', () => setState(() => _isUrdu = !_isUrdu)),
              ]),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)]),
                child: Column(children: [
                  _toggleItem(_isUrdu ? 'Ø§Ø·Ù„Ø§Ø¹Ø§Øª' : 'Notifications', _notifications, (v) => setState(() => _notifications = v)),
                  Divider(height: 1, color: const Color(0xFFE8EFE9)),
                  _toggleItem(_isUrdu ? 'ÙˆØ§Ø¬Ø¨ Ø§Ù„Ø§Ø¯Ø§ Ø§Ù„Ø±Ù¹' : 'Overdue Alerts', _overdueAlerts, (v) => setState(() => _overdueAlerts = v)),
                ]),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity, height: 52,
                child: ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.logout_rounded, size: 20),
                  label: Text(_isUrdu ? 'Ù„Ø§Ú¯ Ø¢Ø¤Ù¹' : 'Logout', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                ),
              ),
              const SizedBox(height: 30),
            ]),
          )),
        ]),
      ),
    );
  }

  Widget _settingsSection(String title, List<Widget> items) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.only(left: 4, bottom: 8), child: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textMuted, letterSpacing: 0.5))),
      Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)]),
        child: Column(children: items.asMap().entries.map((e) => Column(children: [
          e.value,
          if (e.key < items.length - 1) Divider(height: 1, color: const Color(0xFFE8EFE9), indent: 54),
        ])).toList()),
      ),
    ]);
  }

  Widget _settingsItem(IconData icon, String title, String value, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(children: [
          Container(width: 36, height: 36, decoration: BoxDecoration(color: greenAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: Center(child: Icon(icon, color: greenAccent, size: 18))),
          const SizedBox(width: 12),
          Expanded(child: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textDark))),
          if (value.isNotEmpty) Text(value, style: const TextStyle(fontSize: 13, color: textMuted, fontWeight: FontWeight.w600)),
          const SizedBox(width: 6),
          const Icon(Icons.chevron_right_rounded, color: textMuted, size: 18),
        ]),
      ),
    );
  }

  Widget _toggleItem(String title, bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: [
        Expanded(child: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textDark))),
        Switch(value: value, onChanged: onChanged, activeColor: greenAccent),
      ]),
    );
  }
}
