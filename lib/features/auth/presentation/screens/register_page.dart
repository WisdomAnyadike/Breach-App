import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:my_breach_app/features/auth/presentation/providers/auth_provider.dart';

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({Key? key}) : super(key: key);

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  static const Color kAccent = Color(0xFF8310F9);

  final _emailCtl = TextEditingController();
  final _passCtl = TextEditingController();
  bool _obscure = true;
  bool _isSubmitting = false;
  String? _localError;
  bool _canContinue = false;

  @override
  void initState() {
    super.initState();
    _emailCtl.addListener(_updateCanContinue);
    _passCtl.addListener(_updateCanContinue);
  }

  void _updateCanContinue() {
    final can = _emailCtl.text.trim().isNotEmpty && _passCtl.text.isNotEmpty;
    if (can != _canContinue) setState(() => _canContinue = can);
  }

  @override
  void dispose() {
    _emailCtl.removeListener(_updateCanContinue);
    _passCtl.removeListener(_updateCanContinue);
    _emailCtl.dispose();
    _passCtl.dispose();
    super.dispose();
  }

  Future<void> _onRegister() async {
    setState(() => _localError = null);

    if (!_canContinue) {
      setState(() => _localError = 'Please provide an email and password.');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final notifier = ref.read(authProvider.notifier);
      await notifier.register(
        email: _emailCtl.text.trim(),
        password: _passCtl.text,
      );

      final state = ref.read(authProvider);
      if (state.isAuthenticated) {
        if (mounted) context.go('/onboarding');
      } else {
        final msg = state.errorMessage ?? 'Registration failed';
        if (mounted)
          setState(() {
            _localError = msg;
            _isSubmitting = false;
          });
      }
    } catch (err) {
      if (mounted)
        setState(() {
          _localError = err.toString();
          _isSubmitting = false;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final screenW = MediaQuery.of(context).size.width;
    final maxWidth = screenW < 480 ? screenW * 0.94 : 480.0;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16.0, vertical: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () => context.go('/home'),
                          child: SizedBox(
                            height: 28,
                            child: Image.asset(
                              'assets/images/logo_small.png',
                              fit: BoxFit.contain,
                              errorBuilder: (c, e, s) {
                                return Text(
                                  'BREACH',
                                  style: TextStyle(
                                    color: kAccent,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    letterSpacing: 1.2,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        const Spacer(),
                        InkWell(
                          onTap: () =>
                              context.go('/welcome'), 
                          borderRadius: BorderRadius.circular(6),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                vertical: 6.0, horizontal: 8.0),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(Icons.chevron_left,
                                    size: 18, color: Colors.black87),
                                SizedBox(width: 4),
                                Text('Back',
                                    style: TextStyle(
                                        color: Colors.black87, fontSize: 14)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                   
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 12,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18.0, vertical: 22.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const SizedBox(height: 4),
                          const Text(
                            'Join Breach',
                            style: TextStyle(
                                fontSize: 22, fontWeight: FontWeight.w700),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Break through the noise and discover content that matters to you.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 13.5, color: Colors.black87),
                          ),
                          const SizedBox(height: 18),

                     
                          TextField(
                            controller: _emailCtl,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            decoration: InputDecoration(
                              labelText: 'Email',
                              hintText: 'Enter email',
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 12),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    BorderSide(color: Colors.grey.shade300),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    BorderSide(color: kAccent, width: 1.4),
                              ),
                            ),
                            style: const TextStyle(fontSize: 14),
                          ),
                          const SizedBox(height: 12),

                       
                          TextField(
                            controller: _passCtl,
                            obscureText: _obscure,
                            decoration: InputDecoration(
                              labelText: 'Password',
                              hintText: 'Enter password',
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 12),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    BorderSide(color: Colors.grey.shade300),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    BorderSide(color: kAccent, width: 1.4),
                              ),
                              suffixIcon: IconButton(
                                splashRadius: 20,
                                icon: Icon(_obscure
                                    ? Icons.visibility
                                    : Icons.visibility_off),
                                onPressed: () =>
                                    setState(() => _obscure = !_obscure),
                              ),
                            ),
                            style: const TextStyle(fontSize: 14),
                          ),

                          const SizedBox(height: 14),

                       
                          if (_localError != null ||
                              authState.errorMessage != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10.0),
                              child: Text(
                                _localError ?? authState.errorMessage!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: Colors.red, fontSize: 13),
                              ),
                            ),

                        
                          SizedBox(
                            width: double.infinity,
                            height: 46,
                            child: ElevatedButton(
                              onPressed: (_canContinue &&
                                      !_isSubmitting &&
                                      !authState.isLoading)
                                  ? _onRegister
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: (_canContinue &&
                                        !_isSubmitting &&
                                        !authState.isLoading)
                                    ? kAccent
                                    : Colors.grey.shade300,
                                foregroundColor: (_canContinue &&
                                        !_isSubmitting &&
                                        !authState.isLoading)
                                    ? Colors.white
                                    : Colors.black54,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                                elevation: 0,
                                textStyle: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 15),
                              ),
                              child: (_isSubmitting || authState.isLoading)
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2, color: Colors.white))
                                  : const Text('Continue'),
                            ),
                          ),

                          const SizedBox(height: 10),

                        
                          TextButton(
                            onPressed: () => context.go('/login'),
                            child: const Text('Already have an account? Log in',
                                style: TextStyle(fontSize: 13)),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

         
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6.0),
                        child: Text.rich(
                          TextSpan(
                            text: 'By signing up, you agree to Breach’s ',
                            style: TextStyle(
                                color: Colors.grey.shade600, fontSize: 12.5),
                            children: [
                              TextSpan(
                                text: 'Terms',
                                style: const TextStyle(
                                    color: kAccent,
                                    decoration: TextDecoration.underline),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () => context.go('/terms'),
                              ),
                              const TextSpan(text: ' & '),
                              TextSpan(
                                text: 'Privacy Policy',
                                style: const TextStyle(
                                    color: kAccent,
                                    decoration: TextDecoration.underline),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () => context.go('/privacy'),
                              ),
                              const TextSpan(text: '.'),
                            ],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
