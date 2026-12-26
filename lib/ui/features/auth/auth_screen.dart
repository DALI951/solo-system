import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../data/repositories/solo_repository.dart';
import '../../core/theme.dart';
import '../../core/widgets/solo_hud.dart';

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
    final solo = context.solo;

    return Scaffold(
      body: HolographicBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: SystemWindowCard(
                highlighted: true,
                chamfer: 18,
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: HexRankCrest(
                        rankLetter: 'SL',
                        color: solo.accent,
                        size: 76,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '[ SYSTEM AWAKENING ]',
                      textAlign: TextAlign.center,
                      style: SoloText.label(11, color: solo.accent, letterSpacing: 2.2),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'SOLO SYSTEM',
                      textAlign: TextAlign.center,
                      style: SoloText.display(30, letterSpacing: 3.0),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Sync your 3D program, RPG Hunter Status, Skill Trees, PRs & Cloud Rivals.',
                      textAlign: TextAlign.center,
                      style: SoloText.body(12.5, color: SoloColors.textMuted),
                    ),
                    const SizedBox(height: 20),

                    // Primary 1-Tap Google Sign-In Button
                    ElevatedButton(
                      onPressed: _busy ? null : _signInGoogle,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF0F172A),
                        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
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
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'CONTINUE WITH GOOGLE',
                                  style: SoloText.display(15, color: const Color(0xFF0F172A), letterSpacing: 1.2),
                                ),
                              ],
                            ),
                    ),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        const Expanded(child: Divider(color: Colors.white12)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text('OR WITH EMAIL', style: SoloText.label(10, color: SoloColors.textDim)),
                        ),
                        const Expanded(child: Divider(color: Colors.white12)),
                      ],
                    ),
                    const SizedBox(height: 14),

                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: solo.obsidian,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: solo.borderDim),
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
                                padding: const EdgeInsets.symmetric(vertical: 9),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: !_isSignUp ? solo.accent : Colors.transparent,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Text(
                                  'SIGN IN',
                                  style: SoloText.label(11.5, color: !_isSignUp ? SoloColors.voidBg : SoloColors.textMuted),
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
                                padding: const EdgeInsets.symmetric(vertical: 9),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _isSignUp ? solo.accent : Colors.transparent,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Text(
                                  'CREATE ACCOUNT',
                                  style: SoloText.label(11.5, color: _isSignUp ? SoloColors.voidBg : SoloColors.textMuted),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    if (_isSignUp) ...[
                      TextField(
                        controller: _nameCtrl,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Hunter Display Name',
                          prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                        ),
                      ),
                      const SizedBox(height: 11),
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
                    const SizedBox(height: 11),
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
                          child: Text('Forgot password?', style: SoloText.body(12, color: solo.accent)),
                        ),
                      ),

                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: (_errorIsInfo ? solo.accent : SoloColors.crimson).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(color: _errorIsInfo ? solo.accent : SoloColors.crimson),
                        ),
                        child: Text(
                          _error!,
                          style: SoloText.body(
                            12,
                            color: _errorIsInfo ? const Color(0xFFCFFAFE) : const Color(0xFFFECDD3),
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 14),
                    TactileSystemButton(
                      label: _isSignUp ? 'CREATE ACCOUNT' : 'SIGN IN WITH EMAIL',
                      loading: _busy,
                      onPressed: _busy ? null : _submit,
                    ),

                    if (widget.allowSkipOffline) ...[
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: _busy ? null : () => widget.repo.continueOfflineGuest(),
                        child: Text(
                          'Continue Offline (Sign in anytime in Config)',
                          style: SoloText.body(12, color: SoloColors.textMuted),
                        ),
                      ),
                    ],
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
