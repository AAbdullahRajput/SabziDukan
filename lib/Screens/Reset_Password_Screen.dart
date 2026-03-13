import 'package:flutter/material.dart';
import '../services/api_service.dart';

class ResetPasswordScreen extends StatefulWidget {
  final String phone;
  final String firebaseToken; // Firebase ID token (proof of phone ownership)
  final bool isUrdu;

  const ResetPasswordScreen({
    super.key,
    required this.phone,
    required this.firebaseToken,
    this.isUrdu = false,
  });

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  late bool _isUrdu;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;

  // Colors
  static const Color greenDark = Color(0xFF1A3D2B);
  static const Color greenMid = Color(0xFF2D6A4F);
  static const Color greenAccent = Color(0xFF40C074);
  static const Color cream = Color(0xFFF8F5EE);
  static const Color textDark = Color(0xFF1A2E1F);
  static const Color textMuted = Color(0xFF7A9E85);

  Map<String, String> get lang => _isUrdu
      ? {
          'title': 'نیا پاس ورڈ بنائیں',
          'subtitle': 'مضبوط پاس ورڈ بنائیں',
          'password_label': 'نیا پاس ورڈ',
          'password_hint': 'نیا پاس ورڈ درج کریں',
          'confirm_label': 'پاس ورڈ کی تصدیق',
          'confirm_hint': 'پاس ورڈ دوبارہ درج کریں',
          'save_btn': 'پاس ورڈ محفوظ کریں',
          'password_error': 'پاس ورڈ درج کریں',
          'password_length_error': 'پاس ورڈ کم از کم 6 حروف کا ہو',
          'confirm_error': 'پاس ورڈ کی تصدیق کریں',
          'match_error': 'پاس ورڈ میل نہیں کھاتے',
          'lang_toggle': 'English',
        }
      : {
          'title': 'Create New Password',
          'subtitle': 'Your identity has been verified. Set a new password.',
          'password_label': 'New Password',
          'password_hint': 'Enter new password',
          'confirm_label': 'Confirm Password',
          'confirm_hint': 'Re-enter your password',
          'save_btn': 'Save Password',
          'password_error': 'Please enter a password',
          'password_length_error': 'Password must be at least 6 characters',
          'confirm_error': 'Please confirm your password',
          'match_error': 'Passwords do not match',
          'lang_toggle': 'اردو',
        };

  void _saveNewPassword() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final response = await ApiService.resetPassword(
      phone: widget.phone,
      newPassword: _passwordController.text.trim(),
      firebaseToken: widget.firebaseToken,
    );

    setState(() => _isLoading = false);

    if (mounted) {
      if (response['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isUrdu ? 'پاس ورڈ کامیابی سے بدل گیا!' : 'Password reset successfully!'),
            backgroundColor: greenAccent,
          ),
        );
        // Pop all the way back to login
        Navigator.of(context).popUntil((route) => route.isFirst);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response['message'] ?? 'Failed to reset password'),
            backgroundColor: const Color(0xFFE05C5C),
          ),
        );
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _isUrdu = widget.isUrdu;
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                _buildHeader(),
                _buildForm(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [greenDark, greenMid],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5),
                      ),
                      child: Icon(
                        _isUrdu ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_rounded,
                        color: Colors.white, size: 18,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => setState(() => _isUrdu = !_isUrdu),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8, height: 8,
                            decoration: const BoxDecoration(color: greenAccent, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 7),
                          Text(lang['lang_toggle']!,
                              style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // Shield/check icon
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [greenAccent, Color(0xFF2D9E5F)]),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [BoxShadow(color: greenAccent.withOpacity(0.4), blurRadius: 16, offset: const Offset(0, 6))],
              ),
              child: const Center(child: Icon(Icons.shield_rounded, color: Colors.white, size: 36)),
            ),

            const SizedBox(height: 14),

            // Verified badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: greenAccent.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: greenAccent.withOpacity(0.5), width: 1.5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.verified_rounded, color: greenAccent, size: 14),
                  const SizedBox(width: 6),
                  Text(
                    _isUrdu ? 'تصدیق ہو گئی ✓' : 'Identity Verified ✓',
                    style: const TextStyle(color: greenAccent, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            Container(
              height: 32,
              decoration: const BoxDecoration(
                color: cream,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Container(
      color: cream,
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(lang['title']!,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: textDark)),
          const SizedBox(height: 6),
          Text(lang['subtitle']!,
              style: const TextStyle(fontSize: 13.5, color: textMuted, fontWeight: FontWeight.w600)),

          const SizedBox(height: 28),

          // New Password
          _buildLabel(lang['password_label']!),
          const SizedBox(height: 8),
          _buildPasswordField(
            controller: _passwordController,
            hint: lang['password_hint']!,
            obscure: _obscurePassword,
            onToggle: () => setState(() => _obscurePassword = !_obscurePassword),
            validator: (val) {
              if (val == null || val.isEmpty) return lang['password_error'];
              if (val.length < 6) return lang['password_length_error'];
              return null;
            },
          ),

          const SizedBox(height: 18),

          // Confirm Password
          _buildLabel(lang['confirm_label']!),
          const SizedBox(height: 8),
          _buildPasswordField(
            controller: _confirmPasswordController,
            hint: lang['confirm_hint']!,
            obscure: _obscureConfirm,
            onToggle: () => setState(() => _obscureConfirm = !_obscureConfirm),
            validator: (val) {
              if (val == null || val.isEmpty) return lang['confirm_error'];
              if (val != _passwordController.text) return lang['match_error'];
              return null;
            },
          ),

          const SizedBox(height: 32),

          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _saveNewPassword,
              style: ElevatedButton.styleFrom(
                backgroundColor: greenAccent,
                foregroundColor: Colors.white,
                elevation: 6,
                shadowColor: greenAccent.withOpacity(0.4),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 24, height: 24,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                  : Text(lang['save_btn']!,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(text,
        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: textDark, letterSpacing: 0.8));
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String hint,
    required bool obscure,
    required VoidCallback onToggle,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textDark),
      validator: validator,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFFB5CBB9), fontWeight: FontWeight.w600, fontSize: 14),
        prefixIcon: const Icon(Icons.lock_rounded, color: textMuted, size: 20),
        suffixIcon: GestureDetector(
          onTap: onToggle,
          child: Icon(
            obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded,
            color: textMuted, size: 20,
          ),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE8EFE9), width: 2)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE8EFE9), width: 2)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: greenAccent, width: 2)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE05C5C), width: 2)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE05C5C), width: 2)),
      ),
    );
  }
}