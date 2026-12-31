import 'package:flutter/material.dart';
import '../journey/widgets/journey_tour_mascot.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../../../core/session/user_cache.dart';
import '../../../core/theme/app_color_tokens.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/costs_gains_settings_model.dart';
import '../../../domain/entities/onboarding_progress_entity.dart';
import '../../../domain/repositories/i_onboarding_repository.dart';
import '../../../routes/app_pages.dart';
import '../costs_gains_settings/costs_gains_draft.dart';
import '../costs_gains_settings/costs_gains_flow_coordinator.dart';

/// Tela inicial da trilha de trabalho: apresenta e abre o assistente real de
/// custos e ganhos. Ao concluir o cadastro, leva direto para a tela real de
/// Jornada com o tour guiado passo a passo.
class WorkOnboardingView extends StatefulWidget {
  const WorkOnboardingView({super.key});

  @override
  State<WorkOnboardingView> createState() => _WorkOnboardingViewState();
}

class _WorkOnboardingViewState extends State<WorkOnboardingView> {
  final repository = Get.find<IOnboardingRepository>();
  final storage = Get.find<GetStorage>();
  final userId = Get.find<UserCache>().getUser()?.id;

  late OnboardingProgressEntity progress;
  bool ready = false;
  CostsGainsDraft? draft;
  int step = 0;
  bool busy = false;
  String? error;
  Future<void> _writes = Future.value();

  WorkStage get stage => progress.pendingWorkStage ?? WorkStage.intro;
  String get keyName => 'work_setup_$userId';

  @override
  void initState() {
    super.initState();
    final id = userId;
    final current = id == null ? null : repository.getProgressSync(id);
    final pendingStage = current?.pendingWorkStage;

    if (current == null || current.userId != id || pendingStage == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Get.offAllNamed(id == null ? AppRoutes.login : AppRoutes.initial);
        }
      });
      return;
    }

    if (pendingStage == WorkStage.tour) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openJourneyTour();
      });
      return;
    }

    progress = current;
    ready = true;

    try {
      final saved = storage.read(keyName);
      if (saved is Map && saved['userId'] == id) {
        draft = CostsGainsDraft.fromEntity(
          CostsGainsSettingsModel.fromMap(Map<String, dynamic>.from(saved)),
        );
        step = saved['step'] as int? ?? 0;
      }
    } catch (_) {
      draft = null;
    }

    if (pendingStage == WorkStage.setup) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _run(_configure);
      });
    }
  }

  Future<void> _remember(int index, CostsGainsDraft value) {
    final write = _writes.then((_) => _writeDraft(index, value));
    _writes = write.catchError((Object _) {});
    return write;
  }

  Future<void> _writeDraft(int index, CostsGainsDraft value) async {
    step = index;
    draft = value;
    await storage.write(keyName, {
      ...CostsGainsSettingsModel.fromEntity(
        value.toEntity(userId: userId!),
      ).toMap(),
      'step': step,
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Não foi possível salvar ou carregar os dados. Tente de novo.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _save(OnboardingProgressEntity next) async {
    final result = await repository.saveProgress(next);
    progress = result.fold(
      (failure) => throw StateError(failure.message),
      (value) => value,
    );
  }

  Future<void> _configure() async {
    if (stage != WorkStage.setup) {
      await _save(WorkStage.setup.apply(progress));
    }
    if (!mounted) return;

    final result = await CostsGainsFlowCoordinator.openWizard(
      draft,
      returnResult: true,
      initialStep: step,
      allowOwnedVehicle: true,
      onChanged: (index, value) async {
        try {
          await _remember(index, value);
        } catch (_) {
          if (mounted) {
            setState(
              () =>
                  error = 'Não foi possível salvar o rascunho neste aparelho.',
            );
          }
        }
      },
    );

    if (!mounted || result == null) return;

    error = null;
    await _save(WorkStage.tour.apply(progress));
    await storage.remove(keyName);
    if (!mounted) return;
    _openJourneyTour();
  }

  void _openJourneyTour() {
    Get.offAllNamed(
      AppRoutes.initial,
      arguments: const {'initialIndex': 2, 'startJourneyTour': true},
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!ready) return const SizedBox.shrink();

    final colors = context.colors;
    final text = context.appTextTheme;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final isResuming = stage == WorkStage.setup;

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'CONTROLE DE TRABALHO',
                    style: text.labelLarge?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  LinearProgressIndicator(
                    value: isResuming ? 0.6 : 0.35,
                    borderRadius: AppRadius.pillAll,
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  TweenAnimationBuilder<double>(
                    duration: Duration(milliseconds: reduce ? 0 : 480),
                    curve: Curves.easeOutBack,
                    tween: Tween(begin: 0.75, end: 1),
                    builder: (context, scale, child) =>
                        Transform.scale(scale: scale, child: child),
                    child: Center(
                      child: JourneyTourMascot(
                        mood: JourneyMascotMood.explain,
                        clip: busy ? null : 'setup',
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    'Configure seus custos e ganhos',
                    style: text.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Defina sua meta de lucro, sua rotina, os custos do veículo, '
                    'o combustível e a taxa da plataforma. Assim que salvar, '
                    'vamos direto para a tela real de Jornada mostrar passo a '
                    'passo como cada recurso funciona.',
                    style: text.bodyLarge?.copyWith(
                      color: colors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  _PreviewChecklist(colors: colors, text: text),
                  const SizedBox(height: AppSpacing.xxl),
                  FilledButton.icon(
                    onPressed: busy ? null : () => _run(_configure),
                    icon: busy
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colors.onPrimary,
                            ),
                          )
                        : const AppIcon(AppIcons.arrowForward),
                    label: Text(
                      isResuming
                          ? 'Continuar configuração'
                          : 'Configurar custos e ganhos',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      error!,
                      style: text.bodyMedium?.copyWith(color: colors.negative),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PreviewChecklist extends StatelessWidget {
  const _PreviewChecklist({required this.colors, required this.text});

  final AppColorTokens colors;
  final TextTheme text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ChecklistItem(
            icon: AppIcons.flag,
            title: '1. Seus números reais',
            subtitle:
                'Meta diária, km rodados, consumo, custos fixos e taxa do app.',
            colors: colors,
            text: text,
          ),
          const SizedBox(height: AppSpacing.md),
          _ChecklistItem(
            icon: AppIcons.route,
            title: '2. Direto para a tela de Jornada',
            subtitle:
                'Sem simulação: você conhece os botões e abas reais do aplicativo.',
            colors: colors,
            text: text,
          ),
          const SizedBox(height: AppSpacing.md),
          _ChecklistItem(
            icon: AppIcons.help,
            title: '3. Explicação passo a passo',
            subtitle:
                'Turnos, Semáforo, Assistente, Gravações, Corridas e Importação de print.',
            colors: colors,
            text: text,
          ),
        ],
      ),
    );
  }
}

class _ChecklistItem extends StatelessWidget {
  const _ChecklistItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.colors,
    required this.text,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final AppColorTokens colors;
  final TextTheme text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadius.mdAll,
            border: Border.all(color: colors.borderSubtle),
          ),
          child: AppIcon(icon, size: 18, color: colors.primary),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: text.titleSmall?.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: text.bodySmall?.copyWith(
                  color: colors.textSecondary,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
