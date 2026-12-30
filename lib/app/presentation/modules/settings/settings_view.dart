import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_color_tokens.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_radius.dart';
import '../../widgets/adaptive_layout.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/premium_access_guard.dart';
import 'settings_controller.dart';
import 'widgets/settings_profile_card.dart';
import 'widgets/settings_section_card.dart';
import 'widgets/settings_switch_tile.dart';

class SettingsView extends GetView<SettingsController> {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final horizontalPadding = width < 360
              ? 12.0
              : width < 430
              ? 16.0
              : 20.0;

          return Container(
            width: double.infinity,
            color: colors.background,
            child: SafeArea(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: Column(
                  children: [
                    const CustomAppBar(
                      title: 'Ajustes',
                      subtitle: 'Configuracoes do app',
                      leadingIcon: AppIcons.settings,
                      showBackButton: false,
                      primary: false,
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        8,
                        horizontalPadding,
                        32,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1080),
                          child: AdaptiveColumns(
                            spacing: 20,
                            first: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SettingsProfileCard(controller: controller),
                                const SizedBox(height: 22),
                                _DemoVideoCard(controller: controller),
                              ],
                            ),
                            second: Column(
                              children: [
                                for (final section in controller.sections)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 20),
                                    child: SettingsSectionCard(
                                      title: section.title,
                                      items: section.items,
                                      onItemTap: (item) =>
                                          _openSettingItem(item),
                                    ),
                                  ),
                                const SizedBox(height: 4),
                                SettingsSwitchTile(controller: controller),
                                const SizedBox(height: 16),
                                _NotificationPermissionCard(
                                  controller: controller,
                                ),
                                const SizedBox(height: 24),
                                _LogoutCard(controller: controller),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _openSettingItem(SettingsItemData item) {
    if (item.title == 'Ajuda') {
      controller.openSettingItem(item);
      return;
    }

    PremiumAccessGuard().run(() => controller.openSettingItem(item));
  }
}

class _DemoVideoCard extends StatelessWidget {
  const _DemoVideoCard({required this.controller});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Obx(() {
      final video = controller.demoVideo.value;
      final isLoading = controller.isDemoVideoLoading.value;
      final title = video?.title ?? 'Video demonstrativo';
      final subtitle = video?.description.isNotEmpty == true
          ? video!.description
          : 'Veja em poucos minutos como a Direcao Financeira ajuda na rotina.';

      return Material(
        color: colors.transparent,
        child: InkWell(
          borderRadius: AppRadius.lgAll,
          onTap: isLoading ? null : controller.openDemoVideo,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.surfaceSubtle,
              borderRadius: AppRadius.lgAll,
              border: Border.all(color: colors.borderSubtle),
            ),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: colors.surfaceMuted,
                    borderRadius: AppRadius.lgAll,
                  ),
                  child: isLoading
                      ? Padding(
                          padding: const EdgeInsets.all(17),
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: colors.textPrimary,
                          ),
                        )
                      : AppIcon(
                          AppIcons.playCircle,
                          color: colors.textPrimary,
                          size: 32,
                        ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.textSecondary,
                          fontSize: 13,
                          height: 1.3,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                AppIcon(
                  AppIcons.chevronRight,
                  color: colors.textSecondary,
                  size: AppIconSize.md,
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class _NotificationPermissionCard extends StatelessWidget {
  const _NotificationPermissionCard({required this.controller});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Obx(() {
      final appEnabled = controller.invoiceNotificationsEnabled.value;
      final permissionEnabled = controller.areNotificationsEnabled.value;
      final isActive = appEnabled && permissionEnabled;

      return InkWell(
        borderRadius: AppRadius.lgAll,
        onTap: () => controller.toggleInvoiceNotifications(!appEnabled),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.surfaceSubtle,
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: isActive ? colors.positiveSoft : colors.warningSoft,
                  borderRadius: AppRadius.lgAll,
                ),
                child: AppIcon(
                  isActive ? AppIcons.notifications : AppIcons.notificationsOff,
                  color: isActive ? colors.positive : colors.warning,
                  size: AppIconSize.md + 2,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Notificacoes de faturas',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      !appEnabled
                          ? 'Desativadas apenas para faturas.'
                          : permissionEnabled
                          ? 'Ativas para fechamento, vencimento e atraso.'
                          : 'Permissao bloqueada no Android.',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                        fontSize: 13,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: appEnabled,
                onChanged: controller.toggleInvoiceNotifications,
                activeThumbColor: colors.onPrimary,
                activeTrackColor: colors.primary,
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _LogoutCard extends StatelessWidget {
  const _LogoutCard({required this.controller});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'CONTA',
          style: textTheme.labelSmall?.copyWith(
            color: colors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 12),
        InkWell(
          borderRadius: AppRadius.lgAll,
          onTap: controller.logout,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.surfaceSubtle,
              borderRadius: AppRadius.lgAll,
              border: Border.all(color: colors.borderSubtle),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: colors.negativeSoft,
                    borderRadius: AppRadius.lgAll,
                  ),
                  child: Center(
                    child: AppIcon(
                      AppIcons.logout,
                      color: colors.negative,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'Sair da conta',
                    style: textTheme.titleMedium?.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                AppIcon(
                  AppIcons.chevronRight,
                  color: colors.textSecondary,
                  size: AppIconSize.md,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
