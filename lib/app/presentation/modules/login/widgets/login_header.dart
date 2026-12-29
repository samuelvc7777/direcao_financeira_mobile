import 'package:flutter/material.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_spacing.dart';

class LoginHeader extends StatelessWidget {
  const LoginHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Column(
      children: [
        Image.asset(
          'assets/images/logo_direcao_financeira2.png.png',
          width: 161,
          height: 152,
          fit: BoxFit.contain,
        ),
        const SizedBox(height: AppSpacing.lg + 2),
        Text(
          'Direção Financeira',
          textAlign: TextAlign.center,
          style: textTheme.displayMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Gestão de elite para motoristas',
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
        ),
      ],
    );
  }
}
