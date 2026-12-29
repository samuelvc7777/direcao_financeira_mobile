import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';

/// Wrap keeps the same form and focus when the window changes orientation.
class AuthLayout extends StatelessWidget {
  const AuthLayout({super.key, required this.header, required this.form});

  final Widget header;
  final Widget form;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxl,
            vertical: AppSpacing.lg,
          ),
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.huge,
            runSpacing: AppSpacing.xxl,
            children: [
              SizedBox(width: 390, child: header),
              SizedBox(width: 390, child: form),
            ],
          ),
        ),
      ),
    );
  }
}
