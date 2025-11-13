import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:tr_cate_ecd_academy/features/auth/service/email_otp_service.dart';
import 'package:tr_cate_ecd_academy/features/auth/service/phone_auth_service.dart';
import 'package:tr_cate_ecd_academy/features/media/view/media_library_screen.dart';
import 'package:tr_cate_ecd_academy/theme/colors.dart';

const Map<String, String> planAgeBracket = {
  'playgroup_physical': 'playgroup',
  'pp1_digital': 'pp1',
  'pp2_digital': 'pp2',
  'bundle': 'pp1', // default for bundle; can refine later
};

enum AuthMethod {
  phone,
  email,
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, String? selectedPlanId})
      : selectedPlanId = selectedPlanId ?? defaultPlanId;

  static const String defaultPlanId = 'pp1_digital';

  final String selectedPlanId;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _emailController = TextEditingController();
  final _emailOtpController = TextEditingController();
  final _nameController = TextEditingController();

  late PhoneAuthService _phoneAuthService;
  late EmailOtpService _emailOtpService;

  PhoneAuthSession? _session;
  bool _phoneCodeSent = false;
  bool _emailCodeSent = false;
  bool _isLoading = false;
  AuthMethod _authMethod = AuthMethod.phone;
  String? _statusMessage;

  String get _ageBracket => planAgeBracket[widget.selectedPlanId] ?? 'pp1';

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    _emailController.dispose();
    _emailOtpController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _phoneAuthService = context.read<PhoneAuthService>();
    _emailOtpService = context.read<EmailOtpService>();
  }

  void _switchAuthMethod(AuthMethod method) {
    if (_authMethod == method) return;
    setState(() {
      _authMethod = method;
      _phoneCodeSent = false;
      _emailCodeSent = false;
      _otpController.clear();
      _emailOtpController.clear();
      _statusMessage = null;
    });
  }

  Future<void> _sendPhoneCode() async {
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) {
      _showSnack('Enter phone number (e.g. 2547XXXXXXXX)');
      return;
    }

    setState(() {
      _isLoading = true;
      _statusMessage = null;
    });
    try {
      final session = await _phoneAuthService.startPhoneVerification(phone);
      setState(() {
        _session = session;
        _phoneCodeSent = true;
      });
      _showSnack('SMS code sent. Enter the 6-digit code.');
    } catch (error) {
      _showSnack('Could not send code: $error');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _verifyPhoneCode() async {
    final smsCode = _otpController.text.trim();
    if (_session == null) {
      _showSnack('Request a code first.');
      return;
    }

    if (smsCode.length < 6) {
      _showSnack('Enter the full 6-digit code.');
      return;
    }

    setState(() {
      _isLoading = true;
      _statusMessage = null;
    });
    try {
      await _phoneAuthService.confirmOtp(session: _session!, smsCode: smsCode);
      await _completeSignIn();
    } catch (error) {
      _showSnack('Verification failed: $error');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _sendEmailCode() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      _showSnack('Enter your email address.');
      return;
    }

    setState(() {
      _isLoading = true;
      _statusMessage = null;
    });
    try {
      await _emailOtpService.requestOtp(
        email: email,
        fullName: _nameController.text.trim().isEmpty
            ? null
            : _nameController.text.trim(),
      );
      setState(() => _emailCodeSent = true);
      _showSnack('Verification code sent to $email.');
    } catch (error) {
      _showSnack('Could not send code: $error');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _verifyEmailCode() async {
    final email = _emailController.text.trim();
    final code = _emailOtpController.text.trim();
    if (email.isEmpty) {
      _showSnack('Enter your email address.');
      return;
    }
    if (code.length < 6) {
      _showSnack('Enter the full 6-digit code from your email.');
      return;
    }
    setState(() {
      _isLoading = true;
      _statusMessage = 'Signing you in. Hang tight while we load lessons.';
    });
    try {
      await _emailOtpService.verifyOtp(
        email: email,
        code: code,
        fullName: _nameController.text.trim().isEmpty
            ? null
            : _nameController.text.trim(),
      );
      await _completeSignIn();
    } catch (error) {
      _showSnack('Verification failed: $error');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _completeSignIn() async {
    if (mounted) {
      setState(() {
        _statusMessage =
            'Setting up a secure learning environment for your child. Loading lessons...';
      });
    }

    try {
    final idToken =
    await _phoneAuthService.getIdToken(forceRefresh: kDebugMode);
    if (kDebugMode) {
      final tokenPreview =
          idToken.length > 20 ? '${idToken.substring(0, 20)}...' : idToken;
      debugPrint(
        '[LoginScreen] Retrieved Firebase ID token '
        '(length=${idToken.length}, preview=$tokenPreview)',
      );
    }
    } catch (error) {
      if (kDebugMode) {
        debugPrint('[LoginScreen] Could not fetch ID token: $error');
      }
    }

    if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => MediaLibraryScreen(
            planId: widget.selectedPlanId,
            ageBracket: _ageBracket,
          ),
        ),
      );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Parent Login')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _authMethod == AuthMethod.phone
                            ? 'Sign in with your phone number'
                            : 'Sign in with your email address',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 24),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          ChoiceChip(
                            label: const Text('Phone OTP'),
                            selected: _authMethod == AuthMethod.phone,
                            onSelected: (selected) {
                              if (selected) {
                                _switchAuthMethod(AuthMethod.phone);
                              }
                            },
                          ),
                          ChoiceChip(
                            label: const Text('Email OTP'),
                            selected: _authMethod == AuthMethod.email,
                            onSelected: (selected) {
                              if (selected) {
                                _switchAuthMethod(AuthMethod.email);
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (_authMethod == AuthMethod.email) ...[
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Email Address',
                            hintText: 'parent@example.com',
                            prefixIcon: Icon(Icons.email_outlined),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Full Name (optional)',
                            prefixIcon: Icon(Icons.person_outline),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone Number',
                          hintText: '2547XXXXXXXX',
                          prefixIcon: Icon(Icons.phone),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_authMethod == AuthMethod.phone && _phoneCodeSent)
                        TextField(
                          controller: _otpController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'SMS Code',
                            hintText: '123456',
                            prefixIcon: Icon(Icons.lock),
                            border: OutlineInputBorder(),
                          ),
                        ),
                      if (_authMethod == AuthMethod.email && _emailCodeSent)
                        TextField(
                          controller: _emailOtpController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Email Code',
                            hintText: '123456',
                            prefixIcon: Icon(Icons.lock_outline),
                            border: OutlineInputBorder(),
                          ),
                        ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: _isLoading
                            ? null
                            : _authMethod == AuthMethod.phone
                                ? (_phoneCodeSent
                                    ? _verifyPhoneCode
                                    : _sendPhoneCode)
                                : (_emailCodeSent
                                    ? _verifyEmailCode
                                    : _sendEmailCode),
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              (_authMethod == AuthMethod.phone &&
                                      _phoneCodeSent) ||
                                      (_authMethod == AuthMethod.email &&
                                          _emailCodeSent)
                                  ? AppColors.coralPink
                                  : AppColors.skyBlue,
                        ),
                        child: _isLoading
                            ? const CircularProgressIndicator.adaptive()
                            : Text(
                                (_authMethod == AuthMethod.phone &&
                                            _phoneCodeSent) ||
                                        (_authMethod == AuthMethod.email &&
                                            _emailCodeSent)
                                    ? 'Verify & Continue'
                                    : 'Send Code',
                              ),
                      ),
                      const SizedBox(height: 12),
                      if (_authMethod == AuthMethod.phone && _phoneCodeSent)
                        TextButton(
                          onPressed: _isLoading ? null : _sendPhoneCode,
                          child: const Text('Resend code'),
                        ),
                      if (_authMethod == AuthMethod.email && _emailCodeSent)
                        TextButton(
                          onPressed: _isLoading ? null : _sendEmailCode,
                          child: const Text('Resend code'),
                        ),
                      if (_isLoading) ...[
                        const SizedBox(height: 24),
                        const LinearProgressIndicator(),
                      ],
                      if (_statusMessage != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _statusMessage!,
                          textAlign: TextAlign.center,
                        ),
                      ],
            if (kDebugMode)
              TextButton(
                onPressed: _isLoading ? null : _clearFirebaseSession,
                child: const Text('Clear Firebase Session'),
              ),
                      const Spacer(),
                      Text(
                        'Plan selected: ${widget.selectedPlanId.replaceAll('_', ' ').toUpperCase()}',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _clearFirebaseSession() async {
    try {
      await _phoneAuthService.signOut();
      if (mounted) {
        _showSnack('Firebase session cleared. Sign in again to continue.');
      }
    } catch (error) {
      if (mounted) {
        _showSnack('Could not clear session: $error');
      }
    }
  }
}
