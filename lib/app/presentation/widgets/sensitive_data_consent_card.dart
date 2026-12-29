import 'package:flutter/material.dart';

import '../../core/theme/app_color_tokens.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';

class SensitiveDataConsentCard extends StatelessWidget {
  const SensitiveDataConsentCard({
    super.key,
    required this.accepted,
    required this.onChanged,
  });

  final bool accepted;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Padding(
        padding: AppSpacing.cardInsets,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colors.surfaceMuted,
                    borderRadius: AppRadius.smAll,
                  ),
                  child: AppIcon(
                    AppIcons.privacyTip,
                    color: colors.textPrimary,
                    size: AppIconSize.lg,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Uso de dados e permissões do app',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Antes de criar sua conta, leia como o Direção '
                        'Financeira pode tratar dados sensíveis para entregar '
                        'as funções do aplicativo.',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md + 2),
            const _ConsentSection(
              icon: AppIcons.person,
              title: 'Conta e identificação',
              description:
                  'Nome, e-mail, senha de acesso, foto de perfil quando '
                  'informada, status da conta e dados de assinatura são usados '
                  'para autenticar você, manter sua sessão e liberar recursos '
                  'conforme seu plano.',
            ),
            const _ConsentSection(
              icon: AppIcons.wallet,
              title: 'Dados financeiros',
              description:
                  'Contas, cartões, limites, últimos dígitos, transações, '
                  'categorias, faturas, pagamentos, metas, custos, ganhos e '
                  'saldos são usados para organizar seu painel financeiro, '
                  'cálculos, relatórios e alertas.',
            ),
            const _ConsentSection(
              icon: AppIcons.route,
              title: 'Corridas, turnos e localização',
              description:
                  'Durante um turno ativo, o app pode usar localização precisa '
                  'ou aproximada, inclusive em segundo plano, para registrar '
                  'rota, distância, duração, pontos de trajeto, origem, '
                  'destino, valores e métricas operacionais. O rastreamento '
                  'começa ao iniciar o turno e para ao finalizar.',
            ),
            const _ConsentSection(
              icon: AppIcons.imageSearch,
              title: 'Imagens, prints e OCR',
              description:
                  'Quando você importa um print de corrida, o app acessa a '
                  'imagem escolhida e usa reconhecimento de texto para sugerir '
                  'dados como valor, data, passageiro, origem, destino, '
                  'forma de pagamento, distância e tempo.',
            ),
            const _ConsentSection(
              icon: AppIcons.videocam,
              title: 'Câmera, microfone e gravações',
              description:
                  'Se você ativar a gravação, o app pode usar câmera e '
                  'microfone em serviço em primeiro plano para capturar vídeo, '
                  'áudio opcional, duração, tamanho e caminho do arquivo. As '
                  'gravações ficam vinculadas ao histórico operacional do app.',
            ),
            const _ConsentSection(
              icon: AppIcons.accessibility,
              title: 'Acessibilidade, bolha e sobreposição',
              description:
                  'Recursos como semáforo de corridas, bolha flutuante e '
                  'leitura de telas de apps de corrida podem usar serviço de '
                  'acessibilidade e permissão de sobreposição para detectar '
                  'ofertas, exibir alertas e apoiar sua decisão durante o uso.',
            ),
            const _ConsentSection(
              icon: AppIcons.notifications,
              title: 'Notificações e execução em segundo plano',
              description:
                  'O app pode enviar notificações de ofertas, faturas, '
                  'gravações e serviços ativos, além de reiniciar recursos '
                  'necessários após atualização do app ou reinício do aparelho.',
            ),
            const _ConsentSection(
              icon: AppIcons.cloudSync,
              title: 'Armazenamento e sincronização',
              description:
                  'O app pode salvar dados localmente no aparelho, como sessão, '
                  'preferências, configurações e itens pendentes, e sincronizar '
                  'dados de conta, finanças, corridas, assinaturas e suporte '
                  'com os servidores configurados do aplicativo.',
            ),
            const SizedBox(height: AppSpacing.sm),
            const _ConsentNotice(
              text:
                  'As permissões sensíveis são solicitadas pelo sistema apenas '
                  'quando forem necessárias para uma função. Você pode negar ou '
                  'revogar permissões nas configurações do aparelho, mas alguns '
                  'recursos podem deixar de funcionar corretamente.',
            ),
            const SizedBox(height: AppSpacing.md),
            InkWell(
              borderRadius: AppRadius.smAll,
              onTap: () => onChanged(!accepted),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: accepted,
                        onChanged: (value) => onChanged(value ?? false),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm + 2),
                    Expanded(
                      child: Text(
                        'Li e concordo com o uso dos dados e permissões acima '
                        'para criar minha conta e usar os recursos do Direção '
                        'Financeira.',
                        style: textTheme.labelMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConsentSection extends StatelessWidget {
  const _ConsentSection({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon(icon, color: colors.textPrimary, size: AppIconSize.md),
          const SizedBox(width: AppSpacing.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.labelLarge),
                const SizedBox(height: AppSpacing.xxs),
                Text(description, style: textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConsentNotice extends StatelessWidget {
  const _ConsentNotice({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceMuted,
        borderRadius: AppRadius.smAll,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIcon(
              AppIcons.info,
              color: colors.textPrimary,
              size: AppIconSize.md,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(text, style: textTheme.bodySmall)),
          ],
        ),
      ),
    );
  }
}
