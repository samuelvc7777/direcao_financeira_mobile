import 'package:currency_text_input_formatter/currency_text_input_formatter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/goal_entity.dart';
import '../goals_controller.dart';

class GoalFormSheet extends StatefulWidget {
  const GoalFormSheet({super.key, this.goal});

  final GoalEntity? goal;

  @override
  State<GoalFormSheet> createState() => _GoalFormSheetState();
}

class _GoalFormSheetState extends State<GoalFormSheet>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _targetController;
  late final TextEditingController _currentController;
  late final CurrencyTextInputFormatter _currencyFormatter;
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy', 'pt_BR');
  DateTime? _targetDate;

  GoalsController get _controller => Get.find<GoalsController>();
  bool get _isEditing => widget.goal != null;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: AppMotion.sheet,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: AppMotion.standard,
    );
    _animationController.forward();

    _currencyFormatter = CurrencyTextInputFormatter.currency(
      locale: 'pt_BR',
      symbol: 'R\$',
      decimalDigits: 2,
    );
    _nameController = TextEditingController(text: widget.goal?.name ?? '');
    _descriptionController = TextEditingController(
      text: widget.goal?.description ?? '',
    );
    _targetController = TextEditingController(
      text: _formatInitial(widget.goal?.targetAmountCents),
    );
    _currentController = TextEditingController(
      text: _formatInitial(widget.goal?.currentAmountCents),
    );
    _targetDate = widget.goal?.targetDate;

    _nameController.addListener(_refreshPreview);
    _targetController.addListener(_refreshPreview);
    _currentController.addListener(_refreshPreview);
  }

  @override
  void dispose() {
    _animationController.dispose();
    _nameController
      ..removeListener(_refreshPreview)
      ..dispose();
    _descriptionController.dispose();
    _targetController
      ..removeListener(_refreshPreview)
      ..dispose();
    _currentController
      ..removeListener(_refreshPreview)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final viewInsets = MediaQuery.viewInsetsOf(context);

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: AppRadius.sheetTop,
              border: Border.all(color: colors.borderSubtle),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _SheetHeader(
                    isEditing: _isEditing,
                    onClose: () => Get.back<void>(),
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(
                        22,
                        AppSpacing.xxs,
                        22,
                        AppSpacing.xxl,
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _GoalPreviewCard(
                              name: _nameController.text,
                              currentAmountCents: _parseCents(
                                _currentController.text,
                              ),
                              targetAmountCents: _parseCents(
                                _targetController.text,
                              ),
                              targetDate: _targetDate,
                            ),
                            const SizedBox(height: AppSpacing.xxl),
                            _FieldGroup(
                              icon: AppIcons.flag,
                              title: 'Detalhes da meta',
                              children: [
                                _StyledGoalField(
                                  controller: _nameController,
                                  label: 'Nome da meta',
                                  hint: 'Ex.: Reserva do carro',
                                  icon: AppIcons.labelImportant,
                                  textInputAction: TextInputAction.next,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  validator: (value) {
                                    if ((value ?? '').trim().isEmpty) {
                                      return 'Informe o nome da meta.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),
                                _StyledGoalField(
                                  controller: _descriptionController,
                                  label: 'Descricao',
                                  hint: 'Opcional',
                                  icon: AppIcons.notes,
                                  maxLines: 2,
                                  textInputAction: TextInputAction.next,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xxl),
                            _FieldGroup(
                              icon: AppIcons.savings,
                              title: 'Valores',
                              children: [
                                _StyledGoalField(
                                  controller: _targetController,
                                  label: 'Valor objetivo',
                                  hint: 'R\$ 0,00',
                                  icon: AppIcons.trackChanges,
                                  keyboardType: TextInputType.number,
                                  textAlign: TextAlign.right,
                                  inputFormatters: [_currencyFormatter],
                                  textInputAction: TextInputAction.next,
                                  validator: (value) {
                                    if (_parseCents(value) <= 0) {
                                      return 'Informe um objetivo maior que zero.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),
                                _StyledGoalField(
                                  controller: _currentController,
                                  label: 'Valor atual',
                                  hint: 'R\$ 0,00',
                                  icon: AppIcons.wallet,
                                  keyboardType: TextInputType.number,
                                  textAlign: TextAlign.right,
                                  inputFormatters: [_currencyFormatter],
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) => _submit(),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xxl),
                            _FieldGroup(
                              icon: AppIcons.eventAvailable,
                              title: 'Prazo',
                              children: [
                                _TargetDateSelector(
                                  date: _targetDate,
                                  formatter: _dateFormat,
                                  onTap: _pickTargetDate,
                                ),
                                if (_targetDate == null) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  Text(
                                    'Informe uma data limite para a meta.',
                                    style: context.appTextTheme.labelMedium
                                        ?.copyWith(
                                          color: colors.negative,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 28),
                            Obx(
                              () => _PrimaryButton(
                                label: _isEditing
                                    ? 'Salvar meta'
                                    : 'Criar meta',
                                icon: _isEditing
                                    ? AppIcons.check
                                    : AppIcons.add,
                                isLoading: _controller.isSubmitting.value,
                                onPressed: _submit,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (_targetDate == null) {
      setState(() {});
      return;
    }

    final success = _isEditing
        ? await _controller.updateGoal(
            id: widget.goal!.id,
            name: _nameController.text,
            description: _descriptionController.text,
            targetAmountCents: _parseCents(_targetController.text),
            currentAmountCents: _parseCents(_currentController.text),
            targetDate: _targetDate,
          )
        : await _controller.createGoal(
            name: _nameController.text,
            description: _descriptionController.text,
            targetAmountCents: _parseCents(_targetController.text),
            currentAmountCents: _parseCents(_currentController.text),
            targetDate: _targetDate,
          );

    if (success && mounted) {
      Navigator.of(context).pop();
    }
  }

  void _refreshPreview() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _pickTargetDate() async {
    final now = DateTime.now();
    final initialDate = _targetDate ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate.isBefore(now) ? now : initialDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 20),
      helpText: 'Data limite da meta',
      cancelText: 'Cancelar',
      confirmText: 'Selecionar',
      builder: (context, child) {
        final pickerColors = context.colors;
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: pickerColors.warning,
              onPrimary: pickerColors.onWarning,
              secondary: pickerColors.warning,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() => _targetDate = picked);
    }
  }

  String _formatInitial(int? cents) {
    if (cents == null) {
      return '';
    }

    final formatter = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    return formatter.format(cents / 100);
  }

  int _parseCents(String? value) {
    final onlyDigits = (value ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (onlyDigits.isEmpty) {
      return 0;
    }

    return int.tryParse(onlyDigits) ?? 0;
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.isEditing, required this.onClose});

  final bool isEditing;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, AppSpacing.md, 14, 18),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: colors.borderSubtle,
              borderRadius: AppRadius.pillAll,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.warningSoft,
                  borderRadius: AppRadius.lgAll,
                ),
                child: AppIcon(
                  AppIcons.flag,
                  color: colors.onWarningSoft,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEditing ? 'Editar meta' : 'Nova meta',
                      style: textTheme.headlineMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      'Acompanhe objetivo e progresso real',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Fechar',
                onPressed: onClose,
                icon: AppIcon(AppIcons.close, color: colors.textPrimary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GoalPreviewCard extends StatelessWidget {
  _GoalPreviewCard({
    required this.name,
    required this.currentAmountCents,
    required this.targetAmountCents,
    required this.targetDate,
  });

  final String name;
  final int currentAmountCents;
  final int targetAmountCents;
  final DateTime? targetDate;
  final NumberFormat _currency = NumberFormat.simpleCurrency(locale: 'pt_BR');
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy', 'pt_BR');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final progress = targetAmountCents <= 0
        ? 0.0
        : (currentAmountCents / targetAmountCents).clamp(0.0, 1.0);
    final percent = progress * 100;
    final resolvedName = name.trim().isEmpty ? 'Sua proxima meta' : name.trim();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.warningSoft,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.warning.withValues(alpha: 0.24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  resolvedName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleLarge?.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: colors.warning.withValues(alpha: 0.16),
                  borderRadius: AppRadius.pillAll,
                ),
                child: Text(
                  '${percent.toStringAsFixed(0)}%',
                  style: textTheme.labelMedium?.copyWith(
                    color: colors.onWarningSoft,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: AppRadius.pillAll,
            child: LinearProgressIndicator(
              minHeight: 8,
              value: progress,
              backgroundColor: colors.borderSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(colors.warning),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            '${_currency.format(currentAmountCents / 100)} de ${_currency.format(targetAmountCents / 100)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelMedium?.copyWith(
              color: colors.textSecondary,
              fontSize: 13,
            ),
          ),
          if (targetDate != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                AppIcon(
                  AppIcons.eventAvailable,
                  color: colors.textTertiary,
                  size: AppIconSize.sm,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Limite: ${_dateFormat.format(targetDate!)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelMedium?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TargetDateSelector extends StatelessWidget {
  const _TargetDateSelector({
    required this.date,
    required this.formatter,
    required this.onTap,
  });

  final DateTime? date;
  final DateFormat formatter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final hasDate = date != null;

    return Material(
      color: colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.lgAll,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: 15,
          ),
          decoration: BoxDecoration(
            color: colors.surfaceSubtle,
            borderRadius: AppRadius.lgAll,
            border: Border.all(
              color: hasDate
                  ? colors.warning.withValues(alpha: 0.5)
                  : colors.negative.withValues(alpha: 0.5),
            ),
          ),
          child: Row(
            children: [
              AppIcon(
                AppIcons.calendarMonth,
                color: hasDate ? colors.onWarningSoft : colors.negative,
                size: AppIconSize.md,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Data limite',
                      style: textTheme.labelMedium?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      hasDate ? formatter.format(date!) : 'Selecionar prazo',
                      style: textTheme.titleSmall?.copyWith(
                        color: colors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              AppIcon(AppIcons.chevronRight, color: colors.textTertiary),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldGroup extends StatelessWidget {
  const _FieldGroup({
    required this.icon,
    required this.title,
    required this.children,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AppIcon(icon, color: colors.onWarningSoft, size: 18),
            const SizedBox(width: AppSpacing.sm),
            Text(
              title,
              style: context.appTextTheme.labelMedium?.copyWith(
                color: colors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ...children,
      ],
    );
  }
}

class _StyledGoalField extends StatelessWidget {
  const _StyledGoalField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.keyboardType,
    this.textAlign = TextAlign.start,
    this.inputFormatters,
    this.validator,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.maxLines = 1,
    this.onFieldSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;
  final TextAlign textAlign;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final int maxLines;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textAlign: textAlign,
      inputFormatters: inputFormatters,
      validator: validator,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      maxLines: maxLines,
      onFieldSubmitted: onFieldSubmitted,
      style: textTheme.titleSmall?.copyWith(
        color: colors.textPrimary,
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: AppIcon(
          icon,
          color: colors.onWarningSoft,
          size: AppIconSize.md,
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: colors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: colors.textTertiary,
        ),
        filled: true,
        fillColor: colors.surfaceSubtle,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.lgAll,
          borderSide: BorderSide(color: colors.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.lgAll,
          borderSide: BorderSide(color: colors.warning, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.lgAll,
          borderSide: BorderSide(color: colors.negative),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadius.lgAll,
          borderSide: BorderSide(color: colors.negative, width: 1.8),
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.label,
    required this.icon,
    required this.isLoading,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool isLoading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.warning,
          foregroundColor: colors.onWarning,
          disabledBackgroundColor: colors.warning.withValues(alpha: 0.4),
          elevation: 0,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
        ),
        child: isLoading
            ? SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: colors.onWarning,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AppIcon(icon, size: AppIconSize.md, color: colors.onWarning),
                  const SizedBox(width: 10),
                  Text(
                    label,
                    style: context.appTextTheme.titleMedium?.copyWith(
                      color: colors.onWarning,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
