import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart' show Distance, LatLng;

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/utils/responsive.dart';
import '../../../widgets/app_loading_indicator.dart';
import '../../../../domain/entities/tracked_route_point_entity.dart';
import '../shift_route_controller.dart';

class ShiftRouteContent extends GetView<ShiftRouteController> {
  const ShiftRouteContent({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Obx(() {
      if (controller.isLoading.value) {
        return AppLoadingScreen(
          label: 'Carregando rota do turno',
          accentColor: colors.accentInfo,
        );
      }

      if (controller.errorMessage.value != null) {
        return _ShiftRouteState(
          icon: AppIcons.map,
          title: controller.errorMessage.value!,
          actionLabel: 'Tentar novamente',
          onPressed: controller.loadRoute,
        );
      }

      final route = controller.route.value;
      if (route == null || !route.hasPoints) {
        return const _ShiftRouteState(
          icon: AppIcons.route,
          title: 'Nenhum ponto de rota foi registrado para este turno.',
        );
      }

      final polylinePoints = route.points
          .map((point) => LatLng(point.latitude, point.longitude))
          .toList();
      final center = _calculateCenter(route.points);
      final shift = controller.shift.value;

      return SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          Responsive.hp(context, 4.0).clamp(12.0, 20.0),
          16,
          Responsive.hp(context, 4.0).clamp(12.0, 20.0),
          32,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header Card ──────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: AppRadius.lgAll,
                border: Border.all(color: colors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: colors.surfaceMuted,
                          shape: BoxShape.circle,
                        ),
                        child: AppIcon(
                          AppIcons.calendarToday,
                          color: colors.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          shift?.date ?? 'Detalhes do Turno',
                          style: textTheme.titleLarge?.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _MetricChip(
                        icon: AppIcons.route,
                        label: '${route.totalDistanceKm.toStringAsFixed(1)} km',
                        subtitle: 'Rastreados',
                        color: colors.accentInfo,
                        softColor: colors.accentInfoSoft,
                      ),
                      _MetricChip(
                        icon: AppIcons.pinDrop,
                        label: '${route.pointCount}',
                        subtitle: 'Pontos',
                        color: colors.positive,
                        softColor: colors.positiveSoft,
                      ),
                      _MetricChip(
                        icon: AppIcons.schedule,
                        label:
                            '${_formatTime(route.startedAt)} - ${_formatTime(route.endedAt)}',
                        subtitle: 'Tempo total',
                        color: colors.warning,
                        softColor: colors.warningSoft,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ── Área do Mapa ──────────────────────────────────────
            Container(
              height: 420,
              decoration: BoxDecoration(
                color: colors.surfaceSubtle,
                borderRadius: AppRadius.lgAll,
                border: Border.all(color: colors.borderSubtle, width: 1.5),
              ),
              clipBehavior: Clip.antiAlias,
              child: _MapCanvas(
                rawPoints: polylinePoints,
                center: center,
                isFullScreen: false,
              ),
            ),
          ],
        ),
      );
    });
  }

  LatLng _calculateCenter(List<TrackedRoutePointEntity> points) {
    if (points.isEmpty) return const LatLng(0, 0);
    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;

    for (var point in points) {
      if (point.latitude < minLat) minLat = point.latitude;
      if (point.latitude > maxLat) maxLat = point.latitude;
      if (point.longitude < minLng) minLng = point.longitude;
      if (point.longitude > maxLng) maxLng = point.longitude;
    }

    return LatLng((minLat + maxLat) / 2, (minLng + maxLng) / 2);
  }

  String _formatTime(DateTime value) {
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

// ── Smart Map Canvas ─────────────────────────

class _MapCanvas extends StatelessWidget {
  final List<LatLng> rawPoints;
  final LatLng center;
  final bool isFullScreen;

  const _MapCanvas({
    required this.rawPoints,
    required this.center,
    this.isFullScreen = false,
  });

  List<LatLng> _roundedRoute() {
    if (rawPoints.length < 3) return rawPoints;

    const distance = Distance();
    final points = [rawPoints.first];
    for (var index = 1; index < rawPoints.length - 1; index++) {
      final previous = rawPoints[index - 1];
      final corner = rawPoints[index];
      final next = rawPoints[index + 1];
      if ((previous.longitude - corner.longitude).abs() > 180 ||
          (next.longitude - corner.longitude).abs() > 180) {
        points.add(corner);
        continue;
      }

      // Round only the immediate corner so long GPS gaps stay visible.
      final before = _interpolate(
        corner,
        previous,
        (12 / distance(corner, previous)).clamp(0.0, 0.25),
      );
      final after = _interpolate(
        corner,
        next,
        (12 / distance(corner, next)).clamp(0.0, 0.25),
      );
      points.add(before);
      for (final fraction in const [0.25, 0.5, 0.75]) {
        points.add(
          _interpolate(
            _interpolate(before, corner, fraction),
            _interpolate(corner, after, fraction),
            fraction,
          ),
        );
      }
      points.add(after);
    }
    return points..add(rawPoints.last);
  }

  LatLng _interpolate(LatLng start, LatLng end, double fraction) => LatLng(
    start.latitude + (end.latitude - start.latitude) * fraction,
    start.longitude + (end.longitude - start.longitude) * fraction,
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bounds = LatLngBounds.fromPoints(rawPoints);
    final hasDistinctPoints = bounds.southWest != bounds.northEast;

    return Stack(
      children: [
        FlutterMap(
          options: MapOptions(
            initialCenter: center,
            initialZoom: 14.5,
            initialCameraFit: hasDistinctPoints
                ? CameraFit.bounds(
                    bounds: bounds,
                    padding: const EdgeInsets.fromLTRB(32, 58, 32, 32),
                    maxZoom: 16,
                  )
                : null,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://mt1.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
              userAgentPackageName: 'br.com.direcaofinanceira.app',
            ),
            PolylineLayer(
              simplificationTolerance: 0.25,
              polylines: [
                Polyline(
                  points: _roundedRoute(),
                  strokeWidth: 4.5,
                  color: colors.accentInfo,
                  borderStrokeWidth: 2,
                  borderColor: colors.onMedia,
                  strokeJoin: StrokeJoin.round,
                  strokeCap: StrokeCap.round,
                ),
              ],
            ),
            MarkerLayer(
              alignment: Alignment.topCenter,
              rotate: true,
              markers: [
                Marker(
                  point: rawPoints.first,
                  width: 32,
                  height: 40,
                  child: _RoutePin(
                    color: colors.positive,
                    label: rawPoints.first == rawPoints.last
                        ? 'Início e fim do turno'
                        : 'Início do turno',
                  ),
                ),
                if (rawPoints.first != rawPoints.last)
                  Marker(
                    point: rawPoints.last,
                    width: 32,
                    height: 40,
                    child: _RoutePin(
                      color: colors.negative,
                      label: 'Fim do turno',
                    ),
                  ),
              ],
            ),
          ],
        ),
        Positioned(
          top: isFullScreen ? MediaQuery.of(context).padding.top + 16 : 16,
          right: isFullScreen ? null : 16,
          left: isFullScreen ? 16 : null,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: AppRadius.lgAll,
              boxShadow: AppShadows.overlay(colors),
            ),
            child: Material(
              color: colors.mediaBackground.withValues(alpha: 0.85),
              borderRadius: AppRadius.lgAll,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  if (isFullScreen) {
                    Get.back();
                  } else {
                    Get.to(
                      () => _FullScreenMapPage(
                        rawPoints: rawPoints,
                        center: center,
                      ),
                      transition: Transition.fadeIn,
                    );
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: AppIcon(
                    isFullScreen ? AppIcons.close : AppIcons.fullscreen,
                    color: colors.onMedia,
                    size: 26,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FullScreenMapPage extends StatelessWidget {
  final List<LatLng> rawPoints;
  final LatLng center;

  const _FullScreenMapPage({required this.rawPoints, required this.center});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      body: _MapCanvas(
        rawPoints: rawPoints,
        center: center,
        isFullScreen: true,
      ),
    );
  }
}

// ── Widgets Extras ─────────────────────────

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.softColor,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final Color softColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: softColor,
              borderRadius: AppRadius.mdAll,
            ),
            child: AppIcon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: textTheme.labelLarge?.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: textTheme.labelSmall?.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w500,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoutePin extends StatelessWidget {
  const _RoutePin({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: label,
      image: true,
      child: CustomPaint(
        painter: _RoutePinPainter(
          color: color,
          borderColor: colors.onMedia,
          shadowColor: colors.shadowOverlay,
        ),
      ),
    );
  }
}

class _RoutePinPainter extends CustomPainter {
  const _RoutePinPainter({
    required this.color,
    required this.borderColor,
    required this.shadowColor,
  });

  final Color color;
  final Color borderColor;
  final Color shadowColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.width / 2;
    final outline = Path()
      ..moveTo(center, size.height - 1)
      ..cubicTo(center - 5, 32, 2, 24, 2, 16)
      ..arcToPoint(
        Offset(size.width - 2, 16),
        radius: Radius.circular(center - 2),
      )
      ..cubicTo(size.width - 2, 24, center + 5, 32, center, size.height - 1)
      ..close();

    canvas.drawShadow(outline, shadowColor, 3, false);
    canvas.drawPath(outline, Paint()..color = color);
    canvas.drawPath(
      outline,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(Offset(center, 16), 4.5, Paint()..color = borderColor);
  }

  @override
  bool shouldRepaint(_RoutePinPainter oldDelegate) =>
      color != oldDelegate.color ||
      borderColor != oldDelegate.borderColor ||
      shadowColor != oldDelegate.shadowColor;
}

class _ShiftRouteState extends StatelessWidget {
  const _ShiftRouteState({
    required this.icon,
    required this.title,
    this.actionLabel,
    this.onPressed,
  });

  final IconData icon;
  final String title;
  final String? actionLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: colors.surfaceMuted,
                shape: BoxShape.circle,
              ),
              child: AppIcon(icon, color: colors.textSecondary, size: 48),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              textAlign: TextAlign.center,
              style: context.appTextTheme.titleMedium?.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
            if (actionLabel != null && onPressed != null) ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: onPressed,
                icon: const AppIcon(AppIcons.refresh, size: 20),
                label: Text(actionLabel!),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.lgAll,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
