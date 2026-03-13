// ============================================================
// SABZIDUKAN — CUSTOMER SCREENS
// File 4: customer_profile.dart
// Screens: 58 (Notifications) + 59 (Profile)
// FIX: "Switch to Vendor View" button now navigates to
//      VendorDashboardScreen(isUrdu, isAlsoCustomer: true)
// ============================================================
import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import 'Customer_Dashboard_Screen.dart';
import '../Owner/owner_constants.dart' hide statusBadge, sectionCard, rowItem;
import '../../services/auth_storage.dart';
import '../Login_Screen.dart';
import '../Vendor_Screen/vendor_screens.dart' show VendorDashboardScreen;

// ─────────────────────────────────────────────────────────────────────────────
// SCREEN 58 — CUSTOMER NOTIFICATIONS
// ─────────────────────────────────────────────────────────────────────────────
class CustomerNotificationScreen extends StatefulWidget {
  final bool isUrdu;
  const CustomerNotificationScreen({super.key, this.isUrdu = false});

  @override
  State<CustomerNotificationScreen> createState() =>
      _CustomerNotificationScreenState();
}

class _CustomerNotificationScreenState
    extends State<CustomerNotificationScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _notifications = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final r = await ApiService.getCustomerNotifications();
    if (!mounted) return;
    if (r['success'] == true) {
      setState(() {
        _notifications = List<Map<String, dynamic>>.from(r['data'] ?? []);
        _isLoading = false;
      });
      // Mark all as read after fetching
      await ApiService.markAllCustomerNotificationsRead();
    } else {
      setState(() => _isLoading = false);
    }
  }

  // Determine icon + color by notification type
  ({IconData icon, Color color}) _typeStyle(String type) {
    if (type.contains('overdue')) {
      return (icon: Icons.warning_rounded, color: const Color(0xFFEF4444));
    } else if (type.contains('due')) {
      return (icon: Icons.calendar_today_rounded, color: const Color(0xFFF59E0B));
    } else if (type.contains('payment')) {
      return (icon: Icons.payments_rounded, color: greenAccent);
    } else if (type.contains('return')) {
      return (icon: Icons.undo_rounded, color: const Color(0xFF6366F1));
    }
    return (icon: Icons.notifications_rounded, color: greenAccent);
  }

  @override
  Widget build(BuildContext context) {
    final unread = _notifications.where((n) => n['is_read'] == 0).length;

    return Directionality(
      textDirection: widget.isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: Column(children: [

          // ── Header ───────────────────────────────────────────────
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [greenDark, greenMid],
              ),
            ),
            child: SafeArea(bottom: false, child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Row(children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12)),
                    child: Icon(
                      widget.isUrdu
                          ? Icons.arrow_forward_ios_rounded
                          : Icons.arrow_back_ios_rounded,
                      color: Colors.white, size: 18),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    widget.isUrdu ? 'اطلاعات' : 'Notifications',
                    style: const TextStyle(
                      color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                  if (unread > 0)
                    Text(
                      '$unread ${widget.isUrdu ? 'نئی' : 'new'}',
                      style: const TextStyle(color: Colors.white60, fontSize: 12)),
                ])),
                // Mark all read button
                if (unread > 0)
                  GestureDetector(
                    onTap: () async {
                      await ApiService.markAllCustomerNotificationsRead();
                      setState(() {
                        _notifications = _notifications
                            .map((n) => {...n, 'is_read': 1})
                            .toList();
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10)),
                      child: Text(
                        widget.isUrdu ? 'سب پڑھیں' : 'Mark all read',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                    ),
                  ),
              ]),
            )),
          ),

          // ── Notifications list ────────────────────────────────────
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: greenAccent))
                : _notifications.isEmpty
                    ? _emptyView()
                    : RefreshIndicator(
                        color: greenAccent,
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _notifications.length,
                          itemBuilder: (_, i) {
                            final n = _notifications[i];
                            final isRead = n['is_read'] == 1;
                            final type = (n['type'] ?? '').toString();
                            final style = _typeStyle(type);

                            return GestureDetector(
                              onTap: () async {
                                if (!isRead) {
                                  await ApiService.markCustomerNotificationRead(
                                      toInt(n['id']));
                                  setState(() {
                                    _notifications[i] = {...n, 'is_read': 1};
                                  });
                                }
                                // TODO: navigate to relevant record
                              },
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: isRead
                                      ? Colors.white
                                      : style.color.withOpacity(0.04),
                                  borderRadius: BorderRadius.circular(16),
                                  border: isRead
                                      ? null
                                      : Border.all(
                                          color: style.color.withOpacity(0.2)),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.04),
                                      blurRadius: 8)
                                  ],
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: style.color.withOpacity(0.12),
                                        borderRadius: BorderRadius.circular(12)),
                                      child: Icon(style.icon,
                                          color: style.color, size: 18),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          n['title'] ?? '',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            color: isRead ? textMuted : textDark)),
                                        const SizedBox(height: 3),
                                        Text(
                                          n['message'] ?? '',
                                          style: const TextStyle(
                                            fontSize: 12, color: textMuted),
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis),
                                        const SizedBox(height: 5),
                                        Text(
                                          relTime(n['created_at']),
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: textMuted.withOpacity(0.7))),
                                      ],
                                    )),
                                    if (!isRead) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        width: 8, height: 8,
                                        margin: const EdgeInsets.only(top: 4),
                                        decoration: BoxDecoration(
                                          color: style.color,
                                          shape: BoxShape.circle)),
                                    ],
                                  ],
                                ),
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

  Widget _emptyView() => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.notifications_off_rounded,
          size: 56, color: textMuted.withOpacity(0.35)),
      const SizedBox(height: 14),
      Text(
        widget.isUrdu ? 'کوئی اطلاع نہیں' : 'No notifications',
        style: const TextStyle(
          fontSize: 16, fontWeight: FontWeight.w700, color: textMuted)),
      const SizedBox(height: 6),
      Text(
        widget.isUrdu
            ? 'جب واجب تاریخ قریب ہو گی تو اطلاع ملے گی'
            : 'You\'ll be notified when payments are due',
        style: const TextStyle(fontSize: 12, color: textMuted),
        textAlign: TextAlign.center),
    ]),
  );
}


// ─────────────────────────────────────────────────────────────────────────────
// SCREEN 59 — CUSTOMER PROFILE
// ─────────────────────────────────────────────────────────────────────────────
class CustomerProfileScreen extends StatefulWidget {
  final bool isUrdu;
  final bool standalone;
  final VoidCallback? onLangToggle;

  const CustomerProfileScreen({
    super.key,
    this.isUrdu = false,
    this.standalone = false,
    this.onLangToggle,
  });

  @override
  State<CustomerProfileScreen> createState() => _CustomerProfileScreenState();
}

class _CustomerProfileScreenState extends State<CustomerProfileScreen> {
  bool _isLoading = true;
Map<String, dynamic> _profile = {};
String? _userRole;

  // Password change
  final _oldPwCtrl = TextEditingController();
  final _newPwCtrl = TextEditingController();
  bool _showPwForm = false;
  bool _changingPw = false;
  bool _obscureOld = true;
  bool _obscureNew = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _oldPwCtrl.dispose();
    _newPwCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
  setState(() => _isLoading = true);
  final storedRole = await AuthStorage.getRole();
  final r = await ApiService.getCustomerProfile();
  if (!mounted) return;
  if (r['success'] == true) {
    setState(() {
      _profile = Map<String, dynamic>.from(r['data'] ?? {});
      _userRole = storedRole;
      _isLoading = false;
    });
  } else {
    setState(() {
      _userRole = storedRole;
      _isLoading = false;
    });
  }
}

  Future<void> _changePw() async {
    if (_oldPwCtrl.text.isEmpty || _newPwCtrl.text.isEmpty) {
      _showSnack(widget.isUrdu ? 'تمام خانے بھریں' : 'Fill all fields',
          isError: true);
      return;
    }
    if (_newPwCtrl.text.length < 6) {
      _showSnack(
        widget.isUrdu
            ? 'پاس ورڈ کم از کم 6 حروف کا ہو'
            : 'Password must be at least 6 characters',
        isError: true,
      );
      return;
    }
    setState(() => _changingPw = true);
    final r = await ApiService.changeCustomerPassword(
      currentPassword: _oldPwCtrl.text,
      newPassword: _newPwCtrl.text,
    );
    if (!mounted) return;
    setState(() => _changingPw = false);
    if (r['success'] == true) {
      _showSnack(widget.isUrdu ? 'پاس ورڈ تبدیل ہو گیا ✓' : 'Password changed ✓');
      _oldPwCtrl.clear();
      _newPwCtrl.clear();
      setState(() => _showPwForm = false);
    } else {
      _showSnack(r['message'] ?? 'Failed', isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? const Color(0xFFEF4444) : greenAccent,
      behavior: SnackBarBehavior.floating,
    ));
  }

  void _onLogout() {
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: widget.isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text(widget.isUrdu ? 'لاگ آؤٹ' : 'Logout'),
          content: Text(
            widget.isUrdu
                ? 'کیا آپ واقعی لاگ آؤٹ کرنا چاہتے ہیں؟'
                : 'Are you sure you want to logout?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(widget.isUrdu ? 'نہیں' : 'Cancel')),
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await AuthStorage.clearAll();
                if (context.mounted) {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  );
                }
              },
              child: Text(
                widget.isUrdu ? 'ہاں' : 'Logout',
                style: const TextStyle(color: Color(0xFFEF4444)))),
          ],
        ),
      ),
    );
  }

  // ── Switch to Vendor View ─────────────────────────────────
  // Uses pushReplacement so the back button on VendorDashboard
  // returns to Customer Dashboard, not this profile screen.
  void _switchToVendor() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => VendorDashboardScreen(
          isUrdu: widget.isUrdu,
          isAlsoCustomer: true, // enables "Switch back to Customer" in vendor profile
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
final isVendor = _profile['isVendor'] == true
    || _profile['isVendor'] == 1
    || _userRole == 'customer_vendor'
    || _userRole == 'vendor';
    final name = (_profile['fullName'] ?? 'C').toString();
    final initials = name.split(' ').map((w) => w.isNotEmpty ? w[0] : '').take(2).join().toUpperCase();

    final body = _isLoading
        ? const Center(child: CircularProgressIndicator(color: greenAccent))
        : ListView(
            padding: EdgeInsets.zero,
            children: [

              // ── Profile Header ──────────────────────────────────────
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [greenDark, greenMid],
                  ),
                ),
                child: SafeArea(bottom: false, child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                  child: Column(children: [
                    if (widget.standalone)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(12)),
                            child: Icon(
                              widget.isUrdu
                                  ? Icons.arrow_forward_ios_rounded
                                  : Icons.arrow_back_ios_rounded,
                              color: Colors.white, size: 18)),
                        ),
                      ),
                    if (widget.standalone) const SizedBox(height: 12),

                    // Avatar
                    Container(
                      width: 76, height: 76,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: Colors.white.withOpacity(0.4), width: 2.5)),
                      child: Center(child: Text(
                        initials,
                        style: const TextStyle(
                          fontSize: 28, fontWeight: FontWeight.w900,
                          color: Colors.white))),
                    ),
                    const SizedBox(height: 12),

                    Text(
                      name,
                      style: const TextStyle(
                        color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Text(
                      _profile['uniqueId'] ?? '',
                      style: const TextStyle(color: Colors.white60, fontSize: 12)),
                    if (_profile['phone'] != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        _profile['phone'],
                        style: const TextStyle(color: Colors.white54, fontSize: 12)),
                    ],

                    // Vendor chip
                    if (isVendor) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B).withOpacity(0.25),
                          borderRadius: BorderRadius.circular(20)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.store_rounded,
                              color: Color(0xFFF59E0B), size: 12),
                          const SizedBox(width: 5),
                          Text(
                            widget.isUrdu ? 'وینڈر بھی ہیں' : 'Also a Vendor',
                            style: const TextStyle(
                              color: Color(0xFFF59E0B),
                              fontSize: 11, fontWeight: FontWeight.w700)),
                        ]),
                      ),
                    ],
                  ]),
                )),
              ),

              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(children: [

                  // ── Profile Info ──────────────────────────────────────
                  sectionCard(
                    widget.isUrdu ? 'پروفائل معلومات' : 'Profile Info',
                    [
                      rowItem(widget.isUrdu ? 'پورا نام' : 'Full Name',
                          _profile['fullName'] ?? '—'),
                      if (_profile['nickname'] != null && (_profile['nickname'] as String).isNotEmpty)
                        rowItem(widget.isUrdu ? 'عرف نام' : 'Nickname',
                            _profile['nickname']),
                      rowItem(widget.isUrdu ? 'فون نمبر' : 'Phone',
                          _profile['phone'] ?? '—'),
                      rowItem(widget.isUrdu ? 'شناختی نمبر' : 'Unique ID',
                          _profile['uniqueId'] ?? '—'),
                      rowItem(widget.isUrdu ? 'رجسٹریشن تاریخ' : 'Member Since',
                          fmtDate(_profile['createdAt'])),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // ── Settings ──────────────────────────────────────────
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withOpacity(0.04), blurRadius: 10)
                      ],
                    ),
                    child: Column(children: [

                      // Language toggle
                      _settingTile(
                        icon: Icons.language_rounded,
                        title: widget.isUrdu ? 'زبان' : 'Language',
                        subtitle: widget.isUrdu ? 'اردو → English' : 'English → اردو',
                        onTap: () => widget.onLangToggle?.call(),
                      ),

                      const Divider(height: 1, indent: 56),

                      // Notifications
                      _settingTile(
                        icon: Icons.notifications_rounded,
                        title: widget.isUrdu ? 'اطلاعات' : 'Notifications',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CustomerNotificationScreen(
                                isUrdu: widget.isUrdu)),
                        ),
                      ),

                      const Divider(height: 1, indent: 56),

                      // Change password
                      _settingTile(
                        icon: Icons.lock_rounded,
                        title: widget.isUrdu ? 'پاس ورڈ تبدیل کریں' : 'Change Password',
                        onTap: () => setState(() => _showPwForm = !_showPwForm),
                        trailing: Icon(
                          _showPwForm
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          color: textMuted, size: 20),
                      ),

                      // Password form
                      if (_showPwForm) ...[
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                          child: Column(children: [
                            _pwField(
                              controller: _oldPwCtrl,
                              hint: widget.isUrdu ? 'موجودہ پاس ورڈ' : 'Current Password',
                              obscure: _obscureOld,
                              onToggle: () => setState(() => _obscureOld = !_obscureOld),
                            ),
                            const SizedBox(height: 8),
                            _pwField(
                              controller: _newPwCtrl,
                              hint: widget.isUrdu ? 'نیا پاس ورڈ' : 'New Password (min 6)',
                              obscure: _obscureNew,
                              onToggle: () => setState(() => _obscureNew = !_obscureNew),
                            ),
                            const SizedBox(height: 12),
                            GestureDetector(
                              onTap: _changingPw ? null : _changePw,
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(vertical: 13),
                                decoration: BoxDecoration(
                                  color: greenAccent,
                                  borderRadius: BorderRadius.circular(12)),
                                child: Center(
                                  child: _changingPw
                                      ? const SizedBox(
                                          width: 18, height: 18,
                                          child: CircularProgressIndicator(
                                              color: Colors.white, strokeWidth: 2))
                                      : Text(
                                          widget.isUrdu ? 'تبدیل کریں' : 'Change Password',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700))),
                              ),
                            ),
                          ]),
                        ),
                      ],

                      const Divider(height: 1, indent: 56),

                      // ── Switch to Vendor view (FR-01 dual role) ──────
                      if (isVendor) ...[
                        _settingTile(
                          icon: Icons.swap_horiz_rounded,
                          title: widget.isUrdu
                              ? 'وینڈر ویو پر جائیں'
                              : 'Switch to Vendor View',
                          subtitle: widget.isUrdu
                              ? 'آپ کا وینڈر اکاؤنٹ'
                              : 'View your vendor account',
                          iconColor: const Color(0xFFF59E0B),
                          onTap: _switchToVendor, // ← wired up
                        ),
                        const Divider(height: 1, indent: 56),
                      ],

                      // Logout
                      _settingTile(
                        icon: Icons.logout_rounded,
                        title: widget.isUrdu ? 'لاگ آؤٹ' : 'Logout',
                        iconColor: const Color(0xFFEF4444),
                        titleColor: const Color(0xFFEF4444),
                        onTap: _onLogout,
                        showChevron: false,
                      ),
                    ]),
                  ),

                  const SizedBox(height: 8),

                  // App version
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'SabziDukan v1.0.0',
                      style: TextStyle(
                        fontSize: 11,
                        color: textMuted.withOpacity(0.6),
                        fontWeight: FontWeight.w500)),
                  ),
                ]),
              ),
            ],
          );

    return widget.standalone
        ? Directionality(
            textDirection: widget.isUrdu ? TextDirection.rtl : TextDirection.ltr,
            child: Scaffold(backgroundColor: cream, body: body))
        : body;
  }

  Widget _settingTile({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
    Color iconColor = textDark,
    Color titleColor = textDark,
    Widget? trailing,
    bool showChevron = true,
  }) =>
      ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: iconColor, size: 18),
        ),
        title: Text(title,
            style: TextStyle(
              fontSize: 14, fontWeight: FontWeight.w700, color: titleColor)),
        subtitle: subtitle != null
            ? Text(subtitle,
                style: const TextStyle(fontSize: 12, color: textMuted))
            : null,
        trailing: trailing ??
            (showChevron
                ? const Icon(Icons.chevron_right_rounded, color: textMuted, size: 20)
                : null),
      );

  Widget _pwField({
    required TextEditingController controller,
    required String hint,
    required bool obscure,
    required VoidCallback onToggle,
  }) =>
      TextField(
        controller: controller,
        obscureText: obscure,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: textMuted, fontSize: 13),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: textMuted.withOpacity(0.3)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: textMuted.withOpacity(0.2)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: greenAccent),
          ),
          suffixIcon: GestureDetector(
            onTap: onToggle,
            child: Icon(
              obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded,
              color: textMuted, size: 18),
          ),
        ),
      );
}