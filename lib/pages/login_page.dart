import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import 'field_shell.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final phone = TextEditingController();
  final password = TextEditingController();

  bool hidePassword = true;

  static const Color primary = AppColors.primary;
  static const Color darkGreen = AppColors.darkGreen;
  static const Color textColor = AppColors.textPrimary;
  static const Color muted = AppColors.textSecondary;
  static const Color pageBackground = AppColors.background;
  static const LinearGradient greenGradient = AppColors.gradient;

  @override
  void dispose() {
    phone.dispose();
    password.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: darkGreen,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  Future<void> login() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    final authProvider = context.read<AuthProvider>();
    final success = await authProvider.login(
      mobile: phone.text.trim(),
      password: password.text,
    );
    if (!mounted) return;

    if (success) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const FieldShell()),
      );
    } else {
      showMessage(
        authProvider.errorMessage ?? 'Login failed. Please try again.',
      );
    }
  }

  InputDecoration fieldDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 14, color: muted),
      prefixIcon: Icon(icon, color: primary, size: 21),
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xFFF8FBF8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFFD0E5D5)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFFC8E3CE), width: 1.3),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: primary, width: 1.7),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
    );
  }

  Widget decorativeLeaf({
    required double size,
    required double rotation,
    required double opacity,
  }) {
    return IgnorePointer(
      child: Transform.rotate(
        angle: rotation,
        child: Icon(
          Icons.eco_rounded,
          size: size,
          color: Colors.white.withValues(alpha: opacity),
        ),
      ),
    );
  }

  Widget buildHeader(double height) {
    return ClipPath(
      clipper: HeaderCurveClipper(),
      child: Container(
        height: height,
        width: double.infinity,
        decoration: const BoxDecoration(gradient: greenGradient),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              left: -20,
              top: 90,
              child: decorativeLeaf(size: 100, rotation: -0.65, opacity: 0.10),
            ),
            Positioned(
              left: 10,
              top: 190,
              child: decorativeLeaf(size: 85, rotation: 0.55, opacity: 0.08),
            ),
            Positioned(
              right: 0,
              top: 110,
              child: decorativeLeaf(size: 100, rotation: 0.55, opacity: 0.10),
            ),
            Positioned(
              right: 18,
              top: 205,
              child: Icon(
                Icons.medication_rounded,
                size: 50,
                color: Colors.white.withValues(alpha: 0.10),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 15, 20, 50),
                  // Scales down rather than clipping on short headers or
                  // with large system fonts.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 82,
                          height: 82,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.10),
                                blurRadius: 18,
                                offset: const Offset(0, 7),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(12),
                          child: Image.asset(
                            'asset/images/slpharma-logo.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(height: 7),
                        const Text(
                          'S L HOMOEO PHARMA',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.6,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'N A T U R A L   H E A L I N G',
                          style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFFE4F5E7),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 14),
                        // const Text(
                        //   'Welcome Back!',
                        //   textAlign: TextAlign.center,
                        //   style: TextStyle(
                        //     fontSize: 26,
                        //     height: 1.15,
                        //     fontWeight: FontWeight.w800,
                        //     color: Colors.white,
                        //     letterSpacing: -0.7,
                        //   ),
                        // ),
                        // const SizedBox(height: 6),
                        // const Text(
                        //   'Login to your account to continue',
                        //   textAlign: TextAlign.center,
                        //   style: TextStyle(
                        //     fontSize: 13,
                        //     color: Color(0xFFF0F8F0),
                        //   ),
                        // ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildLoginCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF205B35).withValues(alpha: 0.09),
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 43,
                  height: 43,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5EA),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  padding: const EdgeInsets.all(7),
                  child: Image.asset(
                    'asset/images/slpharma-logo.png',
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Login to your account',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: textColor,
                          letterSpacing: -0.4,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Enter your details to continue',
                        style: TextStyle(fontSize: 12, color: muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'Mobile Number',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                ),
                SizedBox(width: 8),
                Text('10 digits', style: TextStyle(fontSize: 11, color: muted)),
              ],
            ),
            const SizedBox(height: 10),

            TextFormField(
              controller: phone,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.telephoneNumber],
              maxLength: 10,
              style: const TextStyle(
                color: textColor,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
              decoration: fieldDecoration(
                hint: 'Enter mobile number',
                icon: Icons.phone_android_rounded,
              ).copyWith(counterText: ''),
              validator: (value) {
                final number = value?.trim() ?? '';

                if (number.isEmpty) {
                  return 'Please enter your mobile number';
                }

                if (!RegExp(r'^[6-9][0-9]{9}$').hasMatch(number)) {
                  return 'Enter a valid 10-digit mobile number';
                }

                return null;
              },
            ),
            const SizedBox(height: 20),

            const Text(
              'Password',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
            const SizedBox(height: 10),

            TextFormField(
              controller: password,
              obscureText: hidePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onFieldSubmitted: (_) => login(),
              style: const TextStyle(color: textColor, fontSize: 15),
              decoration: fieldDecoration(
                hint: 'Enter your password',
                icon: Icons.lock_outline_rounded,
                suffix: IconButton(
                  tooltip: hidePassword ? 'Show password' : 'Hide password',
                  onPressed: () {
                    setState(() => hidePassword = !hidePassword);
                  },
                  icon: Icon(
                    hidePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: muted,
                    size: 21,
                  ),
                ),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter your password';
                }
                return null;
              },
            ),

            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () {
                  showMessage(
                    'Contact your administrator to reset your password.',
                  );
                },
                style: TextButton.styleFrom(
                  foregroundColor: primary,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Forgot Password?',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
            ),
            const SizedBox(height: 8),

            Consumer<AuthProvider>(
              builder: (context, authProvider, _) => SizedBox(
                height: 50,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: greenGradient,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: primary.withValues(alpha: 0.22),
                        blurRadius: 16,
                        offset: const Offset(0, 7),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      onTap: authProvider.isLoading ? null : login,
                      borderRadius: BorderRadius.circular(16),
                      child: Center(
                        child: authProvider.isLoading
                            ? const SizedBox(
                                width: 23,
                                height: 23,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Login',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                    ),
                                  ),
                                  SizedBox(width: 12),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    color: Colors.white,
                                    size: 23,
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                const Expanded(child: Divider(color: Color(0xFFDCE5DF))),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  child: Text(
                    'SECURE ACCESS',
                    style: TextStyle(
                      color: Colors.blueGrey.shade400,
                      fontSize: 10,
                      letterSpacing: 1.3,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Expanded(child: Divider(color: Color(0xFFDCE5DF))),
              ],
            ),
            const SizedBox(height: 16),

            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.shield_outlined, color: primary, size: 20),
                SizedBox(width: 9),
                Flexible(
                  child: Text(
                    'Your information is safe and secure with us',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: muted, fontSize: 11),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBackground,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final screenHeight = constraints.maxHeight;
          // Shorter header on short screens (phone landscape) so the login
          // card stays in view.
          final headerHeight = screenHeight < 560
              ? (screenHeight * 0.62).clamp(250.0, 310.0)
              : (screenHeight * 0.40).clamp(310.0, 350.0);

          return Stack(
            children: [
              Positioned.fill(child: Container(color: pageBackground)),

              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: buildHeader(headerHeight),
              ),

              SafeArea(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(22, headerHeight - 60, 22, 25),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: buildLoginCard(),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class HeaderCurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return Path()
      ..lineTo(0, size.height * 0.76)
      ..quadraticBezierTo(
        size.width * 0.22,
        size.height * 1.04,
        size.width * 0.53,
        size.height * 0.91,
      )
      ..quadraticBezierTo(
        size.width * 0.79,
        size.height * 0.79,
        size.width,
        size.height * 0.73,
      )
      ..lineTo(size.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
