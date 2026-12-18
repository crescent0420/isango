import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:isango_app/core/theme/app_colors.dart';
import 'package:isango_app/core/theme/app_radii.dart';
import 'package:isango_app/core/theme/app_spacing.dart';
import 'package:isango_app/core/theme/app_text_styles.dart';
import 'package:isango_app/services/app_services.dart';

typedef ResendVerification = Future<void> Function();
typedef CheckVerified = Future<bool> Function();

/// A2: shows the address used, resends the link (at most once a minute)
/// and rechecks with "I've verified".
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key, this.onResend, this.onCheck, this.email});

  final ResendVerification? onResend;
  final CheckVerified? onCheck;

  /// For tests; normally the signed-in user's email.
  final String? email;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  static const _cooldown = 60;

  bool _isResending = false;
  bool _isChecking = false;
  int _secondsLeft = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _secondsLeft = _cooldown);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) timer.cancel();
    });
  }

  Future<void> _onResend() async {
    if (_isResending || _secondsLeft > 0) return;
    setState(() => _isResending = true);
    try {
      final resend = widget.onResend;
      if (resend != null) {
        await resend();
      } else {
        await context.services.auth.resendVerification();
      }
      if (!mounted) return;
      _startCooldown();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Verification email resent.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not resend verification email.')),
      );
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  Future<void> _onCheck() async {
    setState(() => _isChecking = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final check = widget.onCheck ?? context.services.auth.checkVerified;
      final verified = await check();
      if (!mounted) return;
      if (verified) {
        AppScope.maybeServicesOf(context)?.session.refresh();
        messenger.showSnackBar(
          const SnackBar(content: Text('Email verified. Welcome to Isango!')),
        );
        Navigator.popUntil(context, (route) => route.isFirst);
      } else {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Not verified yet. Open the link in the email, then try again.',
            ),
          ),
        );
      }
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not check. Try again.')),
      );
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  String? get _email =>
      widget.email ??
      AppScope.maybeServicesOf(context)?.auth.currentUser?.email;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.mistBackground,
      appBar: AppBar(
        backgroundColor: AppColors.cardWhite,
        surfaceTintColor: AppColors.cardWhite,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        shadowColor: Colors.black.withValues(alpha: 0.05),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.logisticsNavy),
          tooltip: 'Back to events',
          onPressed: () => Navigator.popUntil(context, (r) => r.isFirst),
        ),
        title: const Text(
          'Verify Email',
          style: TextStyle(
            fontSize: 18,
            height: 24 / 18,
            fontWeight: FontWeight.w700,
            color: AppColors.logisticsNavy,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.lg,
            AppSpacing.page,
            AppSpacing.lg,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _StatusPanel(email: _email),
                const SizedBox(height: AppSpacing.lg),
                const _WhyVerifyCard(),
                const SizedBox(height: AppSpacing.xl),
                FilledButton.icon(
                  key: const Key('checkVerified'),
                  onPressed: _isChecking ? null : _onCheck,
                  icon: const Icon(Icons.verified_outlined),
                  label: const Text("I've verified my email"),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _ResendButton(
                  isLoading: _isResending,
                  label: _secondsLeft > 0
                      ? 'Resend in $_secondsLeft s'
                      : 'Resend Verification Email',
                  onPressed: _isResending || _secondsLeft > 0
                      ? null
                      : _onResend,
                ),
                const SizedBox(height: AppSpacing.lg),
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text(
                    "Can't find the email? Check your spam folder, or resend it.",
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyMuted.copyWith(
                      color: const Color(0xFF757682),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusPanel extends StatelessWidget {
  const _StatusPanel({required this.email});

  final String? email;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: AppColors.softBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: AppColors.paleSignalBlue,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.mark_email_unread,
              size: 32,
              color: AppColors.logisticsNavy,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const Text(
            'Verification Pending',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              height: 32 / 24,
              letterSpacing: -0.24,
              fontWeight: FontWeight.w700,
              color: AppColors.nearBlackInk,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Text(
              email == null
                  ? "We've sent a verification link to your student email. Please check your inbox to activate your account."
                  : "We've sent a verification link to $email. Please check your inbox to activate your account.",
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(
                color: AppColors.mutedOperationalInk,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WhyVerifyCard extends StatelessWidget {
  const _WhyVerifyCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F3FA),
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: const Color(0xFFC5C5D3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.verified_outlined, color: AppColors.commandBlue),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Why verify your email?',
                  style: TextStyle(
                    fontSize: 18,
                    height: 24 / 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.nearBlackInk,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Verifying shows you are part of the University of Rwanda. Then you can save events and submit your own.',
                  style: AppTextStyles.bodyMuted.copyWith(fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResendButton extends StatelessWidget {
  const _ResendButton({
    required this.isLoading,
    required this.onPressed,
    required this.label,
  });

  final bool isLoading;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      key: const Key('resendVerification'),
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.logisticsNavy,
        disabledBackgroundColor: AppColors.logisticsNavy.withValues(alpha: 0.6),
        minimumSize: const Size.fromHeight(56),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.button),
        ),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        elevation: 6,
        shadowColor: AppColors.logisticsNavy.withValues(alpha: 0.25),
      ),
      child: isLoading
          ? const SizedBox(
              key: Key('resendLoading'),
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: AppColors.cardWhite,
              ),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.send, size: 18),
                const SizedBox(width: AppSpacing.xs),
                // Flexible: on a narrow phone with large text the label
                // wraps instead of overflowing the button.
                Flexible(child: Text(label, textAlign: TextAlign.center)),
              ],
            ),
    );
  }
}
