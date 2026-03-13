// lib/screens/Owner/settings_screens.dart
// ============================================================
// SCREEN 22 — Commission Settings
// SCREEN 23 — Owner Profile & Settings
// SCREEN 24 — Notifications
// SCREEN 15 — Off-App Credit List
// SCREEN 16 — Off-App Credit Detail
// All fully connected to DB
// ============================================================

import 'package:flutter/material.dart';
import 'package:sabzidukan/Screens/Login_Screen.dart';
import '../../services/api_service.dart';
import '../../services/auth_storage.dart';
import 'owner_constants.dart';

String fmtRs(double v) =>
    'Rs ${v.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';

String _fmtDate(dynamic d) {
  if (d == null) return '—';
  try {
    final dt = DateTime.parse(d.toString()).toLocal();
    return '${dt.day}/${dt.month}/${dt.year}';
  } catch (_) { return '—'; }
}

String _fmtDateTime(dynamic d) {
  if (d == null) return '—';
  try {
    final dt = DateTime.parse(d.toString()).toLocal();
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '${dt.day}/${dt.month}/${dt.year} $h:$m';
  } catch (_) { return '—'; }
}

// ============================================================
// SCREEN 22 — Commission Settings
// ============================================================
class CommissionSettingsScreen extends StatefulWidget {
  const CommissionSettingsScreen({super.key});
  @override
  State<CommissionSettingsScreen> createState() => _CommissionSettingsScreenState();
}

class _CommissionSettingsScreenState extends State<CommissionSettingsScreen> {
  bool _isUrdu = false;
  bool _isEditing = false;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;

  double _currentRate = 0;
  List<Map<String, dynamic>> _history = [];
  final _ctrl = TextEditingController();

  @override
  void initState() { super.initState(); _fetch(); }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  Future<void> _fetch() async {
    setState(() { _isLoading = true; _error = null; });
    final res = await ApiService.getCommission();
    if (!mounted) return;
    if (res['success'] == true) {
      final data = res['data'];
      setState(() {
        _currentRate = double.tryParse(data['currentRate']?.toString() ?? '0') ?? 0;
        _history = List<Map<String, dynamic>>.from(data['history'] ?? []);
        _ctrl.text = _currentRate.toString();
        _isLoading = false;
      });
    } else {
      setState(() { _error = res['message'] ?? 'Failed to load'; _isLoading = false; });
    }
  }

  Future<void> _save() async {
    final newRate = double.tryParse(_ctrl.text.trim());
    if (newRate == null || newRate <= 0 || newRate > 100) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_isUrdu ? 'درست ریٹ درج کریں' : 'Enter a valid rate (1-100)'),
        backgroundColor: const Color(0xFFEF4444),
      ));
      return;
    }
    setState(() => _isSaving = true);
    final res = await ApiService.updateCommission(newRate);
    if (!mounted) return;
    setState(() { _isSaving = false; _isEditing = false; });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(res['success'] == true
          ? (_isUrdu ? 'کمیشن ریٹ اپ ڈیٹ ہو گیا' : 'Commission rate updated!')
          : res['message'] ?? 'Error'),
      backgroundColor: res['success'] == true ? greenAccent : const Color(0xFFEF4444),
    ));
    if (res['success'] == true) _fetch();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(
            context: context,
            titleEn: 'Commission Settings',
            titleUr: 'کمیشن سیٹنگز',
            isUrdu: _isUrdu,
            onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: greenAccent))
                : _error != null
                    ? _buildError()
                    : RefreshIndicator(
                        color: greenAccent,
                        onRefresh: _fetch,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          child: Column(children: [

                            // ── Current Rate Card ──
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [greenDark, greenMid],
                                ),
                                borderRadius: BorderRadius.circular(22),
                              ),
                              child: Column(children: [
                                Text(
                                  _isUrdu ? 'موجودہ کمیشن ریٹ' : 'Current Commission Rate',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.7),
                                    fontSize: 13, fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                _isEditing
                                    ? Row(children: [
                                        Expanded(
                                          child: TextField(
                                            controller: _ctrl,
                                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                            style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900),
                                            decoration: const InputDecoration(
                                              border: InputBorder.none,
                                              suffix: Text('%', style: TextStyle(color: greenAccent, fontSize: 28, fontWeight: FontWeight.w900)),
                                            ),
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: _isSaving ? null : _save,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                            decoration: BoxDecoration(color: greenAccent, borderRadius: BorderRadius.circular(16)),
                                            child: _isSaving
                                                ? const SizedBox(width: 20, height: 20,
                                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                                : Text(
                                                    _isUrdu ? 'محفوظ کریں' : 'Save',
                                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                                                  ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        GestureDetector(
                                          onTap: () {
                                            _ctrl.text = _currentRate.toString();
                                            setState(() => _isEditing = false);
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withOpacity(0.15),
                                              borderRadius: BorderRadius.circular(16),
                                            ),
                                            child: const Text('Cancel', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                                          ),
                                        ),
                                      ])
                                    : Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                        Text(
                                          '${_currentRate.toStringAsFixed(1)}%',
                                          style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.w900),
                                        ),
                                        GestureDetector(
                                          onTap: () => setState(() => _isEditing = true),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withOpacity(0.15),
                                              borderRadius: BorderRadius.circular(16),
                                              border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.5),
                                            ),
                                            child: Row(children: [
                                              const Icon(Icons.edit_rounded, color: Colors.white, size: 16),
                                              const SizedBox(width: 6),
                                              Text(
                                                _isUrdu ? 'ترمیم' : 'Edit',
                                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                                              ),
                                            ]),
                                          ),
                                        ),
                                      ]),
                              ]),
                            ),

                            const SizedBox(height: 20),

                            // ── Change History ──
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                _isUrdu ? 'تبدیلیوں کی تاریخ' : 'Change History',
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textDark),
                              ),
                            ),
                            const SizedBox(height: 10),

                            _history.isEmpty
                                ? Container(
                                    padding: const EdgeInsets.all(24),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    child: Center(child: Text(
                                      _isUrdu ? 'کوئی تبدیلی نہیں' : 'No changes recorded yet',
                                      style: const TextStyle(color: textMuted),
                                    )),
                                  )
                                : Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(18),
                                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)],
                                    ),
                                    child: Column(
                                      children: _history.asMap().entries.map((entry) {
                                        final i = entry.key;
                                        final h = entry.value;
                                        final oldRate = h['old_rate']?.toString() ?? '—';
                                        final newRate = h['new_rate']?.toString() ?? '—';
                                        final changedBy = h['changedByName'] ?? 'Owner';
                                        return Column(children: [
                                          Padding(
                                            padding: const EdgeInsets.all(14),
                                            child: Row(children: [
                                              Container(
                                                width: 40, height: 40,
                                                decoration: BoxDecoration(
                                                  color: greenAccent.withOpacity(0.12),
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                child: const Center(child: Icon(Icons.percent_rounded, color: greenAccent, size: 20)),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                                Text(
                                                  '${_isUrdu ? 'ریٹ تبدیل:' : 'Changed:'} $oldRate% → $newRate%',
                                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textDark),
                                                ),
                                                Text(
                                                  '${_fmtDateTime(h['changed_at'])} · $changedBy',
                                                  style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600),
                                                ),
                                              ])),
                                              Text(
                                                '$newRate%',
                                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: greenAccent),
                                              ),
                                            ]),
                                          ),
                                          if (i < _history.length - 1)
                                            const Divider(height: 1, color: Color(0xFFE8EFE9), indent: 66),
                                        ]);
                                      }).toList(),
                                    ),
                                  ),
                            const SizedBox(height: 30),
                          ]),
                        ),
                      ),
          ),
        ]),
      ),
    );
  }

  Widget _buildError() => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Icon(Icons.wifi_off_rounded, size: 48, color: textMuted),
    const SizedBox(height: 12),
    Text(_error!, style: const TextStyle(color: textMuted)),
    const SizedBox(height: 12),
    ElevatedButton(
      onPressed: _fetch,
      style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white),
      child: Text(_isUrdu ? 'دوبارہ کوشش' : 'Retry'),
    ),
  ]));
}

// ============================================================
// SCREEN 23 — Owner Profile & Settings
// ============================================================
class OwnerProfileScreen extends StatefulWidget {
  final bool embedded;
  const OwnerProfileScreen({super.key, this.embedded = false});
  @override
  State<OwnerProfileScreen> createState() => _OwnerProfileScreenState();
}

class _OwnerProfileScreenState extends State<OwnerProfileScreen> {
  bool _isUrdu = false;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;

  Map<String, dynamic>? _settings;
  Map<String, dynamic>? _owner;

  // Edit controllers
  final _shopNameCtrl = TextEditingController();
  final _addressCtrl  = TextEditingController();
  final _phoneCtrl    = TextEditingController();
  final _currPwCtrl   = TextEditingController();
  final _newPwCtrl    = TextEditingController();

  @override
  void initState() { super.initState(); _fetch(); }

  @override
  void dispose() {
    _shopNameCtrl.dispose();
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    _currPwCtrl.dispose();
    _newPwCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    setState(() { _isLoading = true; _error = null; });
    final res = await ApiService.getSettings();
    if (!mounted) return;
    if (res['success'] == true) {
      final data = res['data'];
      final settings = Map<String, dynamic>.from(data['settings'] ?? {});
      final owner    = Map<String, dynamic>.from(data['owner']    ?? {});
      _shopNameCtrl.text = settings['shop_name'] ?? '';
      _addressCtrl.text  = settings['address']   ?? '';
      _phoneCtrl.text    = settings['phone']      ?? '';
      setState(() { _settings = settings; _owner = owner; _isLoading = false; });
    } else {
      setState(() { _error = res['message'] ?? 'Failed to load'; _isLoading = false; });
    }
  }

  Future<void> _saveSettings() async {
    setState(() => _isSaving = true);
    final res = await ApiService.updateSettings({
      'shopName': _shopNameCtrl.text.trim(),
      'address':  _addressCtrl.text.trim(),
      'phone':    _phoneCtrl.text.trim(),
    });
    if (!mounted) return;
    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(res['success'] == true
          ? (_isUrdu ? 'سیٹنگز محفوظ!' : 'Settings saved!')
          : res['message'] ?? 'Error'),
      backgroundColor: res['success'] == true ? greenAccent : const Color(0xFFEF4444),
    ));
    if (res['success'] == true) _fetch();
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_isUrdu ? 'لاگ آؤٹ؟' : 'Logout?'),
        content: Text(_isUrdu ? 'کیا آپ لاگ آؤٹ کرنا چاہتے ہیں؟' : 'Are you sure you want to logout?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(_isUrdu ? 'منسوخ' : 'Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444), foregroundColor: Colors.white),
            child: Text(_isUrdu ? 'لاگ آؤٹ' : 'Logout'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await AuthStorage.clearAll();
    if (!mounted) return;
Navigator.of(context).pushAndRemoveUntil(
  MaterialPageRoute(builder: (_) => const LoginScreen()),
  (route) => false,
);  }

  void _showEditShopSheet() {
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: _sheet(children: [
            _sheetTitle(ctx, _isUrdu ? 'دکان کی معلومات' : 'Shop Details'),
            const SizedBox(height: 16),
            _field(_shopNameCtrl, _isUrdu ? 'دکان کا نام' : 'Shop Name', Icons.store_rounded),
            const SizedBox(height: 10),
            _field(_addressCtrl, _isUrdu ? 'پتہ' : 'Address', Icons.location_on_rounded),
            const SizedBox(height: 10),
            _field(_phoneCtrl, _isUrdu ? 'فون نمبر' : 'Phone', Icons.phone_rounded,
                keyboard: TextInputType.phone),
            const SizedBox(height: 16),
            _saveBtn(_isUrdu ? 'محفوظ کریں' : 'Save Changes', () async {
              Navigator.pop(ctx);
              await _saveSettings();
            }),
          ]),
        ),
      ),
    );
  }

  void _showChangePasswordSheet() {
    _currPwCtrl.clear();
    _newPwCtrl.clear();
    bool saving = false;
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: _sheet(children: [
            _sheetTitle(ctx, _isUrdu ? 'پاس ورڈ تبدیل کریں' : 'Change Password'),
            const SizedBox(height: 16),
            _field(_currPwCtrl, _isUrdu ? 'موجودہ پاس ورڈ' : 'Current Password',
                Icons.lock_outline_rounded, obscure: true),
            const SizedBox(height: 10),
            _field(_newPwCtrl, _isUrdu ? 'نیا پاس ورڈ' : 'New Password',
                Icons.lock_rounded, obscure: true),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity, height: 52,
              child: ElevatedButton(
                onPressed: saving ? null : () async {
                  if (_currPwCtrl.text.isEmpty || _newPwCtrl.text.length < 6) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(_isUrdu ? 'پاس ورڈ کم از کم 6 حروف' : 'New password must be 6+ characters'),
                      backgroundColor: const Color(0xFFEF4444),
                    ));
                    return;
                  }
                  set(() => saving = true);
                  final res = await ApiService.changeOwnerPassword(
                    currentPassword: _currPwCtrl.text,
                    newPassword: _newPwCtrl.text,
                  );
                  set(() => saving = false);
                  if (!mounted) return;
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(res['success'] == true
                        ? (_isUrdu ? 'پاس ورڈ تبدیل ہو گیا!' : 'Password changed!')
                        : res['message'] ?? 'Error'),
                    backgroundColor: res['success'] == true ? greenAccent : const Color(0xFFEF4444),
                  ));
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3B82F6), foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: saving
                    ? const SizedBox(width: 22, height: 22,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                    : Text(_isUrdu ? 'تبدیل کریں' : 'Change Password',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(
            context: context,
            titleEn: 'Profile & Settings',
            titleUr: 'پروفائل اور سیٹنگز',
            isUrdu: _isUrdu,
            onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: greenAccent))
                : _error != null
                    ? _buildError()
                    : RefreshIndicator(
                        color: greenAccent,
                        onRefresh: _fetch,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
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
                                  width: 64, height: 64,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(colors: [greenAccent, greenMid]),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Center(child: Text(
                                    (_owner?['full_name'] ?? 'O').toString().substring(0, 1).toUpperCase(),
                                    style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900),
                                  )),
                                ),
                                const SizedBox(width: 16),
                                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(
                                    _owner?['full_name'] ?? 'Owner',
                                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: textDark),
                                  ),
                                  Text(
                                    _owner?['unique_id'] ?? '',
                                    style: const TextStyle(fontSize: 13, color: textMuted, fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    _settings?['shop_name'] ?? 'SabziDukan',
                                    style: const TextStyle(fontSize: 13, color: greenAccent, fontWeight: FontWeight.w700),
                                  ),
                                ])),
                              ]),
                            ),

                            const SizedBox(height: 16),

                            // ── Shop Details ──
                            _settingsSection(
                              _isUrdu ? 'دکان کی معلومات' : 'Shop Details',
                              [
                                _settingsItem(Icons.store_rounded, _isUrdu ? 'دکان کا نام' : 'Shop Name',
                                    _settings?['shop_name'] ?? '', _showEditShopSheet),
                                _settingsItem(Icons.location_on_rounded, _isUrdu ? 'پتہ' : 'Address',
                                    _settings?['address'] ?? '', _showEditShopSheet),
                                _settingsItem(Icons.phone_rounded, _isUrdu ? 'فون نمبر' : 'Phone',
                                    _settings?['phone'] ?? '', _showEditShopSheet),
                              ],
                            ),

                            const SizedBox(height: 12),

                            // ── Account ──
                            _settingsSection(
                              _isUrdu ? 'اکاؤنٹ' : 'Account',
                              [
                                _settingsItem(Icons.lock_rounded, _isUrdu ? 'پاس ورڈ تبدیل کریں' : 'Change Password',
                                    '', _showChangePasswordSheet),
                                _settingsItem(
                                  Icons.language_rounded,
                                  _isUrdu ? 'زبان' : 'Language',
                                  _isUrdu ? 'اردو' : 'English',
                                  () => setState(() => _isUrdu = !_isUrdu),
                                ),
                              ],
                            ),

                            const SizedBox(height: 20),

                            // ── Logout ──
                            SizedBox(
                              width: double.infinity, height: 52,
                              child: ElevatedButton.icon(
                                onPressed: _logout,
                                icon: const Icon(Icons.logout_rounded, size: 20),
                                label: Text(
                                  _isUrdu ? 'لاگ آؤٹ' : 'Logout',
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFEF4444),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                ),
                              ),
                            ),

                            const SizedBox(height: 30),
                          ]),
                        ),
                      ),
          ),
        ]),
      ),
    );
  }

  Widget _buildError() => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Icon(Icons.wifi_off_rounded, size: 48, color: textMuted),
    const SizedBox(height: 12),
    Text(_error!, style: const TextStyle(color: textMuted)),
    const SizedBox(height: 12),
    ElevatedButton(
      onPressed: _fetch,
      style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white),
      child: Text(_isUrdu ? 'دوبارہ کوشش' : 'Retry'),
    ),
  ]));

  Widget _settingsSection(String title, List<Widget> items) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(title, style: const TextStyle(
          fontSize: 13, fontWeight: FontWeight.w800, color: textMuted, letterSpacing: 0.5)),
      ),
      Container(
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
        ),
        child: Column(
          children: items.asMap().entries.map((e) => Column(children: [
            e.value,
            if (e.key < items.length - 1)
              const Divider(height: 1, color: Color(0xFFE8EFE9), indent: 54),
          ])).toList(),
        ),
      ),
    ],
  );

  Widget _settingsItem(IconData icon, String title, String value, VoidCallback onTap) =>
    GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(color: greenAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: Center(child: Icon(icon, color: greenAccent, size: 18)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textDark))),
          if (value.isNotEmpty)
            Flexible(child: Text(value,
              style: const TextStyle(fontSize: 12, color: textMuted, fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis, maxLines: 1)),
          const SizedBox(width: 6),
          const Icon(Icons.chevron_right_rounded, color: textMuted, size: 18),
        ]),
      ),
    );

  Widget _sheet({required List<Widget> children}) => Container(
    padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: children),
  );

  Widget _sheetTitle(BuildContext ctx, String title) => Row(children: [
    Expanded(child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: textDark))),
    GestureDetector(onTap: () => Navigator.pop(ctx), child: const Icon(Icons.close_rounded, color: textMuted)),
  ]);

  Widget _field(TextEditingController ctrl, String label, IconData icon,
      {TextInputType keyboard = TextInputType.text, bool obscure = false}) =>
    TextField(
      controller: ctrl, keyboardType: keyboard, obscureText: obscure,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 18, color: textMuted),
        filled: true, fillColor: cream,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: greenAccent, width: 2)),
      ),
    );

  Widget _saveBtn(String label, VoidCallback onTap) => SizedBox(
    width: double.infinity, height: 52,
    child: ElevatedButton(
      onPressed: _isSaving ? null : onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: greenAccent, foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
    ),
  );
}

// ============================================================
// SCREEN 24 — Notifications (Owner)
// ============================================================
class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});
  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  bool _isUrdu = false;
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _notifications = [];
  int _unreadCount = 0;

  @override
  void initState() { super.initState(); _fetch(); }

  Future<void> _fetch() async {
    setState(() { _isLoading = true; _error = null; });
    final res = await ApiService.getOwnerNotifications();
    if (!mounted) return;
    if (res['success'] == true) {
      setState(() {
        _notifications = List<Map<String, dynamic>>.from(res['data'] ?? []);
        _unreadCount   = res['unreadCount'] ?? 0;
        _isLoading     = false;
      });
    } else {
      setState(() { _error = res['message'] ?? 'Failed to load'; _isLoading = false; });
    }
  }

  Future<void> _markRead(int id, int index) async {
    setState(() => _notifications[index]['is_read'] = 1);
    await ApiService.markNotificationRead(id);
  }

  Future<void> _markAllRead() async {
    await ApiService.markAllNotificationsRead();
    _fetch();
  }

  IconData _iconForType(String? type) {
    switch (type) {
      case 'payment_received':   return Icons.payments_rounded;
      case 'overdue_alert':      return Icons.warning_rounded;
      case 'manager_edit':       return Icons.edit_rounded;
      case 'return_alert':       return Icons.assignment_return_rounded;
      case 'salary_credited':    return Icons.account_balance_wallet_rounded;
      case 'new_customer':       return Icons.person_add_rounded;
      case 'daily_summary':      return Icons.summarize_rounded;
      default:                   return Icons.notifications_rounded;
    }
  }

  Color _colorForType(String? type) {
    switch (type) {
      case 'payment_received':  return greenAccent;
      case 'overdue_alert':     return const Color(0xFFEF4444);
      case 'manager_edit':      return const Color(0xFFF59E0B);
      case 'return_alert':      return const Color(0xFFF59E0B);
      case 'salary_credited':   return const Color(0xFF3B82F6);
      case 'new_customer':      return const Color(0xFF8B5CF6);
      default:                  return greenAccent;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(
            context: context,
            titleEn: 'Notifications',
            titleUr: 'اطلاعات',
            isUrdu: _isUrdu,
            onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
            // Mark all read button in header area
          ),

          // ── Mark All Read bar ──
          if (!_isLoading && _unreadCount > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(children: [
                Text(
                  '$_unreadCount ${_isUrdu ? 'نئی اطلاعات' : 'unread'}',
                  style: const TextStyle(fontSize: 12, color: textMuted, fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: _markAllRead,
                  child: Text(
                    _isUrdu ? 'سب پڑھیں' : 'Mark all read',
                    style: const TextStyle(fontSize: 12, color: greenAccent, fontWeight: FontWeight.w700),
                  ),
                ),
              ]),
            ),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: greenAccent))
                : _error != null
                    ? _buildError()
                    : _notifications.isEmpty
                        ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.notifications_off_rounded, size: 52, color: textMuted.withOpacity(0.4)),
                            const SizedBox(height: 12),
                            Text(
                              _isUrdu ? 'کوئی اطلاع نہیں' : 'No notifications',
                              style: const TextStyle(color: textMuted, fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                          ]))
                        : RefreshIndicator(
                            color: greenAccent,
                            onRefresh: _fetch,
                            child: ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                              itemCount: _notifications.length,
                              itemBuilder: (_, i) {
                                final n    = _notifications[i];
                                final isRead  = n['is_read'] == 1 || n['is_read'] == true;
                                final type    = n['type']?.toString();
                                final color   = _colorForType(type);
                                final icon    = _iconForType(type);
                                final title   = _isUrdu
                                    ? (n['title_urdu'] ?? n['title'] ?? '')
                                    : (n['title'] ?? '');
                                final body    = _isUrdu
                                    ? (n['body_urdu']  ?? n['body']  ?? '')
                                    : (n['body']  ?? '');

                                return GestureDetector(
                                  onTap: () { if (!isRead) _markRead(n['id'], i); },
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: isRead ? Colors.white : color.withOpacity(0.05),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: isRead ? const Color(0xFFE8EFE9) : color.withOpacity(0.3),
                                        width: 1.5,
                                      ),
                                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)],
                                    ),
                                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      Container(
                                        width: 42, height: 42,
                                        decoration: BoxDecoration(
                                          color: color.withOpacity(0.12),
                                          borderRadius: BorderRadius.circular(13),
                                        ),
                                        child: Center(child: Icon(icon, color: color, size: 20)),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                        Row(children: [
                                          Expanded(child: Text(
                                            title.toString(),
                                            style: TextStyle(
                                              fontSize: 13, color: textDark,
                                              fontWeight: isRead ? FontWeight.w600 : FontWeight.w800,
                                            ),
                                          )),
                                          if (!isRead)
                                            Container(
                                              width: 8, height: 8,
                                              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                                            ),
                                        ]),
                                        const SizedBox(height: 3),
                                        Text(body.toString(),
                                            style: const TextStyle(fontSize: 11.5, color: textMuted, fontWeight: FontWeight.w600)),
                                        const SizedBox(height: 4),
                                        Text(
                                          _fmtDateTime(n['created_at']),
                                          style: const TextStyle(fontSize: 10, color: textMuted),
                                        ),
                                      ])),
                                    ]),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ]),
      ),
    );
  }

  Widget _buildError() => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Icon(Icons.wifi_off_rounded, size: 48, color: textMuted),
    const SizedBox(height: 12),
    Text(_error!, style: const TextStyle(color: textMuted)),
    const SizedBox(height: 12),
    ElevatedButton(
      onPressed: _fetch,
      style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white),
      child: Text(_isUrdu ? 'دوبارہ کوشش' : 'Retry'),
    ),
  ]));
}

// ============================================================
// SCREEN 15 — Off-App Credit Customer List
// ============================================================
class OffAppCreditListScreen extends StatefulWidget {
  const OffAppCreditListScreen({super.key});
  @override
  State<OffAppCreditListScreen> createState() => _OffAppCreditListScreenState();
}

class _OffAppCreditListScreenState extends State<OffAppCreditListScreen> {
  bool _isUrdu = false;
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _records = [];
  double _totalOutstanding = 0;

  @override
  void initState() { super.initState(); _fetch(); }

  Future<void> _fetch() async {
    setState(() { _isLoading = true; _error = null; });
    final res = await ApiService.getOffAppCustomers();
    if (!mounted) return;
    if (res['success'] == true) {
      final list = List<Map<String, dynamic>>.from(res['data'] ?? []);
      final total = list.fold<double>(0, (s, r) =>
          s + (double.tryParse(r['balance_due']?.toString() ?? '0') ?? 0));
      setState(() { _records = list; _totalOutstanding = total; _isLoading = false; });
    } else {
      setState(() { _error = res['message'] ?? 'Failed to load'; _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(
            context: context,
            titleEn: 'Off-App Credit Customers',
            titleUr: 'بغیر ایپ ادھار گاہک',
            isUrdu: _isUrdu,
            onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
          ),

          // ── Summary + Warning ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(children: [
              if (!_isLoading && _records.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE8EFE9)),
                  ),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                    _chip(Icons.people_rounded, _isUrdu ? 'ریکارڈز' : 'Records',
                        '${_records.length}', greenAccent),
                    Container(width: 1, height: 32, color: const Color(0xFFE8EFE9)),
                    _chip(Icons.currency_rupee_rounded, _isUrdu ? 'کل ادھار' : 'Total Due',
                        fmtRs(_totalOutstanding), const Color(0xFFEF4444)),
                  ]),
                ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.4), width: 1.5),
                ),
                child: Row(children: [
                  const Icon(Icons.info_outline_rounded, color: Color(0xFFF59E0B), size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(
                    _isUrdu
                        ? 'یہ وہ گاہک ہیں جو ایپ پر رجسٹر نہیں'
                        : 'These customers are not registered on the app',
                    style: const TextStyle(fontSize: 12, color: Color(0xFFF59E0B), fontWeight: FontWeight.w600),
                  )),
                ]),
              ),
            ]),
          ),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: greenAccent))
                : _error != null
                    ? _buildError()
                    : _records.isEmpty
                        ? Center(child: Text(
                            _isUrdu ? 'کوئی ریکارڈ نہیں' : 'No off-app records',
                            style: const TextStyle(color: textMuted, fontSize: 14, fontWeight: FontWeight.w600),
                          ))
                        : RefreshIndicator(
                            color: greenAccent,
                            onRefresh: _fetch,
                            child: ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: _records.length,
                              itemBuilder: (_, i) {
                                final o = _records[i];
                                final balance = double.tryParse(o['balance_due']?.toString() ?? '0') ?? 0.0;
                                return GestureDetector(
                                  onTap: () async {
                                    await Navigator.push(context, MaterialPageRoute(
                                      builder: (_) => OffAppCreditDetailScreen(
                                        recordId: o['id'] as int,
                                        isUrdu: _isUrdu,
                                      ),
                                    ));
                                    _fetch();
                                  },
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)],
                                    ),
                                    child: Row(children: [
                                      Container(
                                        width: 44, height: 44,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF59E0B).withOpacity(0.12),
                                          borderRadius: BorderRadius.circular(13),
                                        ),
                                        child: Center(child: Text(
                                          (o['full_name'] ?? '?').toString().substring(0, 1).toUpperCase(),
                                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFFF59E0B)),
                                        )),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                        Row(children: [
                                          Text(o['full_name'] ?? '',
                                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark)),
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF59E0B).withOpacity(0.15),
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              _isUrdu ? 'ایپ پر نہیں' : 'Not on App',
                                              style: const TextStyle(color: Color(0xFFF59E0B), fontSize: 9, fontWeight: FontWeight.w700),
                                            ),
                                          ),
                                        ]),
                                        Text(
                                          '${_isUrdu ? 'مینیجر:' : 'By:'} ${o['recordedByName'] ?? '—'} · ${_fmtDate(o['created_at'])}',
                                          style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600),
                                        ),
                                        if ((o['phone'] ?? '').toString().isNotEmpty)
                                          Text(o['phone'], style: const TextStyle(fontSize: 11, color: textMuted)),
                                      ])),
                                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                                        Text(
                                          fmtRs(balance),
                                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFFEF4444)),
                                        ),
                                        const Icon(Icons.chevron_right_rounded, color: textMuted, size: 16),
                                      ]),
                                    ]),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ]),
      ),
    );
  }

  Widget _chip(IconData icon, String label, String value, Color color) =>
    Column(mainAxisSize: MainAxisSize.min, children: [
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: color)),
      ]),
      const SizedBox(height: 2),
      Text(label, style: const TextStyle(fontSize: 10, color: textMuted)),
    ]);

  Widget _buildError() => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Icon(Icons.wifi_off_rounded, size: 48, color: textMuted),
    const SizedBox(height: 12),
    Text(_error!, style: const TextStyle(color: textMuted)),
    const SizedBox(height: 12),
    ElevatedButton(
      onPressed: _fetch,
      style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white),
      child: Text(_isUrdu ? 'دوبارہ کوشش' : 'Retry'),
    ),
  ]));
}

// ============================================================
// SCREEN 16 — Off-App Credit Detail
// ============================================================
class OffAppCreditDetailScreen extends StatefulWidget {
  final int recordId;
  final bool isUrdu;
  const OffAppCreditDetailScreen({super.key, required this.recordId, this.isUrdu = false});
  @override
  State<OffAppCreditDetailScreen> createState() => _OffAppCreditDetailScreenState();
}

class _OffAppCreditDetailScreenState extends State<OffAppCreditDetailScreen> {
  late bool _isUrdu;
  bool _isLoading = true;
  String? _error;

  Map<String, dynamic>? _customer;
  List<Map<String, dynamic>> _transactions = [];
  List<Map<String, dynamic>> _payments     = [];

  @override
  void initState() { super.initState(); _isUrdu = widget.isUrdu; _fetch(); }

  Future<void> _fetch() async {
    setState(() { _isLoading = true; _error = null; });
    final res = await ApiService.getOffAppDetail(widget.recordId);
    if (!mounted) return;
    if (res['success'] == true) {
      final d = res['data'];
      setState(() {
        _customer     = Map<String, dynamic>.from(d['customer'] ?? {});
        _transactions = List<Map<String, dynamic>>.from(d['transactions'] ?? []);
        _payments     = List<Map<String, dynamic>>.from(d['payments']     ?? []);
        _isLoading    = false;
      });
    } else {
      setState(() { _error = res['message'] ?? 'Failed to load'; _isLoading = false; });
    }
  }

  void _showPaymentSheet() {
    final amtCtrl   = TextEditingController();
    final notesCtrl = TextEditingController();
    bool saving = false;
    final balance = double.tryParse(_customer?['balance_due']?.toString() ?? '0') ?? 0.0;

    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Expanded(child: Text(_isUrdu ? 'ادائیگی درج کریں' : 'Record Payment',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: textDark))),
                GestureDetector(onTap: () => Navigator.pop(ctx),
                    child: const Icon(Icons.close_rounded, color: textMuted)),
              ]),
              const SizedBox(height: 12),
              if (balance > 0)
                Container(
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(10)),
                  child: Row(children: [
                    const Icon(Icons.info_outline_rounded, color: Color(0xFFEF4444), size: 16),
                    const SizedBox(width: 8),
                    Text('${_isUrdu ? 'بقایا:' : 'Outstanding:'} ${fmtRs(balance)}',
                        style: const TextStyle(fontSize: 13, color: Color(0xFFEF4444), fontWeight: FontWeight.w700)),
                  ]),
                ),
              TextField(
                controller: amtCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: _isUrdu ? 'رقم' : 'Amount (Rs)',
                  prefixIcon: const Icon(Icons.currency_rupee_rounded, size: 18, color: textMuted),
                  filled: true, fillColor: cream,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: greenAccent, width: 2)),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                decoration: InputDecoration(
                  labelText: _isUrdu ? 'نوٹ' : 'Notes (optional)',
                  prefixIcon: const Icon(Icons.notes_rounded, size: 18, color: textMuted),
                  filled: true, fillColor: cream,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE8EFE9))),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: greenAccent, width: 2)),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity, height: 52,
                child: ElevatedButton(
                  onPressed: saving ? null : () async {
                    final amt = double.tryParse(amtCtrl.text.trim());
                    if (amt == null || amt <= 0) return;
                    set(() => saving = true);
                    final res = await ApiService.recordOffAppPayment(
                      customerId: widget.recordId,
                      amount: amt,
                      notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
                    );
                    set(() => saving = false);
                    if (!mounted) return;
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(res['success'] == true
                          ? (_isUrdu ? 'ادائیگی محفوظ!' : 'Payment recorded!')
                          : res['message'] ?? 'Error'),
                      backgroundColor: res['success'] == true ? greenAccent : const Color(0xFFEF4444),
                    ));
                    if (res['success'] == true) _fetch();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: greenAccent, foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: saving
                      ? const SizedBox(width: 22, height: 22,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                      : Text(_isUrdu ? 'ادائیگی محفوظ کریں' : 'Save Payment',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [
          buildHeader(
            context: context,
            titleEn: 'Off-App Credit Detail',
            titleUr: 'ادھار کی تفصیل',
            isUrdu: _isUrdu,
            onLangToggle: () => setState(() => _isUrdu = !_isUrdu),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: greenAccent))
                : _error != null
                    ? _buildError()
                    : RefreshIndicator(
                        color: greenAccent,
                        onRefresh: _fetch,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          child: _buildContent(),
                        ),
                      ),
          ),
        ]),
      ),
    );
  }

  Widget _buildContent() {
    final c = _customer!;
    final balance     = double.tryParse(c['balance_due']?.toString()    ?? '0') ?? 0.0;
    final totalCredit = double.tryParse(c['total_credit']?.toString()   ?? '0') ?? 0.0;
    final totalPaid   = double.tryParse(c['total_paid']?.toString()     ?? '0') ?? 0.0;

    return Column(children: [
      // ── Profile Card ──
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)],
        ),
        child: Column(children: [
          Row(children: [
            Container(
              width: 54, height: 54,
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withOpacity(0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(child: Text(
                (c['full_name'] ?? '?').toString().substring(0, 1).toUpperCase(),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFFF59E0B)),
              )),
            ),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(c['full_name'] ?? '', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: textDark)),
              if ((c['phone'] ?? '').toString().isNotEmpty)
                Text(c['phone'], style: const TextStyle(fontSize: 12, color: textMuted)),
              if ((c['area_reference'] ?? '').toString().isNotEmpty)
                Text(c['area_reference'], style: const TextStyle(fontSize: 12, color: textMuted)),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _isUrdu ? 'ایپ پر نہیں' : 'Not on App',
                  style: const TextStyle(color: Color(0xFFF59E0B), fontSize: 10, fontWeight: FontWeight.w700),
                ),
              ),
            ])),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(fmtRs(balance),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFFEF4444))),
              Text(_isUrdu ? 'بقایا' : 'Outstanding',
                  style: const TextStyle(fontSize: 10, color: textMuted)),
            ]),
          ]),

          const SizedBox(height: 14),

          // Financial row
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cream, borderRadius: BorderRadius.circular(12),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _mini(_isUrdu ? 'کل ادھار' : 'Total Credit', fmtRs(totalCredit)),
              Container(width: 1, height: 32, color: const Color(0xFFE8EFE9)),
              _mini(_isUrdu ? 'موصول' : 'Received', fmtRs(totalPaid), color: greenAccent),
              Container(width: 1, height: 32, color: const Color(0xFFE8EFE9)),
              _mini(_isUrdu ? 'بقایا' : 'Balance', fmtRs(balance), color: const Color(0xFFEF4444)),
            ]),
          ),

          const SizedBox(height: 14),

          // Action buttons
          Row(children: [
            Expanded(child: ElevatedButton.icon(
              onPressed: _showPaymentSheet,
              icon: const Icon(Icons.payments_rounded, size: 18),
              label: Text(_isUrdu ? 'ادائیگی' : 'Payment',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              style: ElevatedButton.styleFrom(
                backgroundColor: greenAccent, foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            )),
          ]),
        ]),
      ),

      const SizedBox(height: 16),

      // ── Transactions ──
      if (_transactions.isNotEmpty) ...[
        Align(alignment: Alignment.centerLeft,
          child: Text(_isUrdu ? 'ٹرانزیکشن' : 'Transactions',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark))),
        const SizedBox(height: 8),
        ..._transactions.map((t) {
          final amt = double.tryParse(t['total_amount']?.toString() ?? '0') ?? 0.0;
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6)],
            ),
            child: Row(children: [
              Container(
                width: 38, height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.receipt_rounded, color: Color(0xFFF59E0B), size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t['txn_ref'] ?? 'TXN',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textDark)),
                if ((t['itemsSummary'] ?? '').toString().isNotEmpty)
                  Text(t['itemsSummary'], style: const TextStyle(fontSize: 10, color: textMuted),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(_fmtDateTime(t['created_at']), style: const TextStyle(fontSize: 10, color: textMuted)),
              ])),
              Text(fmtRs(amt),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFFEF4444))),
            ]),
          );
        }),
      ],

      // ── Payments ──
      if (_payments.isNotEmpty) ...[
        const SizedBox(height: 8),
        Align(alignment: Alignment.centerLeft,
          child: Text(_isUrdu ? 'ادائیگیاں' : 'Payments',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textDark))),
        const SizedBox(height: 8),
        ..._payments.map((p) {
          final amt = double.tryParse(p['amount']?.toString() ?? '0') ?? 0.0;
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6)],
            ),
            child: Row(children: [
              Container(
                width: 38, height: 38,
                decoration: BoxDecoration(
                  color: greenAccent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.payments_rounded, color: greenAccent, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(fmtRs(amt),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textDark)),
                Text('By: ${p['receivedByName'] ?? '—'}',
                    style: const TextStyle(fontSize: 10, color: textMuted)),
                Text(_fmtDateTime(p['paid_at']), style: const TextStyle(fontSize: 10, color: textMuted)),
              ])),
              Text(fmtRs(amt),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: greenAccent)),
            ]),
          );
        }),
      ],

      const SizedBox(height: 30),
    ]);
  }

  Widget _mini(String label, String value, {Color? color}) => Column(children: [
    Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color ?? textDark)),
    const SizedBox(height: 2),
    Text(label, style: const TextStyle(fontSize: 10, color: textMuted)),
  ]);

  Widget _buildError() => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Icon(Icons.wifi_off_rounded, size: 48, color: textMuted),
    const SizedBox(height: 12),
    Text(_error!, style: const TextStyle(color: textMuted)),
    const SizedBox(height: 12),
    ElevatedButton(
      onPressed: _fetch,
      style: ElevatedButton.styleFrom(backgroundColor: greenAccent, foregroundColor: Colors.white),
      child: Text(_isUrdu ? 'دوبارہ کوشش' : 'Retry'),
    ),
  ]));
}