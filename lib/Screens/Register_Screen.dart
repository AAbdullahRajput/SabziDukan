import 'package:flutter/material.dart';
import '../services/api_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // Controllers
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _nicknameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final TextEditingController _vendorNameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  // State
  bool _isUrdu = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isVendor = false;
  bool _isLoading = false;

  // Colors
  static const Color greenDark = Color(0xFF1A3D2B);
  static const Color greenMid = Color(0xFF2D6A4F);
  static const Color greenAccent = Color(0xFF40C074);
  static const Color cream = Color(0xFFF8F5EE);
  static const Color textDark = Color(0xFF1A2E1F);
  static const Color textMuted = Color(0xFF7A9E85);

  // Language strings
  Map<String, String> get lang => _isUrdu
      ? {
          'title': 'نیا اکاؤنٹ بنائیں',
          'subtitle': 'اپنی معلومات درج کریں',
          'full_name_label': 'پورا نام',
          'full_name_hint': 'اپنا پورا نام درج کریں',
          'phone_label': 'فون نمبر',
          'phone_hint': '03XX-XXXXXXX',
          'nickname_label': 'عرفی نام / مارکیٹ نام',
          'nickname_hint': 'آپ کا عرفی نام یا مارکیٹ میں پہچان',
          'password_label': 'پاس ورڈ',
          'password_hint': 'پاس ورڈ بنائیں',
          'confirm_password_label': 'پاس ورڈ کی تصدیق',
          'confirm_password_hint': 'دوبارہ پاس ورڈ درج کریں',
          'vendor_toggle': 'میں وینڈر کے طور پر بھی رجسٹر کرنا چاہتا ہوں',
          'vendor_name_label': 'وینڈر کا نام',
          'vendor_name_hint': 'آپ کا وینڈر نام یا پہچان',
          'register_btn': 'اکاؤنٹ بنائیں',
          'have_account': 'پہلے سے اکاؤنٹ ہے؟',
          'login_link': 'لاگ ان کریں',
          'full_name_error': 'پورا نام درج کریں',
          'phone_error': 'فون نمبر درج کریں',
          'nickname_error': 'عرفی نام درج کریں',
          'password_error': 'پاس ورڈ درج کریں',
          'password_length_error': 'پاس ورڈ کم از کم 6 حروف کا ہونا چاہیے',
          'confirm_password_error': 'پاس ورڈ کی تصدیق کریں',
          'password_match_error': 'پاس ورڈ میل نہیں کھاتے',
          'vendor_name_error': 'وینڈر کا نام درج کریں',
          'lang_toggle': 'English',
          'tagline': 'سبزی دکان مینجمنٹ',
          'id_note': 'آپ کی یونیک آئی ڈی خودکار بن جائے گی',
          'customer_tag': 'کسٹمر',
          'vendor_tag': 'وینڈر',
        }
      : {
          'title': 'Create New Account',
          'subtitle': 'Fill in your details below',
          'full_name_label': 'Full Name',
          'full_name_hint': 'Enter your full name',
          'phone_label': 'Phone Number',
          'phone_hint': '03XX-XXXXXXX',
          'nickname_label': 'Nickname / Market Name',
          'nickname_hint': 'Your nickname or market identity',
          'password_label': 'Password',
          'password_hint': 'Create a password',
          'confirm_password_label': 'Confirm Password',
          'confirm_password_hint': 'Re-enter your password',
          'vendor_toggle': 'I also want to register as a Vendor',
          'vendor_name_label': 'Vendor Name',
          'vendor_name_hint': 'Your vendor name or identifier',
          'register_btn': 'Create Account',
          'have_account': 'Already have an account?',
          'login_link': 'Login',
          'full_name_error': 'Please enter your full name',
          'phone_error': 'Please enter your phone number',
          'nickname_error': 'Please enter a nickname',
          'password_error': 'Please enter a password',
          'password_length_error': 'Password must be at least 6 characters',
          'confirm_password_error': 'Please confirm your password',
          'password_match_error': 'Passwords do not match',
          'vendor_name_error': 'Please enter your vendor name',
          'lang_toggle': 'اردو',
          'tagline': 'Vegetable Shop Management',
          'id_note': 'Your unique ID will be auto-generated',
          'customer_tag': 'Customer',
          'vendor_tag': 'Vendor',
        };

  void _handleRegister() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      final response = await ApiService.register(
        fullName: _fullNameController.text.trim(),
        phone: _phoneController.text.trim(),
        nickname: _nicknameController.text.trim(),
        password: _passwordController.text.trim(),
        isVendor: _isVendor,
        vendorName: _isVendor ? _vendorNameController.text.trim() : null,
      );

      setState(() => _isLoading = false);

      if (mounted) {
        if (response['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                _isUrdu ? 'اکاؤنٹ کامیابی سے بنا!' : 'Account created successfully!',
              ),
              backgroundColor: greenAccent,
            ),
          );
          // Go back to login screen
          Navigator.pop(context);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(response['message'] ?? 'Registration failed'),
              backgroundColor: const Color(0xFFE05C5C),
            ),
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _nicknameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _vendorNameController.dispose();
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
            // Top row — back button + lang toggle
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Back Button
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: Colors.white.withOpacity(0.25), width: 1.5),
                      ),
                      child: Icon(
                        _isUrdu
                            ? Icons.arrow_forward_ios_rounded
                            : Icons.arrow_back_ios_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),

                  // Language Toggle
                  GestureDetector(
                    onTap: () => setState(() => _isUrdu = !_isUrdu),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: Colors.white.withOpacity(0.25), width: 1.5),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: greenAccent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            lang['lang_toggle']!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Logo + Title
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [greenAccent, Color(0xFF2D9E5F)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: greenAccent.withOpacity(0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Text('🥦', style: TextStyle(fontSize: 26)),
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: const TextSpan(
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                        children: [
                          TextSpan(
                              text: 'Sabzi',
                              style: TextStyle(color: Colors.white)),
                          TextSpan(
                              text: 'Dukan',
                              style: TextStyle(color: greenAccent)),
                        ],
                      ),
                    ),
                    Text(
                      lang['tagline']!,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Role badges
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildRoleBadge(lang['customer_tag']!, Icons.person_rounded),
                if (_isVendor) ...[
                  const SizedBox(width: 8),
                  _buildRoleBadge(lang['vendor_tag']!, Icons.store_rounded,
                      isActive: true),
                ],
              ],
            ),

            const SizedBox(height: 24),

            // Curved bottom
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

  Widget _buildRoleBadge(String label, IconData icon,
      {bool isActive = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: isActive
            ? greenAccent.withOpacity(0.2)
            : Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isActive
              ? greenAccent.withOpacity(0.6)
              : Colors.white.withOpacity(0.25),
          width: 1.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon,
              color: isActive ? greenAccent : Colors.white, size: 14),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: isActive ? greenAccent : Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    return Container(
      color: cream,
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          Text(
            lang['title']!,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            lang['subtitle']!,
            style: const TextStyle(
              fontSize: 14,
              color: textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 6),

          // Auto ID note
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: greenAccent.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: greenAccent.withOpacity(0.3), width: 1.5),
            ),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome_rounded,
                    color: greenMid, size: 16),
                const SizedBox(width: 8),
                Text(
                  lang['id_note']!,
                  style: const TextStyle(
                    color: greenMid,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          // Full Name
          _buildLabel(lang['full_name_label']!),
          const SizedBox(height: 8),
          _buildInputField(
            controller: _fullNameController,
            hint: lang['full_name_hint']!,
            icon: Icons.person_rounded,
            validator: (val) =>
                val == null || val.isEmpty ? lang['full_name_error'] : null,
          ),

          const SizedBox(height: 16),

          // Phone Number
          _buildLabel(lang['phone_label']!),
          const SizedBox(height: 8),
          _buildInputField(
            controller: _phoneController,
            hint: lang['phone_hint']!,
            icon: Icons.phone_android_rounded,
            keyboardType: TextInputType.phone,
            validator: (val) =>
                val == null || val.isEmpty ? lang['phone_error'] : null,
          ),

          const SizedBox(height: 16),

          // Nickname
          _buildLabel(lang['nickname_label']!),
          const SizedBox(height: 8),
          _buildInputField(
            controller: _nicknameController,
            hint: lang['nickname_hint']!,
            icon: Icons.badge_rounded,
            validator: (val) =>
                val == null || val.isEmpty ? lang['nickname_error'] : null,
          ),

          const SizedBox(height: 16),

          // Password
          _buildLabel(lang['password_label']!),
          const SizedBox(height: 8),
          _buildPasswordField(
            controller: _passwordController,
            hint: lang['password_hint']!,
            obscure: _obscurePassword,
            onToggle: () =>
                setState(() => _obscurePassword = !_obscurePassword),
            validator: (val) {
              if (val == null || val.isEmpty) return lang['password_error'];
              if (val.length < 6) return lang['password_length_error'];
              return null;
            },
          ),

          const SizedBox(height: 16),

          // Confirm Password
          _buildLabel(lang['confirm_password_label']!),
          const SizedBox(height: 8),
          _buildPasswordField(
            controller: _confirmPasswordController,
            hint: lang['confirm_password_hint']!,
            obscure: _obscureConfirmPassword,
            onToggle: () => setState(
                () => _obscureConfirmPassword = !_obscureConfirmPassword),
            validator: (val) {
              if (val == null || val.isEmpty)
                return lang['confirm_password_error'];
              if (val != _passwordController.text)
                return lang['password_match_error'];
              return null;
            },
          ),

          const SizedBox(height: 20),

          // Vendor Toggle
          GestureDetector(
            onTap: () => setState(() => _isVendor = !_isVendor),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _isVendor
                    ? greenAccent.withOpacity(0.08)
                    : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _isVendor
                      ? greenAccent.withOpacity(0.5)
                      : const Color(0xFFE8EFE9),
                  width: 2,
                ),
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: _isVendor ? greenAccent : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: _isVendor ? greenAccent : textMuted,
                        width: 2,
                      ),
                    ),
                    child: _isVendor
                        ? const Icon(Icons.check_rounded,
                            color: Colors.white, size: 16)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      lang['vendor_toggle']!,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: _isVendor ? greenDark : textDark,
                      ),
                    ),
                  ),
                  const Icon(Icons.store_rounded, color: textMuted, size: 20),
                ],
              ),
            ),
          ),

          // Vendor Name Field (animated)
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            child: _isVendor
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 16),
                      _buildLabel(lang['vendor_name_label']!),
                      const SizedBox(height: 8),
                      _buildInputField(
                        controller: _vendorNameController,
                        hint: lang['vendor_name_hint']!,
                        icon: Icons.storefront_rounded,
                        validator: (val) => _isVendor &&
                                (val == null || val.isEmpty)
                            ? lang['vendor_name_error']
                            : null,
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),

          const SizedBox(height: 28),

          // Register Button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _handleRegister,
              style: ElevatedButton.styleFrom(
                backgroundColor: greenAccent,
                foregroundColor: Colors.white,
                elevation: 6,
                shadowColor: greenAccent.withOpacity(0.4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : Text(
                      lang['register_btn']!,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
            ),
          ),

          const SizedBox(height: 20),

          // Already have account
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                lang['have_account']!,
                style: const TextStyle(
                  color: textMuted,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Text(
                  lang['login_link']!,
                  style: const TextStyle(
                    color: greenMid,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w800,
        color: textDark,
        letterSpacing: 0.8,
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: textDark,
      ),
      validator: validator,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          color: Color(0xFFB5CBB9),
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
        prefixIcon: Icon(icon, color: textMuted, size: 20),
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE8EFE9), width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE8EFE9), width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: greenAccent, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE05C5C), width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE05C5C), width: 2),
        ),
      ),
    );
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
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: textDark,
      ),
      validator: validator,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          color: Color(0xFFB5CBB9),
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
        prefixIcon:
            const Icon(Icons.lock_rounded, color: textMuted, size: 20),
        suffixIcon: GestureDetector(
          onTap: onToggle,
          child: Icon(
            obscure
                ? Icons.visibility_rounded
                : Icons.visibility_off_rounded,
            color: textMuted,
            size: 20,
          ),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE8EFE9), width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE8EFE9), width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: greenAccent, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE05C5C), width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE05C5C), width: 2),
        ),
      ),
    );
  }
}