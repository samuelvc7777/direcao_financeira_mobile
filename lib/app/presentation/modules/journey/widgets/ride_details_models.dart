import 'package:flutter/material.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';

/// Modelo de dados visual para o status de uma corrida.
class RideStatusData {
  const RideStatusData({required this.label, required this.color});

  factory RideStatusData.from(String status, AppColorTokens colors) {
    switch (status) {
      case 'FINISHED':
        return RideStatusData(label: 'Finalizada', color: colors.positive);
      case 'CANCELED':
      case 'CANCELLED':
        return RideStatusData(label: 'Cancelada', color: colors.negative);
      case 'ACCEPTED':
        return RideStatusData(label: 'Aceita', color: colors.accentInfo);
      case 'IN_PROGRESS':
        return RideStatusData(label: 'Em viagem', color: colors.accentInfo);
      case 'AWAITING_PAYMENT':
        return RideStatusData(
          label: 'Confirmar valor',
          color: colors.warning,
        );
      case 'PENDING':
        return RideStatusData(label: 'Pendente', color: colors.warning);
      default:
        return RideStatusData(label: status, color: colors.accentInfo);
    }
  }

  final String label;
  final Color color;
}

/// Modelo de dados para um tile de metrica.
class RideMetricData {
  const RideMetricData({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
}

/// Opcao visual de forma de pagamento usada na finalizacao da corrida.
class RidePaymentOption {
  const RidePaymentOption({
    required this.code,
    required this.label,
    required this.icon,
  });

  final String code;
  final String label;
  final IconData icon;

  static const creditOrDebitCard = RidePaymentOption(
    code: 'CARD',
    label: 'Cartao credito e debito',
    icon: AppIcons.creditCard,
  );

  static const cash = RidePaymentOption(
    code: 'CASH',
    label: 'Dinheiro',
    icon: AppIcons.payments,
  );

  static const pix = RidePaymentOption(
    code: 'PIX',
    label: 'Pix',
    icon: AppIcons.pix,
  );

  static const voucher = RidePaymentOption(
    code: 'VOUCHER',
    label: 'Voucher',
    icon: AppIcons.ticket,
  );

  static const all = <RidePaymentOption>[creditOrDebitCard, cash, pix, voucher];
}

/// Formata um valor em centavos para string monetaria BRL.
String formatRideCurrency(int cents) {
  final value = cents / 100;
  return 'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';
}
