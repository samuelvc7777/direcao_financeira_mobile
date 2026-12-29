import 'package:direcao_financeira_mobile/app/presentation/widgets/scale_button.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_color_tokens.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../domain/entities/category_entity.dart';
import '../../widgets/adaptive_layout.dart';
import '../../widgets/app_loading_indicator.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_filled_button.dart';
import '../../widgets/custom_text_field.dart';
import 'categories_controller.dart';

class CategoriesView extends GetView<CategoriesController> {
  const CategoriesView({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: CustomAppBar(
        title: 'Categorias',
        subtitle: 'Entradas e saidas personalizadas',
        leadingIcon: AppIcons.category,
        actions: [
          IconButton(
            onPressed: () => _showCategoryForm(context),
            icon: AppIcon(AppIcons.add, color: colors.textPrimary),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCategoryForm(context),
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        elevation: 0,
        icon: AppIcon(AppIcons.add, color: colors.onPrimary),
        label: const Text('Categoria'),
      ),
      body: PageContent(
        child: Container(
          width: double.infinity,
          color: colors.background,
          child: Obx(() {
            if (controller.isLoading.value) {
              return AppLoadingScreen(
                label: 'Carregando categorias...',
                accentColor: colors.primary,
              );
            }

            final error = controller.errorMessage.value;
            if (error != null) {
              return _ErrorState(
                message: error,
                onRetry: controller.loadCategories,
              );
            }

            if (controller.activeCategories.isEmpty) {
              return _EmptyState(onCreate: () => _showCategoryForm(context));
            }

            return RefreshIndicator(
              color: colors.primary,
              onRefresh: controller.loadCategories,
              child: ListView(
                physics: const ClampingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  120,
                ),
                children: [
                  _SummaryCard(controller: controller),
                  const SizedBox(height: AppSpacing.xl),
                  _CategorySection(
                    title: 'Entradas',
                    subtitle: 'Categorias de ganhos e recebimentos',
                    categories: controller.incomeCategories,
                    emptyMessage: 'Nenhuma categoria de entrada ativa.',
                    controller: controller,
                    onTap: (category) =>
                        _showCategoryForm(context, category: category),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  _CategorySection(
                    title: 'Saidas',
                    subtitle: 'Categorias de custos e despesas',
                    categories: controller.expenseCategories,
                    emptyMessage: 'Nenhuma categoria de saida ativa.',
                    controller: controller,
                    onTap: (category) =>
                        _showCategoryForm(context, category: category),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }

  void _showCategoryForm(BuildContext context, {CategoryEntity? category}) {
    Get.bottomSheet(
      PageContent(
        maxWidth: 560,
        child: _CategoryFormSheet(category: category, controller: controller),
      ),
      isScrollControlled: true,
      backgroundColor: context.colors.transparent,
      barrierColor: context.colors.scrim,
    );
  }
}

class _CategoryFormSheet extends StatefulWidget {
  const _CategoryFormSheet({required this.category, required this.controller});

  final CategoryEntity? category;
  final CategoriesController controller;

  @override
  State<_CategoryFormSheet> createState() => _CategoryFormSheetState();
}

class _CategoryFormSheetState extends State<_CategoryFormSheet> {
  late final GlobalKey<FormState> _formKey;
  late final TextEditingController _nameController;
  late CategoryType _selectedType;
  late String _selectedColor;
  late String _selectedIcon;

  @override
  void initState() {
    super.initState();
    _formKey = GlobalKey<FormState>();
    _nameController = TextEditingController(text: widget.category?.name ?? '');
    _selectedType = widget.category?.type ?? CategoryType.expense;
    _selectedColor =
        widget.category?.color ?? widget.controller.colorOptions.first;
    _selectedIcon =
        widget.category?.icon ?? widget.controller.iconOptions.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadius.sheetTop,
          border: Border.all(color: colors.borderSubtle),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.xl,
              28,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 48,
                      height: 5,
                      decoration: BoxDecoration(
                        color: colors.borderSubtle,
                        borderRadius: AppRadius.pillAll,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  Text(
                    widget.category == null
                        ? 'Nova categoria'
                        : 'Editar categoria',
                    style: textTheme.headlineLarge?.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Configure os detalhes para organizar seus lancamentos.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  CustomTextField(
                    controller: _nameController,
                    label: 'Nome da Categoria',
                    hint: 'Ex.: Supermercado, Salario...',
                    icon: AppIcons.labelImportant,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Informe o nome da categoria.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    'Tipo de Movimentacao',
                    style: textTheme.titleSmall?.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      _TypeChip(
                        title: 'Entrada',
                        icon: AppIcons.arrowUp,
                        isSelected: _selectedType == CategoryType.income,
                        accentColor: colors.positive,
                        softColor: colors.positiveSoft,
                        onSoftColor: colors.onPositiveSoft,
                        onTap: () => setState(() {
                          _selectedType = CategoryType.income;
                        }),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      _TypeChip(
                        title: 'Saida',
                        icon: AppIcons.arrowDown,
                        isSelected: _selectedType == CategoryType.expense,
                        accentColor: colors.negative,
                        softColor: colors.negativeSoft,
                        onSoftColor: colors.onNegativeSoft,
                        onTap: () => setState(() {
                          _selectedType = CategoryType.expense;
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    'Identificacao Visual',
                    style: textTheme.titleSmall?.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Cor',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 54,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: widget.controller.colorOptions.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: AppSpacing.md),
                      itemBuilder: (context, index) {
                        final colorHex = widget.controller.colorOptions[index];
                        final isSelected = _selectedColor == colorHex;
                        final color = widget.controller.colorFromHex(colorHex);

                        return GestureDetector(
                          onTap: () =>
                              setState(() => _selectedColor = colorHex),
                          child: AnimatedContainer(
                            duration: AppMotion.normal,
                            curve: AppMotion.standard,
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected
                                    ? colors.borderStrong
                                    : colors.transparent,
                                width: isSelected ? 3 : 0,
                              ),
                            ),
                            child: isSelected
                                ? AppIcon(
                                    AppIcons.check,
                                    color: colors.contrastOn(color),
                                  )
                                : null,
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    'Icone',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.md,
                    children: widget.controller.iconOptions.map((iconCode) {
                      final isSelected = _selectedIcon == iconCode;
                      final accentColor = widget.controller.colorFromHex(
                        _selectedColor,
                      );

                      return GestureDetector(
                        onTap: () => setState(() => _selectedIcon = iconCode),
                        child: AnimatedContainer(
                          duration: AppMotion.normal,
                          curve: AppMotion.standard,
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? accentColor.withValues(alpha: 0.14)
                                : colors.surfaceSubtle,
                            borderRadius: AppRadius.lgAll,
                            border: Border.all(
                              color: isSelected
                                  ? accentColor
                                  : colors.borderSubtle,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: AppIcon(
                            widget.controller.iconForCode(iconCode),
                            color: isSelected
                                ? colors.textPrimary
                                : colors.textSecondary,
                            size: AppIconSize.lg,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: AppSpacing.xxxl),
                  Obx(() {
                    final isLoading = widget.controller.isSubmitting.value;

                    if (widget.category == null) {
                      return CustomFilledButton(
                        text: 'SALVAR CATEGORIA',
                        icon: AppIcons.add,
                        isLoading: isLoading,
                        onPressed: _handleSave,
                      );
                    }

                    final isActive = widget.category!.isActive;
                    final statusColor = isActive
                        ? colors.negative
                        : colors.positive;
                    final statusFill = isActive
                        ? colors.negativeSoft
                        : colors.positiveSoft;
                    final statusInk = isActive
                        ? colors.onNegativeSoft
                        : colors.onPositiveSoft;

                    return Row(
                      children: [
                        Expanded(
                          flex: 1,
                          child: ScaleButton(
                            onTap: isLoading
                                ? () {}
                                : () => widget.controller.toggleCategoryStatus(
                                    widget.category!,
                                  ),
                            child: Container(
                              height: 58,
                              decoration: BoxDecoration(
                                color: statusFill,
                                borderRadius: AppRadius.lgAll,
                                border: Border.all(
                                  color: statusColor.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Center(
                                child: AppIcon(
                                  isActive
                                      ? AppIcons.visibilityOff
                                      : AppIcons.visibility,
                                  color: statusInk,
                                  size: 26,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          flex: 3,
                          child: CustomFilledButton(
                            text: 'ATUALIZAR',
                            icon: AppIcons.check,
                            isLoading: isLoading,
                            onPressed: _handleSave,
                          ),
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (widget.category == null) {
      await widget.controller.createCategory(
        name: _nameController.text.trim(),
        type: _selectedType,
        color: _selectedColor,
        icon: _selectedIcon,
      );
    } else {
      await widget.controller.updateCategory(
        id: widget.category!.id,
        name: _nameController.text.trim(),
        type: _selectedType,
        color: _selectedColor,
        icon: _selectedIcon,
      );
    }
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({
    required this.title,
    required this.icon,
    required this.isSelected,
    required this.accentColor,
    required this.softColor,
    required this.onSoftColor,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final bool isSelected;
  final Color accentColor;
  final Color softColor;
  final Color onSoftColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isSelected ? softColor : colors.surfaceSubtle,
            borderRadius: AppRadius.lgAll,
            border: Border.all(
              color: isSelected ? accentColor : colors.borderSubtle,
            ),
          ),
          child: Column(
            children: [
              AppIcon(
                icon,
                color: isSelected ? onSoftColor : colors.textSecondary,
              ),
              const SizedBox(height: 6),
              Text(
                title,
                style: textTheme.titleSmall?.copyWith(
                  color: isSelected ? onSoftColor : colors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.controller});

  final CategoriesController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.warningSoft,
              borderRadius: AppRadius.lgAll,
            ),
            child: AppIcon(
              AppIcons.category,
              color: colors.onWarningSoft,
              size: AppIconSize.xl,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Categorias ativas',
                  style: textTheme.titleLarge?.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${controller.incomeCategories.length} entradas • ${controller.expenseCategories.length} saidas',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategorySection extends StatelessWidget {
  const _CategorySection({
    required this.title,
    required this.subtitle,
    required this.categories,
    required this.emptyMessage,
    required this.controller,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final List<CategoryEntity> categories;
  final String emptyMessage;
  final CategoriesController controller;
  final ValueChanged<CategoryEntity> onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: textTheme.labelMedium?.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: colors.borderSubtle),
          ),
          child: categories.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    emptyMessage,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                )
              : Column(
                  children: List.generate(
                    categories.length,
                    (index) => _CategoryTile(
                      category: categories[index],
                      controller: controller,
                      isLast: index == categories.length - 1,
                      onTap: () => onTap(categories[index]),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.controller,
    required this.onTap,
    required this.isLast,
  });

  final CategoryEntity category;
  final CategoriesController controller;
  final VoidCallback onTap;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final accentColor = controller.colorFromHex(category.color);
    final isActive = category.isActive;

    return InkWell(
      borderRadius: BorderRadius.vertical(
        top: Radius.zero,
        bottom: isLast ? const Radius.circular(AppRadius.lg) : Radius.zero,
      ),
      onTap: onTap,
      child: Opacity(
        opacity: isActive ? 1.0 : 0.4,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: accentColor,
                      borderRadius: AppRadius.lgAll,
                    ),
                    child: AppIcon(
                      controller.iconForCode(category.icon),
                      color: colors.contrastOn(accentColor),
                      size: AppIconSize.lg,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                category.name,
                                style: textTheme.titleSmall?.copyWith(
                                  color: colors.textPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (!isActive) ...[
                              const SizedBox(width: AppSpacing.sm),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: AppSpacing.xxs,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.surfaceMuted,
                                  borderRadius: AppRadius.xsAll,
                                ),
                                child: Text(
                                  'INATIVA',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: colors.textSecondary,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: accentColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              category.type.label,
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  AppIcon(
                    isActive ? AppIcons.edit : AppIcons.visibilityOff,
                    color: colors.textSecondary,
                  ),
                ],
              ),
              if (!isLast) ...[
                const SizedBox(height: AppSpacing.lg),
                Divider(color: colors.borderSubtle, height: 1),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(AppIcons.error, color: colors.warning, size: 44),
            const SizedBox(height: 14),
            Text(
              'Nao foi possivel carregar as categorias.',
              style: textTheme.headlineMedium?.copyWith(
                color: colors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
              style: textTheme.bodyMedium?.copyWith(
                color: colors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: 220,
              child: CustomFilledButton(
                text: 'TENTAR NOVAMENTE',
                onPressed: () => onRetry(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                color: colors.tealSoft,
                shape: BoxShape.circle,
              ),
              child: AppIcon(
                AppIcons.category,
                color: colors.onTealSoft,
                size: AppIconSize.xxl,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Nenhuma categoria ativa ainda.',
              style: textTheme.headlineMedium?.copyWith(
                color: colors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              'Crie categorias de entrada e saida para organizar melhor suas financas.',
              style: textTheme.bodyMedium?.copyWith(
                color: colors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              width: 240,
              child: CustomFilledButton(
                text: 'CRIAR PRIMEIRA CATEGORIA',
                onPressed: onCreate,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
