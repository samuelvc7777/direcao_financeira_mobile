part of 'operational_metrics_section.dart';

class _RideAnalysisSection extends StatefulWidget {
  const _RideAnalysisSection();

  @override
  State<_RideAnalysisSection> createState() => _RideAnalysisSectionState();
}

class _RideAnalysisSectionState extends State<_RideAnalysisSection>
    with TickerProviderStateMixin {
  JourneyController get controller => Get.find<JourneyController>();

  final Map<String, bool> _sectionExpanded = {
    'desempenho': false,
    'ganhos': false,
    'custos': false,
    'lucro': false,
  };

  late final Map<String, AnimationController> _sectionArrow;
  late final Map<String, Animation<double>> _sectionTurn;

  @override
  void initState() {
    super.initState();
    _sectionArrow = {
      for (final key in _sectionExpanded.keys)
        key: AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 250),
          value: (_sectionExpanded[key] ?? false) ? 1.0 : 0.0,
        ),
    };
    _sectionTurn = {
      for (final entry in _sectionArrow.entries)
        entry.key: Tween<double>(begin: 0.0, end: 0.5).animate(
          CurvedAnimation(parent: entry.value, curve: Curves.easeInOut),
        ),
    };
  }

  @override
  void dispose() {
    for (final controller in _sectionArrow.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _toggleSection(String key) {
    setState(() {
      _sectionExpanded[key] = !(_sectionExpanded[key] ?? true);
      if (_sectionExpanded[key]!) {
        _sectionArrow[key]!.forward();
      } else {
        _sectionArrow[key]!.reverse();
      }
    });
  }

  String _fmt(double v) {
    final formatter = NumberFormat.currency(
      locale: 'pt_BR',
      symbol: 'R\$ ',
      decimalDigits: 2,
    );
    return formatter.format(v);
  }

  String _fmtOptional(double? value) => value == null ? '--' : _fmt(value);

  String _fmtHours(double hours) {
    final totalMin = (hours * 60).floor().clamp(0, 999999);
    final h = totalMin ~/ 60;
    final m = totalMin % 60;
    return '$h:${m.toString().padLeft(2, '0')}';
  }

  Widget _buildInsuficienteAviso({
    required bool semHoras,
    required bool semKm,
  }) {
    final colors = context.colors;
    final partes = <String>[];
    if (semKm) partes.add('km < 1 km');
    if (semHoras) partes.add('corridas < 1 min');
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          AppIcon(AppIcons.info, size: 13, color: colors.textTertiary),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              'Médias por ${partes.join(' e ')} — amostra pequena, valores estimados',
              style: context.appTextTheme.bodySmall?.copyWith(
                color: colors.textSecondary,
                fontSize: 10,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({
    required String sectionKey,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required Color softColor,
  }) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final isExpanded = _sectionExpanded[sectionKey] ?? true;
    final effectiveSubtitle = switch (sectionKey) {
      'desempenho' =>
        'Mostra corridas do periodo, horas online e km dos turnos',
      'ganhos' =>
        'Divide o bruto das corridas por viagem, hora online e km rodado',
      'custos' => 'Soma combustivel pelos km rodados e taxa da plataforma',
      'lucro' => 'Bruto das corridas menos combustivel e taxa da plataforma',
      _ => subtitle,
    };
    return GestureDetector(
      onTap: () => _toggleSection(sectionKey),
      behavior: HitTestBehavior.opaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: softColor,
                  borderRadius: AppRadius.smAll,
                ),
                child: AppIcon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(
                    color: colors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              RotationTransition(
                turns: _sectionTurn[sectionKey]!,
                child: AppIcon(
                  AppIcons.keyboardArrowDown,
                  color: colors.textSecondary,
                  size: 22,
                ),
              ),
            ],
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.only(left: 46, top: 2),
              child: Text(
                effectiveSubtitle,
                style: textTheme.bodySmall?.copyWith(
                  color: colors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ),
            crossFadeState: isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: AppMotion.normal,
          ),
        ],
      ),
    );
  }

  Widget _buildSemCorridasAviso() {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              borderRadius: AppRadius.smAll,
            ),
            child: AppIcon(
              AppIcons.timerOff,
              size: 20,
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nenhuma corrida com dados suficientes neste período',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'As médias desta seção precisam de corridas no período e usam as horas/km dos turnos para calcular desempenho.',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                    height: 1.4,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTurnoInativoAviso() {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              borderRadius: AppRadius.smAll,
            ),
            child: AppIcon(
              AppIcons.playCircle,
              size: 20,
              color: colors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nenhum turno neste periodo',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Esta secao usa as corridas do periodo junto com as horas e km dos turnos finalizados ou do turno ativo. Inicie um turno para acompanhar a analise em tempo real.',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                    height: 1.4,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      padding: EdgeInsets.all(Responsive.sp(context, 10).clamp(6.0, 12.0)),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final iconSize = (constraints.maxWidth * 0.28).clamp(16.0, 24.0);
          final valueSize = (constraints.maxWidth * 0.22).clamp(11.0, 18.0);
          final labelSize = (constraints.maxWidth * 0.14).clamp(8.5, 12.0);
          final gapLarge = (constraints.maxHeight * 0.08).clamp(3.0, 8.0);
          final gapSmall = (constraints.maxHeight * 0.04).clamp(2.0, 4.0);
          final isLoading = controller.isPeriodDataLoading.value;

          return MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.0)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                AppIcon(icon, color: color, size: iconSize),
                SizedBox(height: gapLarge),
                if (isLoading)
                  FilteredDataLoadingLine(
                    width: constraints.maxWidth * 0.62,
                    height: valueSize,
                    alignment: Alignment.center,
                  )
                else
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        value,
                        style: textTheme.titleMedium?.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: valueSize,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                      ),
                    ),
                  ),
                SizedBox(height: gapSmall),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                        fontSize: labelSize,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Obx(() {
      final analysis = controller.rideAnalysisData;
      final turnoInativo = !controller.isRideAnalysisAvailable;
      final semDados = !analysis.hasRides;
      final semHoras = !analysis.hasHours;
      final semKm = !analysis.hasKm;

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 2, bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Análise por corrida',
                    style: textTheme.titleMedium?.copyWith(
                      color: colors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Médias das corridas usando horas e km dos turnos',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            if (turnoInativo) ...[
              _buildTurnoInativoAviso(),
              const SizedBox(height: 24),
            ] else if (semDados) ...[
              _buildSemCorridasAviso(),
              const SizedBox(height: 24),
            ] else ...[
              _buildSectionHeader(
                sectionKey: 'desempenho',
                icon: AppIcons.speed,
                title: 'Desempenho',
                subtitle:
                    'Viagens realizadas, duração total e km somados das corridas',
                color: colors.primary,
                softColor: colors.surfaceMuted,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 1.0,
                      child: _buildMetricCard(
                        icon: AppIcons.car,
                        label: 'Viagens',
                        value: semDados ? '--' : analysis.totalRides.toString(),
                        color: colors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 1.0,
                      child: _buildMetricCard(
                        icon: AppIcons.schedule,
                        label: 'Horas',
                        value: semDados ? '--' : _fmtHours(analysis.totalHours),
                        color: colors.teal,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 1.0,
                      child: _buildMetricCard(
                        icon: AppIcons.route,
                        label: 'KM',
                        value: semDados
                            ? '--'
                            : analysis.totalKm.toStringAsFixed(0),
                        color: colors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _buildSectionHeader(
                sectionKey: 'ganhos',
                icon: AppIcons.trendingUp,
                title: 'Ganhos',
                subtitle:
                    'Valor bruto recebido pelas corridas — médias por viagem, hora e km',
                color: colors.primary,
                softColor: colors.surfaceMuted,
              ),
              const SizedBox(height: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: AspectRatio(
                          aspectRatio: 1.0,
                          child: _buildMetricCard(
                            icon: AppIcons.car,
                            label: 'por viagem',
                            value: semDados
                                ? '--'
                                : _fmtOptional(analysis.grossPerRide),
                            color: colors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AspectRatio(
                          aspectRatio: 1.0,
                          child: _buildMetricCard(
                            icon: AppIcons.schedule,
                            label: 'por hora',
                            value: (semDados || semHoras)
                                ? '--'
                                : _fmtOptional(analysis.grossPerHour),
                            color: colors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AspectRatio(
                          aspectRatio: 1.0,
                          child: _buildMetricCard(
                            icon: AppIcons.speed,
                            label: 'por km',
                            value: (semDados || semKm)
                                ? '--'
                                : _fmtOptional(analysis.grossPerKm),
                            color: colors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (!semDados && (semHoras || semKm))
                    _buildInsuficienteAviso(semHoras: semHoras, semKm: semKm),
                ],
              ),
              const SizedBox(height: 20),
              _buildSectionHeader(
                sectionKey: 'custos',
                icon: AppIcons.fuel,
                title: 'Custos das corridas',
                subtitle:
                    'Custos variáveis das corridas com combustível e taxa da plataforma',
                color: colors.onNegativeSoft,
                softColor: colors.negativeSoft,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 1.0,
                      child: _buildMetricCard(
                        icon: AppIcons.fuel,
                        label: 'por viagem',
                        value: semDados
                            ? '--'
                            : _fmtOptional(analysis.costsPerRide),
                        color: colors.negative,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 1.0,
                      child: _buildMetricCard(
                        icon: AppIcons.schedule,
                        label: 'por hora',
                        value: (semDados || semHoras)
                            ? '--'
                            : _fmtOptional(analysis.costsPerHour),
                        color: colors.negative,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 1.0,
                      child: _buildMetricCard(
                        icon: AppIcons.speed,
                        label: 'por km',
                        value: (semDados || semKm)
                            ? '--'
                            : _fmtOptional(analysis.costsPerKm),
                        color: colors.negative,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _buildSectionHeader(
                sectionKey: 'lucro',
                icon: AppIcons.savings,
                title: 'Lucro das corridas',
                subtitle:
                    'Ganho bruto menos os custos variáveis de combustível e taxa da plataforma',
                color: colors.onPositiveSoft,
                softColor: colors.positiveSoft,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 1.0,
                      child: _buildMetricCard(
                        icon: AppIcons.trophy,
                        label: 'por viagem',
                        value: semDados
                            ? '--'
                            : _fmtOptional(analysis.profitPerRide),
                        color: colors.positive,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 1.0,
                      child: _buildMetricCard(
                        icon: AppIcons.schedule,
                        label: 'por hora',
                        value: (semDados || semHoras)
                            ? '--'
                            : _fmtOptional(analysis.profitPerHour),
                        color: colors.positive,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 1.0,
                      child: _buildMetricCard(
                        icon: AppIcons.speed,
                        label: 'por km',
                        value: (semDados || semKm)
                            ? '--'
                            : _fmtOptional(analysis.profitPerKm),
                        color: colors.positive,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ],
        ),
      );
    });
  }
}
