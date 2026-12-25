import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../data/repositories/solo_repository.dart';
import '../../core/theme.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.repo,
    this.allowSkipOffline = true,
  });

  final SoloRepository repo;
  final bool allowSkipOffline;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  // Default to SIGN IN so existing Google/Firebase accounts don't hit "email already in use"!
  bool _isSignUp = false;
  bool _busy = false;
  String? _error;
  bool _errorIsInfo = false;

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _signInGoogle() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _errorIsInfo = false;
    });
    try {
      await widget.repo.signInWithGoogle();
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _error = e.message ?? 'Google sign-in failed (${e.code}).');
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      if (!msg.toLowerCase().contains('cancelled')) {
        setState(() => _error = msg);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    if (_busy) return;
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    final name = _nameCtrl.text.trim();

    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        _error = 'Please enter a valid email address.';
        _errorIsInfo = false;
      });
      return;
    }
    if (pass.length < 6) {
      setState(() {
        _error = 'Password must be at least 6 characters.';
        _errorIsInfo = false;
      });
      return;
    }
    if (_isSignUp && name.isEmpty) {
      setState(() {
        _error = 'Please enter your athlete name.';
        _errorIsInfo = false;
      });
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _errorIsInfo = false;
    });

    try {
      if (_isSignUp) {
        await widget.repo.signUpWithEmail(name: name, email: email, password: pass);
      } else {
        await widget.repo.signInWithEmail(email: email, password: pass);
      }
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        // Smart recovery: auto-switch to SIGN IN mode and guide user to Google Sign-In or password!
        setState(() {
          _isSignUp = false;
          _errorIsInfo = true;
          _error =
              'This email already has an account! Tap "Continue with Google" above, or sign in with your password below.';
        });
      } else if (e.code == 'invalid-credential' || e.code == 'wrong-password' || e.code == 'user-not-found') {
        setState(() {
          _errorIsInfo = false;
          _error =
              'Incorrect email/password — if this email was registered with Google, tap "Continue with Google" above.';
        });
      } else {
        setState(() {
          _errorIsInfo = false;
          _error = e.message ?? 'Authentication failed (${e.code}).';
        });
      }
    } catch (e) {
      setState(() {
        _errorIsInfo = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        _error = 'Enter your email above first, then tap Forgot Password.';
        _errorIsInfo = false;
      });
      return;
    }
    try {
      await widget.repo.firebase.sendPasswordReset(email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Password reset email sent to $email')),
        );
      }
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _errorIsInfo = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Brand Crest
                Center(
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: SoloColors.cyan, width: 1.6),
                      gradient: LinearGradient(
                        colors: [
                          SoloColors.cyan.withValues(alpha: 0.22),
                          SoloColors.violetDeep.withValues(alpha: 0.28),
                        ],
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'SL',
                      style: TextStyle(
                        color: SoloColors.cyan,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'SOLO SYSTEM',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 2.2),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Sign in to sync your program, PRs, friends & Monthly/Yearly Challenges.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: SoloColors.textMuted, fontSize: 13),
                ),
                const SizedBox(height: 22),

                // Primary 1-Tap Google Sign-In Button
                ElevatedButton(
                  onPressed: _busy ? null : _signInGoogle,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF0F172A),
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 4,
                  ),
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.4, color: Color(0xFF0F172A)),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: const Color(0xFF0F172A),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                'G',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Text(
                              'CONTINUE WITH GOOGLE',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.8,
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 18),

                // Divider
                const Row(
                  children: [
                    Expanded(child: Divider(color: Colors.white12)),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'OR WITH EMAIL',
                        style: TextStyle(color: SoloColors.textDim, fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 1.0),
                      ),
                    ),
                    Expanded(child: Divider(color: Colors.white12)),
                  ],
                ),
                const SizedBox(height: 16),

                // Mode Switch (Sign In first, Sign Up second)
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: SoloColors.panel,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: SoloColors.borderDim),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() {
                            _isSignUp = false;
                            _error = null;
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: !_isSignUp ? SoloColors.cyan : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'SIGN IN',
                              style: TextStyle(
                                color: !_isSignUp ? SoloColors.voidBg : SoloColors.textMuted,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() {
                            _isSignUp = true;
                            _error = null;
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _isSignUp ? SoloColors.cyan : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'CREATE ACCOUNT',
                              style: TextStyle(
                                color: _isSignUp ? SoloColors.voidBg : SoloColors.textMuted,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                if (_isSignUp) ...[
                  TextField(
                    controller: _nameCtrl,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Athlete Display Name',
                      prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    prefixIcon: Icon(Icons.email_outlined, size: 20),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _passCtrl,
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(
                    labelText: 'Password (min 6 chars)',
                    prefixIcon: Icon(Icons.lock_outline_rounded, size: 20),
                  ),
                ),

                if (!_isSignUp)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _busy ? null : _resetPassword,
                      child: const Text('Forgot password?', style: TextStyle(color: SoloColors.cyan, fontSize: 12)),
                    ),
                  ),

                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: (_errorIsInfo ? SoloColors.cyan : SoloColors.crimson).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: _errorIsInfo ? SoloColors.cyan : SoloColors.crimson),
                    ),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: _errorIsInfo ? const Color(0xFFCFFAFE) : const Color(0xFFFECDD3),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _busy ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SoloColors.cyan,
                    foregroundColor: SoloColors.voidBg,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    textStyle: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2),
                  ),
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.4, color: SoloColors.voidBg),
                        )
                      : Text(_isSignUp ? 'CREATE ACCOUNT' : 'SIGN IN WITH EMAIL'),
                ),

                if (widget.allowSkipOffline) ...[
                  const SizedBox(height: 14),
                  TextButton(
                    onPressed: _busy ? null : () => widget.repo.continueOfflineGuest(),
                    child: const Text(
                      'Continue Offline (You can sign in later in Settings)',
                      style: TextStyle(color: SoloColors.textMuted, fontSize: 12),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
