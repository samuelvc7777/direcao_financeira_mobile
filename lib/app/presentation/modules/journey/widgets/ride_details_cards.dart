import 'package:flutter/material.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../domain/entities/ride_entity.dart';
import 'ride_details_atoms.dart';
import 'ride_details_models.dart';

/// Header hero flat de alto contraste, chip do app, data/hora e status badge.
class RideHeroHeader extends StatelessWidget {
  const RideHeroHeader({
    super.key,
    required this.ride,
    required this.status,
    required this.isDark,
  });

  final RideEntity ride;
  final RideStatusData status;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      color: colors.inverseSurface,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 48, 20, 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _AppChip(appName: ride.appName),
              const SizedBox(height: 10),
              Text(
                '${ride.date}  •  ${ride.time}',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onInverseMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Detalhes da Corrida',
                style: textTheme.headlineLarge?.copyWith(
                  color: colors.onInverseSurface,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 10),
              RideStatusBadge(status: status),
            ],
          ),
        ),
      ),
    );
  }
}

/// Chip com ícone do táxi e nome do app (Uber/99/etc).
class _AppChip extends StatelessWidget {
  const _AppChip({required this.appName});
  final String appName;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: colors.onInverseChip,
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: colors.onInverseDivider, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(AppIcons.taxi, color: colors.onInverseSurface, size: 14),
          const SizedBox(width: 6),
          Text(
            appName,
            style: context.appTextTheme.labelMedium?.copyWith(
              color: colors.onInverseSurface,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

/// Card hero flat de alto contraste que exibe o valor bruto e passageiro.
class RideValueHeroCard extends StatelessWidget {
  const RideValueHeroCard({
    super.key,
    required this.ride,
    required this.isDark,
  });

  final RideEntity ride;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: colors.inverseSurface,
        borderRadius: AppRadius.lgAll,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Valor Bruto',
                  style: textTheme.labelMedium?.copyWith(
                    color: colors.onInverseMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  formatRideCurrency(ride.grossValueCents),
                  style: textTheme.displayMedium?.copyWith(
                    color: colors.onInverseSurface,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    AppIcon(
                      AppIcons.person,
                      color: colors.onInverseMuted,
                      size: 13,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      ride.passenger,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onInverseMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: colors.onInverseChip,
              borderRadius: AppRadius.lgAll,
              border: Border.all(color: colors.onInverseDivider, width: 1),
            ),
            child: AppIcon(
              AppIcons.money,
              color: colors.onInverseSurface,
              size: 26,
            ),
          ),
        ],
      ),
    );
  }
}

/// Grid 2×2 de tiles de métricas da corrida.
class RideMetricsGrid extends StatelessWidget {
  const RideMetricsGrid({super.key, required this.ride, required this.isDark});

  final RideEntity ride;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final metrics = [
      RideMetricData(
        label: 'Km total',
        value: _formatKm(ride.totalKm),
        icon: AppIcons.straighten,
        color: colors.accentInfo,
      ),
      RideMetricData(
        label: 'Tempo total',
        value: '${ride.durationMinutes} min',
        icon: AppIcons.timer,
        color: colors.teal,
      ),
      RideMetricData(
        label: 'Ganho / km',
        value: formatRideCurrency(ride.gainPerKmCents),
        icon: AppIcons.route,
        color: colors.positive,
      ),
      RideMetricData(
        label: 'Ganho / hora',
        value: formatRideCurrency(ride.gainPerHourCents),
        icon: AppIcons.timelapse,
        color: colors.warning,
      ),
      RideMetricData(
        label: 'Avaliacao',
        value: _formatRating(ride.passengerRating),
        icon: AppIcons.star,
        color: colors.negative,
      ),
      RideMetricData(
        label: 'App',
        value: ride.appName,
        icon: AppIcons.phone,
        color: colors.purple,
      ),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 1.55,
      children: metrics
          .map((m) => _MetricTile(data: m, isDark: isDark))
          .toList(),
    );
  }

  String _formatKm(double km) {
    return '${km.toStringAsFixed(1).replaceAll('.', ',')} km';
  }

  String _formatRating(double? rating) {
    if (rating == null) {
      return '';
    }

    return rating.toStringAsFixed(1).replaceAll('.', ',');
  }
}

/// Tile individual de uma métrica no grid.
class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.data, required this.isDark});

  final RideMetricData data;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: rideCardDecoration(colors),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: data.color.withValues(alpha: 0.14),
              borderRadius: AppRadius.smAll,
            ),
            child: AppIcon(data.icon, color: data.color, size: 16),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                data.label,
                style: textTheme.labelSmall?.copyWith(
                  color: colors.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                data.value,
                style: textTheme.titleSmall?.copyWith(
                  color: colors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Card visual de rota: Origem → conector vertical → Destino.
class RideRouteCard extends StatelessWidget {
  const RideRouteCard({
    super.key,
    required this.ride,
    required this.isDark,
    this.onOpenOrigin,
    this.onOpenDestination,
  });

  final RideEntity ride;
  final bool isDark;
  final VoidCallback? onOpenOrigin;
  final VoidCallback? onOpenDestination;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: rideCardDecoration(colors),
      child: Column(
        children: [
          _RouteStop(
            icon: AppIcons.radioChecked,
            iconColor: colors.positive,
            label: 'Origem',
            value: ride.origin,
            isDark: isDark,
            onOpen: onOpenOrigin,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 20),
            child: Row(
              children: [
                Container(
                  width: 2,
                  height: 28,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: colors.borderSubtle,
                    borderRadius: AppRadius.xsAll,
                  ),
                ),
              ],
            ),
          ),
          _RouteStop(
            icon: AppIcons.location,
            iconColor: colors.negative,
            label: 'Destino',
            value: ride.destination,
            isDark: isDark,
            onOpen: onOpenDestination,
          ),
        ],
      ),
    );
  }
}

/// Linha de parada na rota (Origem ou Destino).
class _RouteStop extends StatelessWidget {
  const _RouteStop({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.isDark,
    this.onOpen,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final bool isDark;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        AppIcon(icon, color: iconColor, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: textTheme.labelSmall?.copyWith(
                  color: colors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: textTheme.titleSmall?.copyWith(
                  color: colors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filledTonal(
          onPressed: onOpen,
          tooltip: 'Abrir $label no Maps',
          icon: const AppIcon(AppIcons.openInNew, size: 18),
          style: IconButton.styleFrom(
            backgroundColor: colors.surfaceMuted,
            foregroundColor: colors.textPrimary,
            disabledBackgroundColor: colors.surfaceSubtle,
            disabledForegroundColor: colors.textTertiary,
            minimumSize: const Size(38, 38),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
      ],
    );
  }
}

/// Card de informações gerais: status, passageiro, data e horário.
class RideInfoCard extends StatelessWidget {
  const RideInfoCard({
    super.key,
    required this.ride,
    required this.status,
    required this.isDark,
  });

  final RideEntity ride;
  final RideStatusData status;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: rideCardDecoration(colors),
      child: Column(
        children: [
          _InfoRow(
            icon: AppIcons.syncAlt,
            iconColor: status.color,
            label: 'Status',
            isDark: isDark,
            trailing: RideStatusBadge(status: status, compact: true),
          ),
          RideCardDivider(isDark: isDark),
          _InfoRow(
            icon: AppIcons.person,
            iconColor: colors.accentInfo,
            label: 'Passageiro',
            value: ride.passenger,
            isDark: isDark,
          ),
          RideCardDivider(isDark: isDark),
          _InfoRow(
            icon: AppIcons.calendarToday,
            iconColor: colors.warning,
            label: 'Data',
            value: ride.date,
            isDark: isDark,
          ),
          RideCardDivider(isDark: isDark),
          _InfoRow(
            icon: AppIcons.accessTime,
            iconColor: colors.purple,
            label: 'Horário',
            value: ride.time,
            isDark: isDark,
          ),
        ],
      ),
    );
  }
}

/// Linha de informação com ícone colorido, label e valor ou widget trailing.
class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.isDark,
    this.value,
    this.trailing,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String? value;
  final Widget? trailing;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: AppRadius.smAll,
            ),
            child: AppIcon(icon, color: iconColor, size: 16),
          ),
          const SizedBox(width: 14),
          Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: colors.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          if (trailing != null)
            trailing!
          else if (value != null)
            Text(
              value!,
              style: textTheme.titleSmall?.copyWith(
                color: colors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}
