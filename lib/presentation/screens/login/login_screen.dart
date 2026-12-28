import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/dto/user_dto.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../providers/app_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, required this.onLoggedIn, required this.onConfigure});

  final void Function(PosUser user) onLoggedIn;
  final VoidCallback onConfigure;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  static const _maxPinLength = 4;
  String _pin = '';
  bool _busy = false;
  bool _needsConfirmation = false;
  String? _error;
  int _seq = 0;

  void _append(String digit) {
    if (_busy || _pin.length >= _maxPinLength) return;
    setState(() {
      _pin += digit;
      _error = null;
      _needsConfirmation = false;
    });
    _evaluateAutoLogin();
  }

  void _backspace() {
    if (_busy || _pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _error = null;
      _needsConfirmation = false;
    });
    _evaluateAutoLogin();
  }

  void _clear() {
    if (_busy) return;
    _seq++;
    setState(() {
      _pin = '';
      _error = null;
      _needsConfirmation = false;
    });
  }

  Future<void> _evaluateAutoLogin() async {
    final seq = ++_seq;
    final candidate = _pin;
    if (candidate.isEmpty) return;
    final decision =
        await ref.read(authRepositoryProvider).evaluateAutoLogin(candidate);
    if (!mounted || seq != _seq || _pin != candidate) return;
    if (decision.shouldSubmit) {
      await _applyResult(decision.result!);
      return;
    }
    setState(() {
      _needsConfirmation =
          decision.reason == AutoLoginBlockedReason.matchIsPrefixOfAnother;
    });
  }

  Future<void> _submit() async {
    if (_busy || _pin.isEmpty) return;
    _seq++;
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await ref.read(authRepositoryProvider).loginWithPin(_pin);
    if (!mounted) return;
    await _applyResult(result);
  }

  Future<void> _applyResult(LoginResult result) async {
    if (!result.isSuccess) {
      setState(() {
        _busy = false;
        _needsConfirmation = false;
        _pin = '';
        _error = switch (result.failure) {
          LoginFailure.inactiveUser => 'هذا المستخدم غير نشط على نقطة البيع. اطلب من المدير.',
          LoginFailure.noUsers => 'لم يتم تنزيل المستخدمين بعد. اتصل بنقطة البيع وقم بالمزامنة أولاً.',
          LoginFailure.serverUnreachable => 'تعذّر الاتصال بنقطة البيع',
          _ => 'رمز غير صحيح. يرجى المحاولة مرة أخرى.',
        };
      });
      return;
    }

    final user = result.user!;
    ref.read(sessionProvider).signIn(user);
    final repo = await ref.read(configRepositoryProvider.future);
    await repo.saveLastUserId(user.id);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _pin = '';
      _needsConfirmation = false;
    });
    widget.onLoggedIn(user);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تسجيل الدخول'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'إعداد السيرفر',
            onPressed: widget.onConfigure,
          ),
        ],
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [GctColors.navy, GctColors.navySoft, Color(0xFF16325F)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(28, 32, 28, 24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.18),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.lock_rounded,
                          size: 44, color: GctColors.blue),
                      const SizedBox(height: 14),
                      const Text(
                        'أدخل رمز الدخول',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: GctColors.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'يتم تسجيل الدخول تلقائياً بمجرد التعرّف على الرمز.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: GctColors.muted),
                      ),
                      const SizedBox(height: 22),
                      _PinDisplay(length: _pin.length, hasError: _error != null),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 36,
                        child: _error != null
                            ? Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: GctColors.red, fontSize: 13),
                              )
                            : _needsConfirmation
                                ? const Text(
                                    'يوجد رمز آخر يبدأ بهذه الأرقام. أكمل الكتابة أو اضغط دخول.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        fontSize: 12, color: GctColors.orange),
                                  )
                                : null,
                      ),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: _Keypad(
                          onDigit: _append,
                          onBackspace: _backspace,
                          onClear: _clear,
                          enabled: !_busy,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _busy || _pin.isEmpty ? null : _submit,
                        icon: _busy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.login_rounded),
                        label: const Text('دخول'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PinDisplay extends StatelessWidget {
  const _PinDisplay({required this.length, required this.hasError});

  final int length;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final slots = length < 4 ? 4 : length;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      height: 64,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: hasError ? const Color(0xFFFEECEC) : const Color(0xFFF4F7FB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasError ? GctColors.red : GctColors.line,
          width: hasError ? 2 : 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(slots, (i) {
          final filled = i < length;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            width: filled ? 14 : 12,
            height: filled ? 14 : 12,
            margin: const EdgeInsets.symmetric(horizontal: 7),
            decoration: BoxDecoration(
              color: filled
                  ? (hasError ? GctColors.red : GctColors.blue)
                  : Colors.transparent,
              shape: BoxShape.circle,
              border: filled
                  ? null
                  : Border.all(color: const Color(0xFF94A3B8), width: 1.5),
            ),
          );
        }),
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({
    required this.onDigit,
    required this.onBackspace,
    required this.onClear,
    required this.enabled,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(
            children: [
              for (final digit in row)
                Expanded(
                  child: _Key(
                    label: digit,
                    onPressed: enabled ? () => onDigit(digit) : null,
                  ),
                ),
            ],
          ),
        Row(
          children: [
            Expanded(
              child: _Key(
                label: 'C',
                color: GctColors.orange,
                onPressed: enabled ? onClear : null,
              ),
            ),
            Expanded(
              child: _Key(
                label: '0',
                onPressed: enabled ? () => onDigit('0') : null,
              ),
            ),
            Expanded(
              child: _Key(
                label: '⌫',
                color: GctColors.red,
                onPressed: enabled ? onBackspace : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.label, required this.onPressed, this.color});

  final String label;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(5),
      child: SizedBox(
        height: 56,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: color ?? GctColors.ink,
            side: const BorderSide(color: GctColors.line),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(label,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}

