import 'package:flutter/material.dart';
import 'package:sabzidukan/Screens/Customer_Screen/Customer_Dashboard_Screen.dart';
import 'package:sabzidukan/Screens/Manager_Screens/Manager_Screens.dart';
import 'register_screen.dart';
import '../services/api_service.dart';
import '../services/auth_storage.dart';
import 'forgot_password_screen.dart';
import 'Owner/Owner_Dashboard_Screen.dart' hide ApiService, AuthStorage;

class SabziDukanApp extends StatelessWidget {
  const SabziDukanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SabziDukan',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Nunito',
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2D6A4F)),
        useMaterial3: true,
      ),
      home: const LoginScreen(),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  // Controllers
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  // State
  bool _isUrdu = false;
  bool _obscurePassword = true;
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
          'welcome': 'خوش آمدید 👋',
          'subtitle': 'اپنے سبزی دکان اکاؤنٹ میں لاگ ان کریں',
          'phone_label': 'فون نمبر یا آئی ڈی',
          'phone_hint': '03XX-XXXXXXX یا آپ کی آئی ڈی',
          'password_label': 'پاس ورڈ',
          'password_hint': 'اپنا پاس ورڈ درج کریں',
          'forgot': 'پاس ورڈ بھول گئے؟',
          'login_btn': 'لاگ ان کریں',
          'new_user': 'سبزی دکان میں نئے ہیں؟',
          'customer_vendor': 'کسٹمر یا وینڈر؟',
          'register_desc': 'ابھی اپنا مفت اکاؤنٹ بنائیں',
          'register_btn': 'رجسٹر کریں',
          'phone_error': 'فون نمبر یا آئی ڈی درج کریں',
          'password_error': 'پاس ورڈ درج کریں',
          'lang_toggle': 'English',
          'tagline': 'سبزی دکان مینجمنٹ',
        }
      : {
          'welcome': 'Welcome Back 👋',
          'subtitle': 'Login to your SabziDukan account',
          'phone_label': 'Phone Number or ID',
          'phone_hint': '03XX-XXXXXXX or your unique ID',
          'password_label': 'Password',
          'password_hint': 'Enter your password',
          'forgot': 'Forgot Password?',
          'login_btn': 'Login to Account',
          'new_user': 'New to SabziDukan?',
          'customer_vendor': 'Customer or Vendor?',
          'register_desc': 'Create your free account now',
          'register_btn': 'Register →',
          'phone_error': 'Please enter phone number or ID',
          'password_error': 'Please enter your password',
          'lang_toggle': 'اردو',
          'tagline': 'Vegetable Shop Management',
        };

  void _handleLogin() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      final response = await ApiService.login(
        identifier: _phoneController.text.trim(),
        password: _passwordController.text.trim(),
      );

      setState(() => _isLoading = false);

      if (mounted) {
        if (response['success'] == true) {
          final data = response['data'];

          // ── Save token + user info to local storage ──
          await AuthStorage.saveLoginData(
            token:    data['token']    ?? '',
            role:     data['role']     ?? '',
            uniqueId: data['uniqueId'] ?? '',
            fullName: data['fullName'] ?? '',
            phone:    data['phone']    ?? '',
          );

          if (!mounted) return;

          final role = data['role'];
          Widget destination;

          switch (role) {
            case 'owner':
              destination = const OwnerDashboardScreen();
              break;
            case 'manager':
              destination = const ManagerDashboardScreen(); // build later
              break;
            case 'customer':
            case 'vendor':
            case 'customer_vendor':
              destination = const CustomerDashboardScreen(); // build later
              break;
            default:
              destination = const LoginScreen();
          }

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => destination),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(response['message'] ?? 'Login failed'),
              backgroundColor: const Color(0xFFE05C5C),
            ),
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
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
            // Language Toggle
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Align(
                alignment:
                    _isUrdu ? Alignment.centerLeft : Alignment.centerRight,
                child: GestureDetector(
                  onTap: () => setState(() => _isUrdu = !_isUrdu),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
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
              ),
            ),

            const SizedBox(height: 24),

            // Logo
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [greenAccent, Color(0xFF2D9E5F)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: greenAccent.withOpacity(0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Center(
                child: Text('🥦', style: TextStyle(fontSize: 40)),
              ),
            ),

            const SizedBox(height: 14),

            // App Name
            RichText(
              text: const TextSpan(
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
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

            const SizedBox(height: 5),

            Text(
              lang['tagline']!,
              style: TextStyle(
                color: Colors.white.withOpacity(0.6),
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.5,
              ),
            ),

            const SizedBox(height: 32),

            // Curved bottom
            Container(
              height: 32,
              decoration: const BoxDecoration(
                color: cream,
                borderRadius:
                    BorderRadius.vertical(top: Radius.circular(32)),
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
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            lang['welcome']!,
            style: const TextStyle(
              fontSize: 24,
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

          const SizedBox(height: 28),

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

          const SizedBox(height: 18),

          _buildLabel(lang['password_label']!),
          const SizedBox(height: 8),
          _buildPasswordField(),

          const SizedBox(height: 10),

          Align(
            alignment:
                _isUrdu ? Alignment.centerLeft : Alignment.centerRight,
            child: GestureDetector(
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(
                      builder: (_) => const ForgotPasswordScreen())),
              child: Text(
                lang['forgot']!,
                style: const TextStyle(
                  color: greenMid,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),

          const SizedBox(height: 22),

          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _handleLogin,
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
                      lang['login_btn']!,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
            ),
          ),

          const SizedBox(height: 28),

          Row(
            children: [
              const Expanded(
                  child: Divider(
                      color: Color(0xFFE0EBE2), thickness: 1.5)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  lang['new_user']!,
                  style: const TextStyle(
                    color: textMuted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Expanded(
                  child: Divider(
                      color: Color(0xFFE0EBE2), thickness: 1.5)),
            ],
          ),

          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border:
                  Border.all(color: const Color(0xFFE8EFE9), width: 2),
              boxShadow: [
                BoxShadow(
                  color: greenDark.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: _isUrdu
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.start,
                    children: [
                      Text(
                        lang['customer_vendor']!,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: textDark,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        lang['register_desc']!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const RegisterScreen())),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: greenDark,
                    foregroundColor: Colors.white,
                    elevation: 4,
                    shadowColor: greenDark.withOpacity(0.3),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 12),
                  ),
                  child: Text(
                    lang['register_btn']!,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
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
          borderSide:
              const BorderSide(color: Color(0xFFE8EFE9), width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide:
              const BorderSide(color: Color(0xFFE8EFE9), width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: greenAccent, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide:
              const BorderSide(color: Color(0xFFE05C5C), width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide:
              const BorderSide(color: Color(0xFFE05C5C), width: 2),
        ),
      ),
    );
  }

  Widget _buildPasswordField() {
    return TextFormField(
      controller: _passwordController,
      obscureText: _obscurePassword,
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: textDark,
      ),
      validator: (val) =>
          val == null || val.isEmpty ? lang['password_error'] : null,
      decoration: InputDecoration(
        hintText: lang['password_hint']!,
        hintStyle: const TextStyle(
          color: Color(0xFFB5CBB9),
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
        prefixIcon:
            const Icon(Icons.lock_rounded, color: textMuted, size: 20),
        suffixIcon: GestureDetector(
          onTap: () =>
              setState(() => _obscurePassword = !_obscurePassword),
          child: Icon(
            _obscurePassword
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
          borderSide:
              const BorderSide(color: Color(0xFFE8EFE9), width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide:
              const BorderSide(color: Color(0xFFE8EFE9), width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: greenAccent, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide:
              const BorderSide(color: Color(0xFFE05C5C), width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide:
              const BorderSide(color: Color(0xFFE05C5C), width: 2),
        ),
      ),
    );
  }
}