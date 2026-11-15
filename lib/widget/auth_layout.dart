import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:leavecare/widget/app_colors.dart';

/// Shared layout for the login and signup screens: a mint hero with the
/// logo and illustration, then the heading, the form and a footer link.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.illustration,
    required this.title,
    required this.subtitle,
    required this.children,
    required this.footer,
  });

  final String illustration;
  final String title;
  final String subtitle;
  final List<Widget> children;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final canGoBack = Navigator.of(context).canPop();
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              decoration: const BoxDecoration(
                color: AppColors.mint,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(36),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 48,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            if (canGoBack)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: IconButton(
                                  tooltip: 'Back',
                                  icon: const Icon(Icons.arrow_back_rounded),
                                  color: AppColors.evergreen,
                                  onPressed: () => Navigator.pop(context),
                                ),
                              ),
                            // The logo artwork has a white box, so give it a
                            // rounded white badge instead of a hard edge.
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: SvgPicture.asset(
                                'assets/images/completelogo.svg',
                                height: 30,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      SvgPicture.asset(illustration, height: 210),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(title,
                      style: textTheme.headlineMedium
                          ?.copyWith(color: AppColors.evergreenDark)),
                  const SizedBox(height: 6),
                  Text(subtitle,
                      style: textTheme.bodyLarge
                          ?.copyWith(color: AppColors.muted)),
                  const SizedBox(height: 28),
                  ...children,
                  const SizedBox(height: 20),
                  footer,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Question? Action" row shown under the auth forms.
class AuthFooterLink extends StatelessWidget {
  const AuthFooterLink({
    super.key,
    required this.question,
    required this.action,
    required this.onTap,
  });

  final String question;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Wrap so the link drops to its own line on narrow screens or with
    // large text instead of overflowing.
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(question, style: const TextStyle(color: AppColors.muted)),
        TextButton(onPressed: onTap, child: Text(action)),
      ],
    );
  }
}

/// Full-width primary button that swaps its label for a spinner.
class LoadingButton extends StatelessWidget {
  const LoadingButton({
    super.key,
    required this.label,
    required this.isLoading,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final bool isLoading;
  final VoidCallback onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final child = isLoading
        ? const SizedBox(
            height: 22,
            width: 22,
            child: CircularProgressIndicator(
                strokeWidth: 2.5, color: Colors.white),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label),
              if (icon != null) ...[
                const SizedBox(width: 8),
                Icon(icon, size: 20),
              ],
            ],
          );
    return FilledButton(
      onPressed: isLoading ? null : onPressed,
      style: FilledButton.styleFrom(
        disabledBackgroundColor: AppColors.evergreen.withOpacity(0.7),
      ),
      child: child,
    );
  }
}
