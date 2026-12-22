import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../services/theme_service.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';

/// Bilingual Login & Register Screen matching Medi Scan's Light Blue-White-Purple
/// block palette and unified Royal Blue + White buttons.
class AuthScreen extends StatefulWidget {
  final bool startInRegisterMode;

  const AuthScreen({
    super.key,
    this.startInRegisterMode = false,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late bool _isRegisterMode;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  String _selectedBloodGroup = '';

  static const List<String> _bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'O+',
    'O-',
    'AB+',
    'AB-',
  ];

  @override
  void initState() {
    super.initState();
    _isRegisterMode = widget.startInRegisterMode;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _switchMode(bool register) {
    setState(() {
      _isRegisterMode = register;
      _errorMessage = null;
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _errorMessage = null;
      _isSubmitting = true;
    });

    AuthResult result;
    if (_isRegisterMode) {
      if (_passwordController.text != _confirmController.text) {
        setState(() {
          _isSubmitting = false;
          _errorMessage =
              'Passwords do not match • මුරපද දෙක නොගැලපේ.';
        });
        return;
      }

      result = await AuthService.register(
        fullName: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
        phone: _phoneController.text,
        bloodGroup: _selectedBloodGroup,
      );
    } else {
      result = await AuthService.login(
        email: _emailController.text,
        password: _passwordController.text,
      );
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (!result.success) {
      setState(() {
        _errorMessage = '${result.messageEn}\n${result.messageSi}';
      });
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.buttonColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Text(
          '${result.messageEn} • ${result.messageSi}',
          style: GoogleFonts.notoSansSinhala(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 12.5,
          ),
        ),
      ),
    );

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, _, _) => const HomeScreen(),
        transitionsBuilder: (_, animation, _, child) {
          final slide = Tween<Offset>(
            begin: const Offset(0, 0.06),
            end: Offset.zero,
          ).animate(CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          ));
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(position: slide, child: child),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = AppTheme.getPrimary(isDark);
    final btnColor = AppTheme.getButtonColor(isDark);

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? const [
                    Color(0xFF0C1426),
                    Color(0xFF13203E),
                    Color(0xFF1C1638),
                  ]
                : const [
                    Color(0xFFE3F2FF),
                    Color(0xFFFFFFFF),
                    Color(0xFFF3EBFF),
                  ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Top bar with Brand + 1-Tap Light/Dark Switch
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF1D4ED8), Color(0xFF60A5FA)],
                                ),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.75),
                                  width: 1.3,
                                ),
                              ),
                              child: const Icon(
                                Icons.document_scanner_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Medi Scan',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w900,
                                    color: AppTheme.getTextPrimary(isDark),
                                  ),
                                ),
                                Text(
                                  'ඖෂධ හඳුනාගැනීමේ සහායක',
                                  style: GoogleFonts.notoSansSinhala(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: primary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        IconButton(
                          tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
                          style: IconButton.styleFrom(
                            backgroundColor: isDark
                                ? Colors.white.withValues(alpha: 0.1)
                                : Colors.white.withValues(alpha: 0.85),
                          ),
                          icon: Icon(
                            isDark
                                ? Icons.light_mode_rounded
                                : Icons.dark_mode_rounded,
                            color: primary,
                          ),
                          onPressed: () {
                            ThemeService.setThemeMode(
                              isDark ? ThemeMode.light : ThemeMode.dark,
                            );
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Main Auth Card (Light Blue + White + Purple gradient)
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        gradient: AppTheme.getBlockGradient(isDark),
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                          color: AppTheme.getBorder(isDark),
                          width: 1.3,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: (isDark
                                    ? const Color(0xFF040814)
                                    : const Color(0xFF3B82F6))
                                .withValues(alpha: isDark ? 0.42 : 0.1),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _isRegisterMode
                                ? 'Create Your Account'
                                : 'Welcome Back',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.getTextPrimary(isDark),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _isRegisterMode
                                ? 'නව ගිණුමක් සාදා Medi Scan සමඟ එක්වන්න'
                                : 'ඔබේ Medi Scan ගිණුමට පිවිසෙන්න',
                            style: GoogleFonts.notoSansSinhala(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: primary,
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Segmented Login / Register Switcher
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: AppTheme.getRecessed(isDark),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppTheme.getBorder(isDark),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _modeTabButton(
                                    labelEn: 'Sign In',
                                    labelSi: 'පිවිසෙන්න',
                                    selected: !_isRegisterMode,
                                    btnColor: btnColor,
                                    isDark: isDark,
                                    onTap: () => _switchMode(false),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: _modeTabButton(
                                    labelEn: 'Register',
                                    labelSi: 'ලියාපදිංචි වන්න',
                                    selected: _isRegisterMode,
                                    btnColor: btnColor,
                                    isDark: isDark,
                                    onTap: () => _switchMode(true),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),

                          if (_errorMessage != null) ...[
                            Container(
                              margin: const EdgeInsets.only(bottom: 14),
                              padding: const EdgeInsets.all(11),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDC2626)
                                    .withValues(alpha: isDark ? 0.2 : 0.09),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFDC2626)
                                      .withValues(alpha: 0.5),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.error_outline_rounded,
                                      size: 18, color: Color(0xFFDC2626)),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _errorMessage!,
                                      style: GoogleFonts.notoSansSinhala(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFFDC2626),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          // Register-only Full Name
                          if (_isRegisterMode) ...[
                            _buildField(
                              controller: _nameController,
                              label: 'Full Name (සම්පූර්ණ නම)',
                              icon: Icons.person_outline_rounded,
                              isDark: isDark,
                              textCapitalization: TextCapitalization.words,
                            ),
                            const SizedBox(height: 12),
                          ],

                          // Email
                          _buildField(
                            controller: _emailController,
                            label: 'Email Address (විද්‍යුත් තැපෑල)',
                            icon: Icons.email_outlined,
                            isDark: isDark,
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 12),

                          // Register-only Phone & Blood Group
                          if (_isRegisterMode) ...[
                            _buildField(
                              controller: _phoneController,
                              label: 'Phone Number • Optional (දුරකථන අංකය)',
                              icon: Icons.phone_outlined,
                              isDark: isDark,
                              keyboardType: TextInputType.phone,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Blood Group • Optional (රුධිර වර්ගය)',
                              style: GoogleFonts.notoSansSinhala(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.getTextSecondary(isDark),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: _bloodGroups.map((bg) {
                                final selected = _selectedBloodGroup == bg;
                                return ChoiceChip(
                                  selected: selected,
                                  selectedColor: btnColor,
                                  label: Text(
                                    bg,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: selected ? Colors.white : null,
                                    ),
                                  ),
                                  onSelected: (val) => setState(
                                    () => _selectedBloodGroup = val ? bg : '',
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 12),
                          ],

                          // Password
                          _buildField(
                            controller: _passwordController,
                            label: 'Password (මුරපදය)',
                            icon: Icons.lock_outline_rounded,
                            isDark: isDark,
                            obscureText: _obscurePassword,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 20,
                              ),
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                            ),
                          ),

                          // Register-only Confirm Password
                          if (_isRegisterMode) ...[
                            const SizedBox(height: 12),
                            _buildField(
                              controller: _confirmController,
                              label: 'Confirm Password (මුරපදය තහවුරු කරන්න)',
                              icon: Icons.lock_reset_rounded,
                              isDark: isDark,
                              obscureText: _obscureConfirm,
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureConfirm
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  size: 20,
                                ),
                                onPressed: () => setState(
                                  () => _obscureConfirm = !_obscureConfirm,
                                ),
                              ),
                            ),
                          ],

                          const SizedBox(height: 20),

                          // Unified Blue + White Submit Button
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: btnColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: _isSubmitting ? null : _submit,
                            child: _isSubmitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    _isRegisterMode
                                        ? 'Create Account • ගිණුම සාදන්න'
                                        : 'Sign In • පිවිසෙන්න',
                                    style: GoogleFonts.notoSansSinhala(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                          ),

                          const SizedBox(height: 14),

                          TextButton(
                            onPressed: () => _switchMode(!_isRegisterMode),
                            child: Text(
                              _isRegisterMode
                                  ? 'Already have an account? Sign In (පිවිසෙන්න)'
                                  : 'New to Medi Scan? Create Account (ලියාපදිංචි වන්න)',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.notoSansSinhala(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),
                    Text(
                      '🔒 Your account & health records stay safely stored on your device.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: AppTheme.getTextSecondary(isDark),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeTabButton({
    required String labelEn,
    required String labelSi,
    required bool selected,
    required Color btnColor,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? btnColor : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Column(
          children: [
            Text(
              labelEn,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : AppTheme.getTextPrimary(isDark),
              ),
            ),
            Text(
              labelSi,
              style: GoogleFonts.notoSansSinhala(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: selected
                    ? Colors.white.withValues(alpha: 0.9)
                    : AppTheme.getTextSecondary(isDark),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required bool isDark,
    bool obscureText = false,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    Widget? suffixIcon,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 12.5),
        prefixIcon: Icon(icon, size: 20),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: AppTheme.getCard(isDark),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppTheme.getBorder(isDark)),
        ),
      ),
    );
  }
}
