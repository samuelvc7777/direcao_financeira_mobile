import 'package:flutter/material.dart';

import '../../../../core/theme/app_icons.dart';
import '../../journey/widgets/journey_tour_mascot.dart';
import '../../journey/widgets/journey_tour_targets.dart';

enum FinanceStep {
  welcome,
  month,
  balance,
  accounts,
  cards,
  expenses,
  goals,
  recent,
  totals,
  add,
  example,
  finish,
}

class FinanceTourTargets {
  final month = GlobalKey();
  final balance = GlobalKey();
  final accounts = GlobalKey();
  final cards = GlobalKey();
  final expenses = GlobalKey();
  final goals = GlobalKey();
  final recent = GlobalKey();
  final totals = GlobalKey();
  final add = GlobalKey();
  final help = GlobalKey();

  List<JourneyTourStep> steps() {
    JourneyTourStep step(
      FinanceStep id,
      String badge,
      String title,
      String description,
      IconData icon,
      GlobalKey? target, {
      int tab = 0,
      JourneyMascotMood mood = JourneyMascotMood.explain,
    }) => JourneyTourStep(
      id: id,
      badge: badge,
      title: title,
      description: description,
      icon: icon,
      targetKey: target,
      tabIndex: tab,
      mascotMood: mood,
    );

    return [
      step(
        FinanceStep.welcome,
        'FINANÇAS',
        'Vamos cuidar do seu dinheiro?',
        'Eu sou a Capi! Vou mostrar onde acompanhar o saldo e registrar o que você ganha e gasta.',
        AppIcons.wallet,
        null,
        mood: JourneyMascotMood.welcome,
      ),
      step(
        FinanceStep.month,
        'PERÍODO',
        'Escolha o mês',
        'Use as setas para comparar os meses e conferir as entradas e saídas de cada período.',
        AppIcons.calendarMonth,
        month,
      ),
      step(
        FinanceStep.balance,
        'RESUMO',
        'Confira seu saldo',
        'Veja quanto entrou e quanto saiu. Toque no olho para esconder os valores quando estiver em público.',
        AppIcons.wallet,
        balance,
      ),
      step(
        FinanceStep.accounts,
        'CONTAS',
        'Onde fica seu dinheiro?',
        'Em Minhas contas, toque em Gerenciar para cadastrar uma conta e informar o saldo inicial.',
        AppIcons.bank,
        accounts,
        mood: JourneyMascotMood.action,
      ),
      step(
        FinanceStep.cards,
        'CARTÕES',
        'Acompanhe as faturas',
        'Cadastre seu cartão em Gerenciar. Alterne entre faturas abertas e fechadas para conferir o que precisa pagar.',
        AppIcons.creditCard,
        cards,
      ),
      step(
        FinanceStep.expenses,
        'GASTOS',
        'Para onde foi o dinheiro?',
        'O gráfico agrupa as saídas por categoria. Assim você vê quanto o combustível pesa no mês, por exemplo.',
        AppIcons.barChart,
        expenses,
      ),
      step(
        FinanceStep.goals,
        'METAS',
        'Planeje sua próxima conquista',
        'Em Gerenciar, crie uma meta para a manutenção do carro ou para uma reserva. Acompanhe o progresso aqui.',
        AppIcons.showChart,
        goals,
      ),
      step(
        FinanceStep.recent,
        'HISTÓRICO',
        'Confira os últimos lançamentos',
        'Ver todas abre a lista de transações. Vou te levar até lá agora.',
        AppIcons.receipt,
        recent,
      ),
      step(
        FinanceStep.totals,
        'TRANSAÇÕES',
        'Veja os totais do mês',
        'Compare Entradas e Saídas. Quando houver lançamentos, use os filtros para ver cada tipo separadamente.',
        AppIcons.transactions,
        totals,
        tab: 1,
      ),
      step(
        FinanceStep.add,
        'LANÇAMENTOS',
        'Use o botão +',
        'Escolha Nova entrada, Nova saída ou Compra no cartão. Preencha os dados e salve para registrar.',
        AppIcons.add,
        add,
        tab: 1,
        mood: JourneyMascotMood.action,
      ),
      step(
        FinanceStep.example,
        'EXEMPLO',
        'Quanto sobrou das corridas?',
        r'Recebeu R$ 150 e abasteceu R$ 40? Com uma entrada e uma saída, sobraram R$ 110. É só um exemplo, nada foi salvo.',
        AppIcons.wallet,
        add,
        tab: 1,
      ),
      step(
        FinanceStep.finish,
        'INÍCIO',
        'Agora é com você!',
        'Comece por Minhas contas e registre seu primeiro lançamento no + de Transações. Toque aqui no ponto de interrogação para rever o tour.',
        AppIcons.checkCircle,
        help,
        mood: JourneyMascotMood.celebrate,
      ),
    ];
  }
}

class FinanceTourScope extends InheritedWidget {
  const FinanceTourScope({
    super.key,
    required this.targets,
    required this.onReplay,
    required super.child,
  });

  final FinanceTourTargets targets;
  final VoidCallback onReplay;

  static FinanceTourScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FinanceTourScope>();

  @override
  bool updateShouldNotify(FinanceTourScope oldWidget) =>
      targets != oldWidget.targets;
}
