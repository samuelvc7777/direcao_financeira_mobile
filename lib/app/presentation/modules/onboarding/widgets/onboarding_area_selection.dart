import 'package:flutter/material.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/onboarding_progress_entity.dart';
import 'onboarding_area_card.dart';

class OnboardingAreaSelection extends StatefulWidget {
  const OnboardingAreaSelection({
    super.key,
    required this.reduceMotion,
    required this.isNavigating,
    required this.onAreaSelected,
  });

  final bool reduceMotion;
  final bool isNavigating;
  final ValueChanged<OnboardingArea> onAreaSelected;

  @override
  State<OnboardingAreaSelection> createState() =>
      _OnboardingAreaSelectionState();
}

class _OnboardingAreaSelectionState extends State<OnboardingAreaSelection>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final Animation<double> _workCardOpacity;
  late final Animation<Offset> _workCardSlide;
  late final Animation<double> _financeCardOpacity;
  late final Animation<Offset> _financeCardSlide;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: widget.reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 420),
    );

    _workCardOpacity = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.12, 0.72, curve: AppMotion.standard),
    );
    _workCardSlide = Tween<Offset>(
      begin: const Offset(0, 0.14),
      end: Offset.zero,
    ).animate(_workCardOpacity);

    _financeCardOpacity = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.28, 0.92, curve: AppMotion.standard),
    );
    _financeCardSlide = Tween<Offset>(
      begin: const Offset(0, 0.14),
      end: Offset.zero,
    ).animate(_financeCardOpacity);

    if (widget.reduceMotion) {
      _entranceController.value = 1;
    } else {
      _entranceController.forward();
    }
  }

  @override
  void didUpdateWidget(covariant OnboardingAreaSelection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion && _entranceController.value < 1) {
      _entranceController.value = 1;
    }
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PRIMEIROS PASSOS',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelMedium?.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Por onde você quer começar?',
            style: textTheme.displayLarge?.copyWith(
              color: colors.textPrimary,
              fontSize: 30,
              height: 1.14,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          Text(
            'Você configura uma área de cada vez.',
            style: textTheme.bodyLarge?.copyWith(
              color: colors.textSecondary,
              fontSize: 15.5,
              height: 1.42,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          FadeTransition(
            opacity: _workCardOpacity,
            child: SlideTransition(
              position: _workCardSlide,
              child: OnboardingAreaCard(
                title: 'Controle de trabalho',
                subtitle: 'Jornadas, corridas e ganhos',
                icon: AppIcons.car,
                accentColor: colors.accentInfo,
                softBackgroundColor: colors.accentInfoSoft,
                enabled: !widget.isNavigating,
                reduceMotion: widget.reduceMotion,
                onTap: () => widget.onAreaSelected(OnboardingArea.work),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FadeTransition(
            opacity: _financeCardOpacity,
            child: SlideTransition(
              position: _financeCardSlide,
              child: OnboardingAreaCard(
                title: 'Gestão financeira',
                subtitle: 'Contas, cartões e despesas',
                icon: AppIcons.wallet,
                accentColor: colors.positive,
                softBackgroundColor: colors.positiveSoft,
                enabled: !widget.isNavigating,
                reduceMotion: widget.reduceMotion,
                onTap: () => widget.onAreaSelected(OnboardingArea.finance),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          Center(
            child: Text(
              'Você pode configurar a outra área depois.',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: colors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
      ),
    );
  }
}
