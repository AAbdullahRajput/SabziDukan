import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'otp_verification_screen.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isUrdu = false;
  bool _isLoading = false;
  String _debugLog = ''; // ← shows debug info on screen

  static const Color greenDark = Color(0xFF1A3D2B);
  static const Color greenMid = Color(0xFF2D6A4F);
  static const Color greenAccent = Color(0xFF40C074);
  static const Color cream = Color(0xFFF8F5EE);
  static const Color textDark = Color(0xFF1A2E1F);
  static const Color textMuted = Color(0xFF7A9E85);

  Map<String, String> get lang => _isUrdu
      ? {
          'title': 'پاس ورڈ بھول گئے؟',
          'subtitle': 'اپنا فون نمبر درج کریں',
          'phone_label': 'فون نمبر',
          'phone_hint': '03XX-XXXXXXX',
          'send_btn': 'ری سیٹ کوڈ بھیجیں',
          'back_login': 'لاگ ان پر واپس جائیں',
          'phone_error': 'فون نمبر درج کریں',
          'lang_toggle': 'English',
          'tagline': 'سبزی دکان مینجمنٹ',
        }
      : {
          'title': 'Forgot Password?',
          'subtitle': "Enter your phone number and we'll send you a reset code",
          'phone_label': 'Phone Number',
          'phone_hint': '03XX-XXXXXXX',
          'send_btn': 'Send Reset Code',
          'back_login': '← Back to Login',
          'phone_error': 'Please enter your phone number',
          'lang_toggle': 'اردو',
          'tagline': 'Vegetable Shop Management',
        };

  void _log(String msg) {
    debugPrint('🔥 ForgotPW: $msg');
    if (mounted) {
      setState(() => _debugLog = msg);
    }
  }

  String _toE164(String phone) {
    final cleaned = phone.replaceAll(RegExp(r'[\s\-]'), '');
    if (cleaned.startsWith('0')) return '+92${cleaned.substring(1)}';
    if (cleaned.startsWith('+')) return cleaned;
    return '+92$cleaned';
  }

  void _sendOtp() {
    _log('🟡 Button tapped! phone=' + _phoneController.text);
    if (_formKey.currentState == null) { _log('❌ formKey is NULL'); return; }
    final isValid = _formKey.currentState!.validate();
    _log('Form valid: ' + isValid.toString());
    if (!isValid) return;

    final phone = _phoneController.text.trim();
    final phoneE164 = _toE164(phone);

    _log('Starting OTP for: $phoneE164');
    setState(() => _isLoading = true);

    try {
      FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phoneE164,
        timeout: const Duration(seconds: 60),

        codeSent: (String verificationId, int? resendToken) {
          _log('✅ codeSent! verificationId=${verificationId.substring(0, 10)}...');
          if (!mounted) {
            _log('❌ Widget not mounted after codeSent');
            return;
          }
          setState(() => _isLoading = false);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => OtpVerificationScreen(
                phone: phone,
                phoneE164: phoneE164,
                verificationId: verificationId,
                resendToken: resendToken,
                isUrdu: _isUrdu,
              ),
            ),
          );
        },

        verificationCompleted: (PhoneAuthCredential credential) {
          _log('✅ verificationCompleted (auto)');
          if (!mounted) return;
          setState(() => _isLoading = false);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => OtpVerificationScreen(
                phone: phone,
                phoneE164: phoneE164,
                autoCredential: credential,
                isUrdu: _isUrdu,
              ),
            ),
          );
        },

        verificationFailed: (FirebaseAuthException e) {
          _log('❌ verificationFailed: code=${e.code} msg=${e.message}');
          if (!mounted) return;
          setState(() => _isLoading = false);
          String msg = 'Failed: ${e.code} - ${e.message}';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(msg),
              backgroundColor: const Color(0xFFE05C5C),
              duration: const Duration(seconds: 8),
            ),
          );
        },

        codeAutoRetrievalTimeout: (String verificationId) {
          _log('⏰ codeAutoRetrievalTimeout');
          if (mounted) setState(() => _isLoading = false);
        },
      );
    } catch (e) {
      _log('💥 Exception: $e');
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Exception: $e'),
          backgroundColor: const Color(0xFFE05C5C),
          duration: const Duration(seconds: 8),
        ),
      );
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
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

                // ── DEBUG BOX (remove after testing) ──
                if (_debugLog.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1A2E),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('🔍 ', style: TextStyle(fontSize: 14)),
                        Expanded(
                          child: Text(
                            _debugLog,
                            style: const TextStyle(
                              color: Color(0xFF00FF88),
                              fontSize: 12,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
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

            const SizedBox(height: 24),

            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [greenAccent, Color(0xFF2D9E5F)]),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [BoxShadow(color: greenAccent.withOpacity(0.4), blurRadius: 16, offset: const Offset(0, 6))],
              ),
              child: const Center(child: Icon(Icons.lock_reset_rounded, color: Colors.white, size: 36)),
            ),

            const SizedBox(height: 14),

            RichText(
              text: const TextSpan(
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
                children: [
                  TextSpan(text: 'Sabzi', style: TextStyle(color: Colors.white)),
                  TextSpan(text: 'Dukan', style: TextStyle(color: greenAccent)),
                ],
              ),
            ),

            const SizedBox(height: 5),
            Text(lang['tagline']!,
                style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 11, fontWeight: FontWeight.w600)),

            const SizedBox(height: 28),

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
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(lang['title']!,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: textDark)),
          const SizedBox(height: 6),
          Text(lang['subtitle']!,
              style: const TextStyle(fontSize: 13.5, color: textMuted, fontWeight: FontWeight.w600)),

          const SizedBox(height: 28),

          Text(lang['phone_label']!,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: textDark, letterSpacing: 0.8)),
          const SizedBox(height: 8),

          TextFormField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textDark),
            validator: (val) => val == null || val.isEmpty ? lang['phone_error'] : null,
            decoration: InputDecoration(
              hintText: lang['phone_hint'],
              hintStyle: const TextStyle(color: Color(0xFFB5CBB9), fontWeight: FontWeight.w600, fontSize: 14),
              prefixIcon: const Icon(Icons.phone_android_rounded, color: textMuted, size: 20),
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
          ),

          const SizedBox(height: 28),

          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _sendOtp,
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
                  : Text(lang['send_btn']!,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
            ),
          ),

          const SizedBox(height: 16),

          Center(
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Text(lang['back_login']!,
                  style: const TextStyle(color: greenMid, fontSize: 14, fontWeight: FontWeight.w700)),
            ),
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }
}