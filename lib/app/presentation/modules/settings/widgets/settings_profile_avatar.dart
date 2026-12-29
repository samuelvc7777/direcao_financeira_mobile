import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';

class SettingsProfileAvatar extends StatelessWidget {
  const SettingsProfileAvatar({
    super.key,
    required this.name,
    required this.photoBase64,
    required this.onTap,
    required this.isBusy,
  });

  final String name;
  final String? photoBase64;
  final VoidCallback onTap;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final parts = name.trim().split(RegExp(r'\s+'));
    final initials = parts
        .take(2)
        .map((part) => part.isEmpty ? '' : part[0])
        .join()
        .toUpperCase();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: isBusy ? null : onTap,
          borderRadius: AppRadius.pillAll,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.inverseSurface,
                ),
                child: ClipOval(
                  child: _AvatarContent(
                    initials: initials.isEmpty ? 'SV' : initials,
                    photoBase64: photoBase64,
                    textColor: colors.onInverseSurface,
                  ),
                ),
              ),
              Positioned(
                right: -1,
                bottom: -1,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: colors.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.surfaceSubtle, width: 2),
                  ),
                  child: AppIcon(
                    isBusy ? AppIcons.hourglassTop : AppIcons.edit,
                    size: 13,
                    color: colors.onPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AvatarContent extends StatelessWidget {
  const _AvatarContent({
    required this.initials,
    required this.photoBase64,
    required this.textColor,
  });

  final String initials;
  final String? photoBase64;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final photo = photoBase64?.trim();
    if (photo != null && photo.isNotEmpty) {
      try {
        return Image.memory(
          base64Decode(photo),
          fit: BoxFit.cover,
          width: 72,
          height: 72,
        );
      } catch (_) {
        // Se a foto armazenada estiver corrompida, voltamos para as iniciais.
      }
    }

    return Center(
      child: Text(
        initials,
        style: context.appTextTheme.headlineMedium?.copyWith(
          color: textColor,
          fontSize: 22,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
