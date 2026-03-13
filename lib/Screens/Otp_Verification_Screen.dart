import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'reset_password_screen.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String phone;
  final String phoneE164;
  final String? verificationId;
  final int? resendToken;
  final PhoneAuthCredential? autoCredential;
  final bool isUrdu;

  const OtpVerificationScreen({
    super.key,
    required this.phone,
    required this.phoneE164,
    this.verificationId,
    this.resendToken,
    this.autoCredential,
    this.isUrdu = false,
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  // 6 individual controllers for each OTP digit
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  late bool _isUrdu;
  bool _isLoading = false;
  bool _isResending = false;
  int _resendCountdown = 60;
  late String? _verificationId;
  int? _resendToken;

  // Colors
  static const Color greenDark = Color(0xFF1A3D2B);
  static const Color greenMid = Color(0xFF2D6A4F);
  static const Color greenAccent = Color(0xFF40C074);
  static const Color cream = Color(0xFFF8F5EE);
  static const Color textDark = Color(0xFF1A2E1F);
  static const Color textMuted = Color(0xFF7A9E85);

  Map<String, String> get lang => _isUrdu
      ? {
          'title': 'کوڈ درج کریں',
          'subtitle': 'ہم نے آپ کو 6 ہندسوں کا کوڈ بھیجا:',
          'verify_btn': 'تصدیق کریں',
          'resend': 'کوڈ دوبارہ بھیجیں',
          'resend_in': 'دوبارہ بھیجیں',
          'seconds': 'سیکنڈ بعد',
          'lang_toggle': 'English',
          'otp_error': 'براہ کرم مکمل OTP کوڈ درج کریں',
          'invalid_otp': 'غلط کوڈ۔ دوبارہ کوشش کریں',
        }
      : {
          'title': 'Enter Verification Code',
          'subtitle': "We've sent a 6-digit code to:",
          'verify_btn': 'Verify Code',
          'resend': 'Resend Code',
          'resend_in': 'Resend in',
          'seconds': 's',
          'lang_toggle': 'اردو',
          'otp_error': 'Please enter the full OTP code',
          'invalid_otp': 'Invalid OTP. Please try again.',
        };

  @override
  void initState() {
    super.initState();
    _isUrdu = widget.isUrdu;
    _verificationId = widget.verificationId;
    _resendToken = widget.resendToken;
    _startCountdown();

    // If Android auto-verified, proceed automatically
    if (widget.autoCredential != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _verifyWithCredential(widget.autoCredential!);
      });
    }
  }

  void _startCountdown() {
    Future.delayed(const Duration(seconds: 1), () {
      if (!mounted) return;
      if (_resendCountdown > 0) {
        setState(() => _resendCountdown--);
        _startCountdown();
      }
    });
  }

  String get _otpCode => _controllers.map((c) => c.text).join();

  void _onOtpDigitChanged(int index, String value) {
    if (value.length == 1 && index < 5) {
      _focusNodes[index + 1].requestFocus();
    } else if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
    // Auto-verify when all 6 digits entered
    if (_otpCode.length == 6) {
      _verifyOtp();
    }
    setState(() {});
  }

  void _verifyOtp() async {
    final otp = _otpCode;
    if (otp.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(lang['otp_error']!), backgroundColor: const Color(0xFFE05C5C)),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: otp,
      );
      await _verifyWithCredential(credential);
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(lang['invalid_otp']!), backgroundColor: const Color(0xFFE05C5C)),
        );
      }
    }
  }

  Future<void> _verifyWithCredential(PhoneAuthCredential credential) async {
    try {
      // Sign in with Firebase just to verify the OTP
      final userCredential =
          await FirebaseAuth.instance.signInWithCredential(credential);
      final firebaseToken = await userCredential.user?.getIdToken() ?? '';

      setState(() => _isLoading = false);

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ResetPasswordScreen(
              phone: widget.phone,
              firebaseToken: firebaseToken,
              isUrdu: _isUrdu,
            ),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _isLoading = false);
      String msg = lang['invalid_otp']!;
      if (e.code == 'session-expired') msg = 'OTP expired. Please request a new one.';
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: const Color(0xFFE05C5C)),
        );
      }
    }
  }

  void _resendOtp() async {
    if (_resendCountdown > 0) return;
    setState(() => _isResending = true);

    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: widget.phoneE164,
      forceResendingToken: _resendToken,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (_) {},
      codeSent: (String verificationId, int? resendToken) {
        setState(() {
          _verificationId = verificationId;
          _resendToken = resendToken;
          _resendCountdown = 60;
          _isResending = false;
          // Clear boxes
          for (final c in _controllers) c.clear();
        });
        _startCountdown();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('OTP resent!'), backgroundColor: greenAccent),
        );
      },
      verificationFailed: (e) {
        setState(() => _isResending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to resend: ${e.message}'),
              backgroundColor: const Color(0xFFE05C5C)),
        );
      },
      codeAutoRetrievalTimeout: (_) => setState(() => _isResending = false),
    );
  }

  @override
  void dispose() {
    for (final c in _controllers) c.dispose();
    for (final f in _focusNodes) f.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: SingleChildScrollView(
          child: Column(
            children: [
              _buildHeader(),
              _buildBody(),
            ],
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

            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [greenAccent, Color(0xFF2D9E5F)]),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [BoxShadow(color: greenAccent.withOpacity(0.4), blurRadius: 16, offset: const Offset(0, 6))],
              ),
              child: const Center(child: Icon(Icons.sms_rounded, color: Colors.white, size: 36)),
            ),

            const SizedBox(height: 14),

            RichText(
              text: const TextSpan(
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                children: [
                  TextSpan(text: 'Sabzi', style: TextStyle(color: Colors.white)),
                  TextSpan(text: 'Dukan', style: TextStyle(color: greenAccent)),
                ],
              ),
            ),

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

  Widget _buildBody() {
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
          const SizedBox(height: 4),
          Text(widget.phone,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: greenMid)),

          const SizedBox(height: 32),

          // OTP Boxes
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(6, (i) => _buildOtpBox(i)),
          ),

          const SizedBox(height: 32),

          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _verifyOtp,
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
                  : Text(lang['verify_btn']!,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
            ),
          ),

          const SizedBox(height: 20),

          Center(
            child: _resendCountdown > 0
                ? Text(
                    '${lang['resend_in']} $_resendCountdown${lang['seconds']}',
                    style: const TextStyle(color: textMuted, fontSize: 13.5, fontWeight: FontWeight.w600),
                  )
                : GestureDetector(
                    onTap: _isResending ? null : _resendOtp,
                    child: _isResending
                        ? const SizedBox(
                            width: 20, height: 20,
                            child: CircularProgressIndicator(color: greenMid, strokeWidth: 2))
                        : Text(lang['resend']!,
                            style: const TextStyle(color: greenMid, fontSize: 13.5, fontWeight: FontWeight.w700)),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildOtpBox(int index) {
    final isFilled = _controllers[index].text.isNotEmpty;
    return SizedBox(
      width: 48,
      height: 56,
      child: TextFormField(
        controller: _controllers[index],
        focusNode: _focusNodes[index],
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 1,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: textDark),
        onChanged: (val) => _onOtpDigitChanged(index, val),
        decoration: InputDecoration(
          counterText: '',
          filled: true,
          fillColor: isFilled ? greenAccent.withOpacity(0.08) : Colors.white,
          contentPadding: EdgeInsets.zero,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: isFilled ? greenAccent : const Color(0xFFE8EFE9), width: 2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: isFilled ? greenAccent : const Color(0xFFE8EFE9), width: 2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: greenAccent, width: 2.5),
          ),
        ),
      ),
    );
  }
}