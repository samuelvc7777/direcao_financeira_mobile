import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/accessibility/accessibility_controller.dart';
import '../../../core/theme/app_color_tokens.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/responsive.dart';
import '../../../domain/entities/traffic_light_settings_entity.dart';
import '../../widgets/adaptive_layout.dart';
import '../../widgets/custom_app_bar.dart';
import 'traffic_light_settings_controller.dart';
import 'widgets/traffic_light_monitored_apps_section.dart';

class TrafficLightSettingsView extends GetView<TrafficLightSettingsController> {
  const TrafficLightSettingsView({super.key});

  Future<void> _showReaderStatus(BuildContext context) async {
    final reader = Get.find<AccessibilityController>();
    var sequenceIntervalMs = 800;
    final updates = Stream.periodic(
      const Duration(seconds: 2),
    ).asyncMap((_) => reader.readerStatus()).distinct();
    final first = await reader.readerStatus();
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Diagnóstico do leitor'),
          scrollable: true,
          content: StreamBuilder<String>(
            stream: updates,
            initialData: first,
            builder: (_, snapshot) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                SelectableText(snapshot.requireData),
                const SizedBox(height: 12),
                const Text(
                  'Simulação isolada (sem receita real)',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final ms in [400, 800, 1500])
                      ChoiceChip(
                        label: Text('${ms}ms'),
                        selected: sequenceIntervalMs == ms,
                        onSelected: (_) =>
                            setDialogState(() => sequenceIntervalMs = ms),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final scenario in const [
                      ('uber_99', 'Uber + 99'),
                      ('99_movesj', '99 + MoveSJ'),
                      ('uber_99_movesj', '3 ofertas'),
                      ('two_uber', '2 Uber'),
                      ('repeat_same', 'Repetir Uber'),
                    ])
                      ActionChip(
                        label: Text(scenario.$2),
                        onPressed: () async {
                          final msg = await reader.runSimulationScenario(
                            scenario.$1,
                          );
                          if (msg == null || !dialog.mounted) return;
                          ScaffoldMessenger.of(
                            dialog,
                          ).showSnackBar(SnackBar(content: Text(msg)));
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  icon: const AppIcon(AppIcons.restart),
                  label: const Text('Limpar indicadores'),
                  onPressed: () async {
                    await reader.clearDiagnostics();
                    if (!dialog.mounted) return;
                    ScaffoldMessenger.of(dialog).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Indicadores limpos sem excluir corridas ou transações.',
                        ),
                      ),
                    );
                  },
                ),
                if (reader.canResetPickupDetection)
                  TextButton(
                    onPressed: () {
                      reader.resetPickupDetection();
                      Navigator.of(dialog).pop();
                    },
                    child: const Text(
                      'Limpar identificação e cache sem excluir corridas',
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton.icon(
              icon: const AppIcon(AppIcons.photo),
              label: const Text('Testar print'),
              onPressed: () async {
                final message = await reader.testOfferImage();
                if (message == null || !dialog.mounted) return;
                ScaffoldMessenger.of(
                  dialog,
                ).showSnackBar(SnackBar(content: Text(message)));
              },
            ),
            TextButton.icon(
              icon: const AppIcon(AppIcons.burstMode),
              label: const Text('Sequência'),
              onPressed: () async {
                final message = await reader.testOfferImageSequence(
                  intervalMs: sequenceIntervalMs,
                );
                if (message == null || !dialog.mounted) return;
                ScaffoldMessenger.of(
                  dialog,
                ).showSnackBar(SnackBar(content: Text(message)));
              },
            ),
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(),
              child: const Text('Fechar'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: const CustomAppBar(
        title: 'Configurar Semáforo',
        showBackButton: true,
      ),
      body: PageContent(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: Responsive.hp(context, 5),
            vertical: Responsive.vp(context, 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionHeader(context, 'PREVIEW AO VIVO', isLive: true),
              SizedBox(height: Responsive.vp(context, 2)),
              const _PreviewCard(),
              if (GetPlatform.isAndroid &&
                  Get.isRegistered<AccessibilityController>())
                TextButton.icon(
                  icon: const AppIcon(AppIcons.monitorHeart),
                  label: const Text('Diagnóstico do leitor'),
                  onPressed: () => _showReaderStatus(context),
                ),
              SizedBox(height: Responsive.vp(context, 2.6)),
              _buildSectionHeader(
                context,
                'Limites do Semáforo',
                icon: AppIcons.traffic,
              ),
              SizedBox(height: Responsive.vp(context, 1.2)),
              const _ThresholdsSection(),
              SizedBox(height: Responsive.vp(context, 2.6)),
              Obx(
                () => _buildSectionHeader(
                  context,
                  'Apps Monitorados',
                  icon: AppIcons.gridView,
                  trailing:
                      '${controller.selectedMonitoredAppsCount} selecionados',
                ),
              ),
              SizedBox(height: Responsive.vp(context, 1.0)),
              const TrafficLightMonitoredAppsSection(),
              SizedBox(height: Responsive.vp(context, 2.4)),
              _buildSectionHeader(
                context,
                'Posição na Tela',
                icon: AppIcons.gridView,
              ),
              SizedBox(height: Responsive.vp(context, 2)),
              _PositionSelector(),
              SizedBox(height: Responsive.vp(context, 4)),
              _buildSectionHeader(
                context,
                'Tema do Card',
                icon: AppIcons.palette,
              ),
              SizedBox(height: Responsive.vp(context, 2)),
              _ThemeSelector(),
              SizedBox(height: Responsive.vp(context, 4)),
              Obx(
                () => _buildSectionHeader(
                  context,
                  'Indicadores',
                  icon: AppIcons.dashboardCustomize,
                  trailing:
                      '${controller.selectedIndicatorsCount}/4 selecionados',
                ),
              ),
              SizedBox(height: Responsive.vp(context, 2)),
              _IndicatorsGrid(),
              SizedBox(height: Responsive.vp(context, 4)),
              _buildSectionHeader(
                context,
                'Ajustes Visuais',
                icon: AppIcons.tune,
              ),
              SizedBox(height: Responsive.vp(context, 2)),
              _VisualAdjustments(),
              SizedBox(height: Responsive.vp(context, 4)),
              _ColorBlindToggle(),
              SizedBox(height: Responsive.vp(context, 5)),
              _SaveButton(),
              SizedBox(height: Responsive.vp(context, 5)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(
    BuildContext context,
    String title, {
    bool isLive = false,
    IconData? icon,
    String? trailing,
  }) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Row(
      children: [
        if (isLive)
          Container(
            width: Responsive.sp(context, 8),
            height: Responsive.sp(context, 8),
            margin: EdgeInsets.only(right: Responsive.sp(context, 8)),
            decoration: BoxDecoration(
              color: colors.positive,
              shape: BoxShape.circle,
            ),
          ),
        if (icon != null) ...[
          AppIcon(
            icon,
            size: Responsive.sp(context, 20),
            color: colors.textSecondary,
          ),
          SizedBox(width: Responsive.sp(context, 8)),
        ],
        Expanded(
          child: Text(
            title.toUpperCase(),
            style: textTheme.labelMedium?.copyWith(
              color: colors.textSecondary,
              fontSize: Responsive.sp(context, 13),
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
        ),
        if (trailing != null)
          Text(
            trailing,
            style: textTheme.bodySmall?.copyWith(
              color: colors.textTertiary,
              fontSize: Responsive.sp(context, 12),
            ),
          ),
        if (isLive)
          Text(
            'Mude as opções abaixo',
            style: textTheme.bodySmall?.copyWith(
              color: colors.textSecondary,
              fontSize: Responsive.sp(context, 12),
            ),
          ),
      ],
    );
  }
}

class _PreviewCard extends GetView<TrafficLightSettingsController> {
  const _PreviewCard();

  static const Map<String, double> _previewMetricValues = <String, double>{
    'R\$/Km': 2.35,
    'R\$/Hora': 52.80,
    'Lucro/H': 38.90,
    'Nota': 4.9,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Obx(() {
      final previewTheme = _TrafficLightPreviewTheme.fromSettings(
        controller.selectedTheme.value,
      );
      final activeIndicators = controller.orderedActiveIndicators.isEmpty
          ? const ['R\$/Km', 'R\$/Hora', 'Lucro/H']
          : controller.orderedActiveIndicators;
      final signalStatus = _resolveSignalStatus(activeIndicators);
      final signalColor = _resolveSignalColor(
        signalStatus,
        controller.colorBlindMode.value,
        controller.selectedTheme.value,
      );

      return Container(
        height: Responsive.vp(context, 40).clamp(320.0, 400.0),
        width: double.infinity,
        decoration: BoxDecoration(
          color: colors.surfaceMuted,
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: colors.borderSubtle),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: Opacity(
                opacity: 0.08,
                child: CustomPaint(
                  painter: _GridPainter(color: colors.borderStrong),
                ),
              ),
            ),
            Container(
              width: Responsive.hp(context, 55).clamp(0.0, 264.0),
              height: Responsive.vp(context, 36).clamp(288.0, 360.0),
              decoration: BoxDecoration(
                color: colors.background,
                borderRadius: AppRadius.lgAll,
                border: Border.all(
                  color: colors.textSecondary.withValues(alpha: 0.5),
                  width: 2,
                ),
                boxShadow: AppShadows.overlay(colors),
              ),
              child: ClipRRect(
                borderRadius: AppRadius.lgAll,
                child: Stack(
                  children: [
                    Positioned(
                      top: Responsive.vp(context, 1),
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          width: Responsive.hp(context, 12),
                          height: 4,
                          decoration: BoxDecoration(
                            color: colors.borderSubtle,
                            borderRadius: AppRadius.pillAll,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: Responsive.vp(context, 1),
                      left: Responsive.hp(context, 2),
                      right: Responsive.hp(context, 2),
                      child: _buildRideMockup(context),
                    ),
                    _buildTrafficLightPositioned(
                      context,
                      controller.selectedPosition.value,
                      Opacity(
                        opacity: (controller.opacity.value / 100).clamp(
                          0.0,
                          1.0,
                        ),
                        child: _buildTrafficLightPreview(
                          context,
                          previewTheme,
                          activeIndicators,
                          signalStatus,
                          signalColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildRideMockup(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      padding: EdgeInsets.all(Responsive.sp(context, 10)),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: Responsive.sp(context, 12),
                backgroundColor: colors.purple,
              ),
              SizedBox(width: Responsive.sp(context, 8)),
              Expanded(
                child: Text(
                  'Ricardo Silva',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: colors.textPrimary,
                    fontSize: Responsive.sp(context, 10),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: Responsive.sp(context, 4),
                  vertical: Responsive.sp(context, 2),
                ),
                decoration: BoxDecoration(
                  color: colors.warningSoft,
                  borderRadius: AppRadius.xsAll,
                ),
                child: Text(
                  '4.98',
                  style: textTheme.labelSmall?.copyWith(
                    color: colors.warning,
                    fontSize: Responsive.sp(context, 8),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          Divider(height: Responsive.vp(context, 1.5)),
          _buildMockAddress(
            context,
            colors.accentInfo,
            'Shopping Cidade São Paulo',
            '1.2 km',
          ),
          SizedBox(height: Responsive.vp(context, 0.5)),
          _buildMockAddress(
            context,
            colors.negative,
            'Aeroporto de Congonhas',
            '8.5 km',
          ),
          SizedBox(height: Responsive.vp(context, 1)),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              vertical: Responsive.vp(context, 0.8),
            ),
            decoration: BoxDecoration(
              color: colors.positive,
              borderRadius: AppRadius.smAll,
            ),
            alignment: Alignment.center,
            child: Text(
              'Aceitar • R\$ 35,40',
              style: textTheme.labelSmall?.copyWith(
                color: colors.onPositive,
                fontSize: Responsive.sp(context, 10),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Android's FloatingOverlay uses dp for layout and sp for text.
  // Scale the entire card uniformly to fit the phone mockup.
  Widget _buildTrafficLightPreview(
    BuildContext context,
    _TrafficLightPreviewTheme theme,
    List<String> activeIndicators,
    _PreviewSignalStatus signalStatus,
    Color signalColor,
  ) {
    final position = controller.selectedPosition.value;
    final isSide =
        position == TrafficLightPosition.esquerda ||
        position == TrafficLightPosition.direita;
    final screenWidth = MediaQuery.sizeOf(context).width.clamp(1.0, 480.0);
    final cardWidth = isSide ? 104.0 : (screenWidth - 32).clamp(1.0, 356.0);
    const previewScale = 0.55;
    final fontSize = controller.fontSize.value;
    final labelSize = isSide ? 9.0 : (fontSize * 0.42).clamp(9.0, 11.0);
    final valueSize = isSide ? 18.0 : (fontSize * 0.9).clamp(18.0, 22.0);
    final footerSize = isSide ? 10.0 : (fontSize * 0.55).clamp(11.0, 13.0);
    final badgeSize = isSide ? 10.0 : (fontSize * 0.45).clamp(9.0, 10.0);
    final monitoredApp = controller.monitoredApps.entries
        .firstWhere(
          (entry) => entry.value,
          orElse: () => const MapEntry('App', true),
        )
        .key;

    final metrics = [
      for (final name in activeIndicators)
        Row(
          children: [
            Container(
              width: 4,
              height: 22,
              decoration: BoxDecoration(
                color: signalColor,
                borderRadius: AppRadius.xsAll,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _overlayText(
                    _overlayMetricLabel(name),
                    labelSize,
                    theme.labelColor,
                  ),
                  _overlayText(
                    _formatPreviewValue(name),
                    valueSize,
                    theme.primaryTextColor,
                  ),
                ],
              ),
            ),
          ],
        ),
    ];

    const sideRadius = Radius.circular(AppRadius.lg);
    final radius = switch (position) {
      TrafficLightPosition.esquerda => const BorderRadius.horizontal(
        right: sideRadius,
      ),
      TrafficLightPosition.direita => const BorderRadius.horizontal(
        left: sideRadius,
      ),
      _ => AppRadius.lgAll,
    };

    return SizedBox(
      width: cardWidth * previewScale,
      child: FittedBox(
        child: SizedBox(
          width: cardWidth,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: theme.backgroundColor,
              borderRadius: radius,
              boxShadow: AppShadows.overlay(context.colors),
            ),
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(color: signalColor, width: isSide ? 5 : 6),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isSide ? 12 : 18,
                  vertical: isSide ? 12 : 16,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isSide)
                      Column(spacing: 8, children: metrics)
                    else
                      Row(
                        children: [
                          for (final metric in metrics) Expanded(child: metric),
                        ],
                      ),
                    SizedBox(height: isSide ? 8 : 11),
                    Row(
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: theme.badgeBackgroundColor,
                              borderRadius: AppRadius.xsAll,
                            ),
                            child: _overlayText(
                              controller
                                  .displayMonitoredAppLabel(monitoredApp)
                                  .toUpperCase(),
                              badgeSize,
                              theme.badgeTextColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: _overlayText(
                            isSide ? '0h27m\n18.3km' : '0h27m · 18.3km',
                            footerSize,
                            theme.primaryTextColor,
                            maxLines: isSide ? 2 : 1,
                          ),
                        ),
                        if (!isSide) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: signalColor,
                              borderRadius: AppRadius.xsAll,
                            ),
                            child: _overlayText(
                              switch (signalStatus) {
                                _PreviewSignalStatus.good => 'bom',
                                _PreviewSignalStatus.medium => 'médio',
                                _PreviewSignalStatus.bad => 'ruim',
                              },
                              10,
                              signalColor.computeLuminance() > 0.179
                                  ? AppPalette.black
                                  : AppPalette.white,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _overlayText(
    String text,
    double size,
    Color color, {
    int maxLines = 1,
  }) {
    return Text(
      text,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: size,
        fontWeight: FontWeight.w700,
        color: color,
        height: 1.1,
      ),
    );
  }

  Widget _buildTrafficLightPositioned(
    BuildContext context,
    TrafficLightPosition position,
    Widget child,
  ) {
    const inset = 22.0;
    return Positioned.fill(
      top: position == TrafficLightPosition.topo ? inset : 0,
      bottom: position == TrafficLightPosition.rodape ? inset : 0,
      child: Align(
        alignment: switch (position) {
          TrafficLightPosition.topo => Alignment.topCenter,
          TrafficLightPosition.esquerda => Alignment.centerLeft,
          TrafficLightPosition.direita => Alignment.centerRight,
          TrafficLightPosition.rodape => Alignment.bottomCenter,
        },
        child: child,
      ),
    );
  }

  Widget _buildMockAddress(
    BuildContext context,
    Color color,
    String text,
    String dist,
  ) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Row(
      children: [
        AppIcon(AppIcons.dot, color: color, size: Responsive.sp(context, 6)),
        SizedBox(width: Responsive.sp(context, 6)),
        Expanded(
          child: Text(
            text,
            style: textTheme.bodySmall?.copyWith(
              color: colors.textPrimary,
              fontSize: Responsive.sp(context, 8),
            ),
          ),
        ),
        Text(
          dist,
          style: textTheme.bodySmall?.copyWith(
            color: colors.accentInfo,
            fontSize: Responsive.sp(context, 8),
          ),
        ),
      ],
    );
  }

  _PreviewSignalStatus _resolveSignalStatus(List<String> activeIndicators) {
    final statuses = <_PreviewSignalStatus>[];

    if (activeIndicators.contains('R\$/Km')) {
      statuses.add(
        _evaluateThreshold(
          _previewMetricValues['R\$/Km']!,
          controller.gainPerKmBad.value,
          controller.gainPerKmGood.value,
        ),
      );
    }

    if (activeIndicators.contains('R\$/Hora') ||
        activeIndicators.contains('Lucro/H')) {
      statuses.add(
        _evaluateThreshold(
          _previewMetricValues['R\$/Hora']!,
          controller.gainPerHourBad.value,
          controller.gainPerHourGood.value,
        ),
      );
    }

    if (activeIndicators.contains('Nota')) {
      statuses.add(
        _evaluateThreshold(
          _previewMetricValues['Nota']!,
          controller.passengerRatingBad.value,
          controller.passengerRatingGood.value,
        ),
      );
    }

    if (statuses.isEmpty) {
      return _PreviewSignalStatus.good;
    }

    if (statuses.contains(_PreviewSignalStatus.bad)) {
      return _PreviewSignalStatus.bad;
    }
    if (statuses.contains(_PreviewSignalStatus.medium)) {
      return _PreviewSignalStatus.medium;
    }
    return _PreviewSignalStatus.good;
  }

  _PreviewSignalStatus _evaluateThreshold(
    double value,
    double badThreshold,
    double goodThreshold,
  ) {
    if (value < badThreshold) {
      return _PreviewSignalStatus.bad;
    }
    if (value >= goodThreshold) {
      return _PreviewSignalStatus.good;
    }
    return _PreviewSignalStatus.medium;
  }

  Color _resolveSignalColor(
    _PreviewSignalStatus status,
    bool colorBlindMode,
    TrafficLightTheme theme,
  ) {
    final dark = theme == TrafficLightTheme.escuro;
    return switch (status) {
      _PreviewSignalStatus.good when colorBlindMode =>
        dark ? AppPalette.blueDark : AppPalette.blueLight,
      _PreviewSignalStatus.good =>
        dark ? AppPalette.greenDark : AppPalette.greenLight,
      _PreviewSignalStatus.medium => AppPalette.amberBright,
      _PreviewSignalStatus.bad when colorBlindMode =>
        dark ? AppPalette.purpleDark : AppPalette.purpleLight,
      _PreviewSignalStatus.bad =>
        dark ? AppPalette.redDark : AppPalette.redLight,
    };
  }

  String _overlayMetricLabel(String name) {
    if (name == 'Lucro/H') {
      return 'Lucro';
    }
    return name;
  }

  String _formatPreviewValue(String name) {
    final value = _previewMetricValues[name] ?? 0.0;
    if (name == 'Nota') {
      return value.toStringAsFixed(1);
    }
    return value.toStringAsFixed(2);
  }
}

class _TrafficLightPreviewTheme {
  final Color backgroundColor;
  final Color primaryTextColor;
  final Color labelColor;
  final Color badgeBackgroundColor;
  final Color badgeTextColor;

  const _TrafficLightPreviewTheme({
    required this.backgroundColor,
    required this.primaryTextColor,
    required this.labelColor,
    required this.badgeBackgroundColor,
    required this.badgeTextColor,
  });

  factory _TrafficLightPreviewTheme.fromSettings(TrafficLightTheme theme) {
    switch (theme) {
      case TrafficLightTheme.claro:
        return const _TrafficLightPreviewTheme(
          backgroundColor: AppPalette.white,
          primaryTextColor: AppPalette.dark950,
          labelColor: AppPalette.gray600,
          badgeBackgroundColor: AppPalette.black,
          badgeTextColor: AppPalette.white,
        );
      case TrafficLightTheme.escuro:
        return const _TrafficLightPreviewTheme(
          backgroundColor: AppPalette.dark950,
          primaryTextColor: AppPalette.white,
          labelColor: AppPalette.darkTextSecondary,
          badgeBackgroundColor: AppPalette.white,
          badgeTextColor: AppPalette.black,
        );
      case TrafficLightTheme.verde:
        return _TrafficLightPreviewTheme(
          backgroundColor: Color.lerp(
            AppPalette.greenDark,
            AppPalette.white,
            0.55,
          )!,
          primaryTextColor: AppPalette.black,
          labelColor: AppPalette.dark950,
          badgeBackgroundColor: AppPalette.black,
          badgeTextColor: AppPalette.white,
        );
    }
  }
}

enum _PreviewSignalStatus { good, medium, bad }

class _ThresholdsSection extends GetView<TrafficLightSettingsController> {
  const _ThresholdsSection();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      children: [
        _ThresholdEditorCard(
          title: 'Ganho por KM',
          subtitle: 'Valores por km rodado',
          icon: AppIcons.altRoute,
          accent: colors.positive,
          badLabel: 'Ruim',
          goodLabel: 'Bom',
          badController: controller.gainPerKmBadController,
          goodController: controller.gainPerKmGoodController,
          onBadDecrement: controller.decrementGainPerKmBad,
          onBadIncrement: controller.incrementGainPerKmBad,
          onGoodDecrement: controller.decrementGainPerKmGood,
          onGoodIncrement: controller.incrementGainPerKmGood,
          onBadSubmitted: controller.updateGainPerKmBad,
          onGoodSubmitted: controller.updateGainPerKmGood,
        ),
        SizedBox(height: Responsive.vp(context, 1.2)),
        _ThresholdEditorCard(
          title: 'Ganho por Hora',
          subtitle: 'Valores por hora trabalhada',
          icon: AppIcons.schedule,
          accent: colors.purple,
          badLabel: 'Ruim',
          goodLabel: 'Bom',
          badController: controller.gainPerHourBadController,
          goodController: controller.gainPerHourGoodController,
          onBadDecrement: controller.decrementGainPerHourBad,
          onBadIncrement: controller.incrementGainPerHourBad,
          onGoodDecrement: controller.decrementGainPerHourGood,
          onGoodIncrement: controller.incrementGainPerHourGood,
          onBadSubmitted: controller.updateGainPerHourBad,
          onGoodSubmitted: controller.updateGainPerHourGood,
        ),
        SizedBox(height: Responsive.vp(context, 1.2)),
        _ThresholdEditorCard(
          title: 'Avaliação do Passageiro',
          subtitle: 'Nota mínima ideal',
          icon: AppIcons.person,
          accent: colors.warning,
          badLabel: 'Ruim',
          goodLabel: 'Bom',
          badController: controller.passengerRatingBadController,
          goodController: controller.passengerRatingGoodController,
          onBadDecrement: controller.decrementPassengerRatingBad,
          onBadIncrement: controller.incrementPassengerRatingBad,
          onGoodDecrement: controller.decrementPassengerRatingGood,
          onGoodIncrement: controller.incrementPassengerRatingGood,
          onBadSubmitted: controller.updatePassengerRatingBad,
          onGoodSubmitted: controller.updatePassengerRatingGood,
        ),
      ],
    );
  }
}

class _ThresholdEditorCard extends StatelessWidget {
  const _ThresholdEditorCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.badLabel,
    required this.goodLabel,
    required this.badController,
    required this.goodController,
    required this.onBadDecrement,
    required this.onBadIncrement,
    required this.onGoodDecrement,
    required this.onGoodIncrement,
    required this.onBadSubmitted,
    required this.onGoodSubmitted,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final String badLabel;
  final String goodLabel;
  final TextEditingController badController;
  final TextEditingController goodController;
  final VoidCallback onBadDecrement;
  final VoidCallback onBadIncrement;
  final VoidCallback onGoodDecrement;
  final VoidCallback onGoodIncrement;
  final ValueChanged<String> onBadSubmitted;
  final ValueChanged<String> onGoodSubmitted;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      padding: EdgeInsets.all(Responsive.sp(context, 14)),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: Responsive.sp(context, 34),
                height: Responsive.sp(context, 34),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: AppRadius.mdAll,
                ),
                child: AppIcon(
                  icon,
                  color: accent,
                  size: Responsive.sp(context, 18),
                ),
              ),
              SizedBox(width: Responsive.sp(context, 10)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textPrimary,
                        fontSize: Responsive.sp(context, 16),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textTertiary,
                        fontSize: Responsive.sp(context, 11),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: Responsive.vp(context, 1.4)),
          Row(
            children: [
              Expanded(
                child: _ThresholdValueBox(
                  label: badLabel,
                  controller: badController,
                  borderColor: colors.negative,
                  onDecrement: onBadDecrement,
                  onIncrement: onBadIncrement,
                  onSubmitted: onBadSubmitted,
                ),
              ),
              SizedBox(width: Responsive.sp(context, 10)),
              Expanded(
                child: _ThresholdValueBox(
                  label: goodLabel,
                  controller: goodController,
                  borderColor: colors.positive,
                  onDecrement: onGoodDecrement,
                  onIncrement: onGoodIncrement,
                  onSubmitted: onGoodSubmitted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ThresholdValueBox extends StatelessWidget {
  const _ThresholdValueBox({
    required this.label,
    required this.controller,
    required this.borderColor,
    required this.onDecrement,
    required this.onIncrement,
    required this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final Color borderColor;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.labelMedium?.copyWith(
            color: colors.textSecondary,
            fontSize: Responsive.sp(context, 12),
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: Responsive.vp(context, 0.8)),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: Responsive.sp(context, 10),
            vertical: Responsive.sp(context, 8),
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadius.mdAll,
            border: Border.all(color: borderColor.withValues(alpha: 0.5)),
          ),
          child: Row(
            children: [
              _ThresholdIconButton(
                icon: AppIcons.remove,
                color: borderColor,
                onTap: onDecrement,
              ),
              SizedBox(width: Responsive.sp(context, 8)),
              Expanded(
                child: TextField(
                  controller: controller,
                  onSubmitted: onSubmitted,
                  onEditingComplete: () => onSubmitted(controller.text),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textAlign: TextAlign.center,
                  style: textTheme.titleSmall?.copyWith(
                    color: colors.textPrimary,
                    fontSize: Responsive.sp(context, 15),
                    fontWeight: FontWeight.w800,
                  ),
                  decoration: const InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              SizedBox(width: Responsive.sp(context, 8)),
              _ThresholdIconButton(
                icon: AppIcons.add,
                color: borderColor,
                onTap: onIncrement,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ThresholdIconButton extends StatelessWidget {
  const _ThresholdIconButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.pillAll,
      child: Padding(
        padding: EdgeInsets.all(Responsive.sp(context, 2)),
        child: AppIcon(icon, color: color, size: Responsive.sp(context, 20)),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 0.5;

    for (double i = 0; i < size.width; i += 20) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), paint);
    }
    for (double i = 0; i < size.height; i += 20) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _PositionSelector extends GetView<TrafficLightSettingsController> {
  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 8,
      children: [
        _buildItem(
          context,
          TrafficLightPosition.topo,
          AppIcons.alignTop,
          'Topo',
        ),
        _buildItem(
          context,
          TrafficLightPosition.esquerda,
          AppIcons.alignLeft,
          'Esquerda',
        ),
        _buildItem(
          context,
          TrafficLightPosition.direita,
          AppIcons.alignRight,
          'Direita',
        ),
        _buildItem(
          context,
          TrafficLightPosition.rodape,
          AppIcons.alignBottom,
          'Rodapé',
        ),
      ],
    );
  }

  Widget _buildItem(
    BuildContext context,
    TrafficLightPosition pos,
    IconData icon,
    String label,
  ) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Obx(() {
      final isSelected = controller.selectedPosition.value == pos;
      return Expanded(
        child: GestureDetector(
          onTap: () => controller.selectedPosition.value = pos,
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              vertical: Responsive.vp(context, 1.5),
            ),
            decoration: BoxDecoration(
              color: isSelected ? colors.primary : colors.surfaceSubtle,
              borderRadius: AppRadius.lgAll,
              border: Border.all(
                color: isSelected ? colors.primary : colors.borderSubtle,
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Column(
              children: [
                AppIcon(
                  icon,
                  color: isSelected ? colors.onPrimary : colors.textSecondary,
                  size: Responsive.sp(context, 24),
                ),
                SizedBox(height: Responsive.vp(context, 1)),
                Text(
                  label,
                  style: textTheme.labelSmall?.copyWith(
                    color: isSelected ? colors.onPrimary : colors.textSecondary,
                    fontSize: Responsive.sp(context, 11),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class _ThemeSelector extends GetView<TrafficLightSettingsController> {
  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 8,
      children: [
        _buildItem(
          context,
          TrafficLightTheme.claro,
          'Claro',
          AppPalette.white,
          AppPalette.black,
        ),
        _buildItem(
          context,
          TrafficLightTheme.escuro,
          'Escuro',
          AppPalette.dark950,
          AppPalette.white,
        ),
        _buildItem(
          context,
          TrafficLightTheme.verde,
          'Verde',
          Color.lerp(AppPalette.greenLight, AppPalette.black, 0.45)!,
          AppPalette.white,
        ),
      ],
    );
  }

  Widget _buildItem(
    BuildContext context,
    TrafficLightTheme theme,
    String label,
    Color bg,
    Color text,
  ) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Obx(() {
      final isSelected = controller.selectedTheme.value == theme;
      return Expanded(
        child: GestureDetector(
          onTap: () => controller.selectedTheme.value = theme,
          child: Column(
            children: [
              Container(
                width: double.infinity,
                height: Responsive.vp(context, 8),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: AppRadius.lgAll,
                  border: Border.all(
                    color: isSelected
                        ? colors.borderStrong
                        : colors.borderSubtle,
                    width: 2,
                  ),
                ),
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(width: 2, height: 20, color: colors.positive),
                      const SizedBox(width: 4),
                      Text(
                        '2.35',
                        style: textTheme.labelLarge?.copyWith(
                          color: text,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 2,
                        height: 20,
                        color: AppPalette.amberBright,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '52',
                        style: textTheme.labelLarge?.copyWith(
                          color: text,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: Responsive.vp(context, 1)),
              Text(
                label,
                style: textTheme.labelMedium?.copyWith(
                  color: isSelected ? colors.textPrimary : colors.textSecondary,
                  fontSize: Responsive.sp(context, 12),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _IndicatorsGrid extends GetView<TrafficLightSettingsController> {
  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.8,
      children: [
        _buildIndicator(context, 'R\$/Km', AppIcons.speed, '1'),
        _buildIndicator(context, 'R\$/Hora', AppIcons.timer, '2'),
        _buildIndicator(context, 'Lucro/H', AppIcons.trendingUp, '4'),
        _buildIndicator(context, 'Nota', AppIcons.person, '3'),
      ],
    );
  }

  Widget _buildIndicator(
    BuildContext context,
    String name,
    IconData icon,
    String number,
  ) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Obx(() {
      final isActive = controller.indicators[name] ?? false;
      return GestureDetector(
        onTap: () => controller.toggleIndicator(name),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: Responsive.hp(context, 3),
            vertical: Responsive.vp(context, 1),
          ),
          decoration: BoxDecoration(
            color: colors.surfaceSubtle,
            borderRadius: AppRadius.lgAll,
            border: Border.all(
              color: isActive ? colors.borderStrong : colors.borderSubtle,
              width: isActive ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: Responsive.sp(context, 8),
                  vertical: Responsive.sp(context, 2),
                ),
                decoration: BoxDecoration(
                  color: isActive ? colors.primary : colors.surfaceMuted,
                  borderRadius: AppRadius.smAll,
                ),
                child: Text(
                  number,
                  style: textTheme.labelSmall?.copyWith(
                    color: isActive ? colors.onPrimary : colors.textSecondary,
                    fontSize: Responsive.sp(context, 9),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              AppIcon(
                icon,
                size: Responsive.sp(context, 20),
                color: isActive ? colors.textPrimary : colors.textSecondary,
              ),
              SizedBox(height: Responsive.vp(context, 0.5)),
              Text(
                name,
                style: textTheme.labelSmall?.copyWith(
                  color: isActive ? colors.textPrimary : colors.textSecondary,
                  fontSize: Responsive.sp(context, 11),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      );
    });
  }
}

class _VisualAdjustments extends GetView<TrafficLightSettingsController> {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: EdgeInsets.all(Responsive.sp(context, 20)),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        children: [
          _buildSliderRow(
            context,
            'Tamanho da Fonte',
            controller.fontSize,
            10,
            30,
          ),
          SizedBox(height: Responsive.vp(context, 2.5)),
          _buildSliderRow(context, 'Opacidade', controller.opacity, 0, 100),
          SizedBox(height: Responsive.vp(context, 2.5)),
          _buildSliderRow(
            context,
            'Duração do Card',
            controller.cardDuration,
            5,
            30,
          ),
        ],
      ),
    );
  }

  Widget _buildSliderRow(
    BuildContext context,
    String label,
    RxDouble value,
    double min,
    double max,
  ) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            AppIcon(
              _getIcon(label),
              size: Responsive.sp(context, 18),
              color: colors.textPrimary,
            ),
            SizedBox(width: Responsive.sp(context, 8)),
            Expanded(
              child: Text(
                label,
                style: textTheme.titleSmall?.copyWith(
                  color: colors.textPrimary,
                  fontSize: Responsive.sp(context, 14),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: Responsive.sp(context, 8),
                vertical: Responsive.sp(context, 4),
              ),
              decoration: BoxDecoration(
                color: colors.surfaceMuted,
                borderRadius: AppRadius.smAll,
              ),
              child: Obx(
                () => Text(
                  label == 'Opacidade'
                      ? '${value.value.toInt()}%'
                      : (label == 'Duração do Card'
                            ? '${value.value.toInt()}s'
                            : '${value.value.toInt()}'),
                  style: textTheme.labelMedium?.copyWith(
                    color: colors.textPrimary,
                    fontSize: Responsive.sp(context, 12),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        Obx(
          () => Slider(
            value: value.value,
            min: min,
            max: max,
            activeColor: colors.primary,
            inactiveColor: colors.borderSubtle,
            thumbColor: colors.primary,
            onChanged: (v) => value.value = v,
          ),
        ),
      ],
    );
  }

  IconData _getIcon(String label) {
    if (label.contains('Fonte')) return AppIcons.textFields;
    if (label.contains('Opacidade')) return AppIcons.opacity;
    return AppIcons.timer;
  }
}

class _ColorBlindToggle extends GetView<TrafficLightSettingsController> {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      padding: EdgeInsets.all(Responsive.sp(context, 20)),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        children: [
          AppIcon(
            AppIcons.accessibility,
            color: colors.textPrimary,
            size: Responsive.sp(context, 24),
          ),
          SizedBox(width: Responsive.sp(context, 12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Modo daltônico',
                  style: textTheme.titleSmall?.copyWith(
                    color: colors.textPrimary,
                    fontSize: Responsive.sp(context, 14),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Usar paleta adaptada no preview',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                    fontSize: Responsive.sp(context, 12),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: Responsive.sp(context, 8)),
          Obx(
            () => Switch(
              value: controller.colorBlindMode.value,
              onChanged: (v) => controller.colorBlindMode.value = v,
              activeThumbColor: colors.onPrimary,
              activeTrackColor: colors.primary,
              inactiveThumbColor: colors.textSecondary,
              inactiveTrackColor: colors.surfaceMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _SaveButton extends GetView<TrafficLightSettingsController> {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return SizedBox(
      width: double.infinity,
      height: Responsive.vp(context, 7).clamp(48.0, 60.0),
      child: ElevatedButton.icon(
        onPressed: controller.saveSettings,
        icon: AppIcon(
          AppIcons.save,
          color: colors.onPrimary,
          size: Responsive.sp(context, 20),
        ),
        label: Text(
          'Salvar Configurações',
          style: textTheme.titleMedium?.copyWith(
            color: colors.onPrimary,
            fontSize: Responsive.sp(context, 16),
            fontWeight: FontWeight.w700,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
          elevation: 0,
        ),
      ),
    );
  }
}
