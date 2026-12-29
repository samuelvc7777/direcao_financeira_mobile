import 'package:flutter/material.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';

class HelpWhatsAppFab extends StatelessWidget {
  const HelpWhatsAppFab({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return FloatingActionButton.extended(
      heroTag: 'help-whatsapp-fab',
      onPressed: onPressed,
      backgroundColor: colors.positive,
      foregroundColor: colors.onPositive,
      icon: const AppIcon(AppIcons.chatBubble),
      label: Text(
        'WhatsApp',
        style: context.appTextTheme.labelLarge?.copyWith(
          color: colors.onPositive,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
