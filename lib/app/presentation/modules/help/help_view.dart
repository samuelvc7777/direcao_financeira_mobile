import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_color_tokens.dart';
import '../../../core/theme/app_icons.dart';
import '../../../domain/entities/help_video_entity.dart';
import '../../widgets/app_loading_indicator.dart';
import '../../widgets/custom_app_bar.dart';
import 'help_controller.dart';
import 'widgets/help_empty_state.dart';
import 'widgets/help_video_card.dart';
import 'widgets/help_video_fullscreen_view.dart';
import 'widgets/help_whatsapp_fab.dart';

class HelpView extends GetView<HelpController> {
  const HelpView({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.background,
      appBar: const CustomAppBar(
        title: 'Ajuda',
        subtitle: 'Videos e suporte',
        leadingIcon: AppIcons.help,
        showBackButton: true,
      ),
      floatingActionButton: HelpWhatsAppFab(onPressed: controller.openSupport),
      body: Obx(() {
        if (controller.isLoading.value) {
          return AppLoadingScreen(
            label: 'Carregando ajuda',
            accentColor: colors.accentInfo,
          );
        }

        final error = controller.errorMessage.value;
        if (error != null) {
          return _HelpErrorState(message: error, onRetry: controller.load);
        }

        if (controller.videos.isEmpty) {
          return const HelpEmptyState();
        }

        final selected = controller.selectedVideo.value;
        if (selected == null) {
          return const HelpEmptyState();
        }

        return RefreshIndicator(
          onRefresh: controller.load,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                sliver: SliverToBoxAdapter(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 860),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Todos os videos',
                            style: context.appTextTheme.titleMedium?.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ...controller.videos.map(
                            (video) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: HelpVideoCard(
                                video: video,
                                isSelected: video.id == selected.id,
                                onTap: () {
                                  controller.selectVideo(video);
                                  _openVideo(context, video);
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  void _openVideo(BuildContext context, HelpVideoEntity video) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HelpVideoFullscreenView(video: video),
        fullscreenDialog: true,
      ),
    );
  }
}

class _HelpErrorState extends StatelessWidget {
  const _HelpErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(AppIcons.error, size: 52, color: colors.negative),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const AppIcon(AppIcons.refresh),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}
