import 'package:flutter/material.dart';

import '../../../../core/theme/app_icons.dart';
import 'journey_tour_mascot.dart';

/// Chaves globais dos widgets reais da tela de Jornada destacados no tour guiado.
class JourneyTourTargets {
  final GlobalKey helpButton = GlobalKey(debugLabel: 'tour-help-button');
  final GlobalKey tabsBar = GlobalKey(debugLabel: 'tour-tabs-bar');
  final GlobalKey ridesTabButton = GlobalKey(
    debugLabel: 'tour-rides-tab-button',
  );
  final GlobalKey recordingsTabButton = GlobalKey(
    debugLabel: 'tour-recordings-tab-button',
  );
  final GlobalKey shiftHeader = GlobalKey(debugLabel: 'tour-shift-header');
  final GlobalKey startShiftButton = GlobalKey(
    debugLabel: 'tour-start-shift-button',
  );
  final GlobalKey manualShiftButton = GlobalKey(
    debugLabel: 'tour-manual-shift-button',
  );
  final GlobalKey activeShiftPanel = GlobalKey(
    debugLabel: 'tour-active-shift-panel',
  );
  final GlobalKey trafficLightToggle = GlobalKey(
    debugLabel: 'tour-traffic-light-toggle',
  );
  final GlobalKey assistantToggle = GlobalKey(
    debugLabel: 'tour-assistant-toggle',
  );
  final GlobalKey trafficLightSettingsButton = GlobalKey(
    debugLabel: 'tour-traffic-light-settings-button',
  );
  final GlobalKey costsSettingsButton = GlobalKey(
    debugLabel: 'tour-costs-settings-button',
  );
  final GlobalKey recordingToggle = GlobalKey(
    debugLabel: 'tour-recording-toggle',
  );
  final GlobalKey recentHistoryHeader = GlobalKey(
    debugLabel: 'tour-recent-history-header',
  );
  final GlobalKey ridesFiltersBar = GlobalKey(
    debugLabel: 'tour-rides-filters-bar',
  );
  final GlobalKey importRideFab = GlobalKey(debugLabel: 'tour-import-ride-fab');
  final GlobalKey recordingsFiltersBar = GlobalKey(
    debugLabel: 'tour-recordings-filters-bar',
  );
}

/// Expõe as chaves do tour para os subwidgets reais da tela de Jornada
/// sem alterar a assinatura de construtores nem dependências do controller.
class JourneyTourScope extends InheritedWidget {
  const JourneyTourScope({
    super.key,
    required this.targets,
    required super.child,
  });

  final JourneyTourTargets targets;

  static JourneyTourTargets? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<JourneyTourScope>()
        ?.targets;
  }

  @override
  bool updateShouldNotify(JourneyTourScope oldWidget) =>
      oldWidget.targets != targets;
}

enum JourneyTourStepId {
  welcome,
  tabs,
  shiftHeader,
  startShift,
  manualShift,
  trafficLight,
  assistant,
  trafficLightSettings,
  costsSettings,
  recording,
  recentHistory,
  ridesTab,
  importRide,
  recordingsTab,
  finish,
}

class JourneyTourStep {
  const JourneyTourStep({
    required this.id,
    required this.tabIndex,
    required this.badge,
    required this.title,
    required this.description,
    required this.icon,
    required this.mascotMood,
    this.targetKey,
    this.fallbackTargetKey,
    this.optional = false,
  });

  final Enum id;
  final int tabIndex;
  final String badge;
  final String title;
  final String description;
  final IconData icon;
  final JourneyMascotMood mascotMood;
  final GlobalKey? targetKey;
  final GlobalKey? fallbackTargetKey;

  /// Quando verdadeiro e nenhuma chave está montada no momento, o passo é pulado.
  final bool optional;
}

List<JourneyTourStep> buildJourneyTourSteps(JourneyTourTargets targets) {
  return [
    const JourneyTourStep(
      id: JourneyTourStepId.welcome,
      tabIndex: 0,
      badge: 'SEU GUIA DA JORNADA',
      title: 'Essa é a sua tela de trabalho',
      description:
          'Suas metas e custos já estão salvos! Agora vou te mostrar cada '
          'botão e aba real da Jornada para você entender como tudo funciona '
          'no seu dia a dia.',
      icon: AppIcons.route,
      mascotMood: JourneyMascotMood.welcome,
    ),
    JourneyTourStep(
      id: JourneyTourStepId.tabs,
      tabIndex: 0,
      badge: 'NAVEGAÇÃO',
      title: 'Três abas para organizar tudo',
      description:
          'Alterne entre Turnos (cronômetro, km e atalhos), Corridas '
          '(histórico e importação de prints) e Gravações (vídeos de '
          'segurança salvos durante o turno).',
      icon: AppIcons.layers,
      mascotMood: JourneyMascotMood.explain,
      targetKey: targets.tabsBar,
    ),
    JourneyTourStep(
      id: JourneyTourStepId.shiftHeader,
      tabIndex: 0,
      badge: 'TURNOS',
      title: 'Métricas e filtro de período',
      description:
          'O ícone de gráfico abre suas estatísticas detalhadas de turnos '
          '(tempo total, km rodados e combustível estimado). Ao lado, '
          'Filtrar permite ver hoje, semana, mês ou datas personalizadas.',
      icon: AppIcons.barChart,
      mascotMood: JourneyMascotMood.explain,
      targetKey: targets.shiftHeader,
    ),
    JourneyTourStep(
      id: JourneyTourStepId.startShift,
      tabIndex: 0,
      badge: 'CONTROLE DE TURNO',
      title: 'Iniciar turno com GPS',
      description:
          'Quando sair para trabalhar, toque aqui para iniciar seu turno real. '
          'O app registra tempo, distância pelo GPS e libera Pausar, Retomar '
          'e Parar enquanto o turno estiver ativo.',
      icon: AppIcons.playCircle,
      mascotMood: JourneyMascotMood.action,
      targetKey: targets.startShiftButton,
      fallbackTargetKey: targets.activeShiftPanel,
    ),
    JourneyTourStep(
      id: JourneyTourStepId.manualShift,
      tabIndex: 0,
      badge: 'CONTROLE DE TURNO',
      title: 'Adicionar turno manual',
      description:
          'Esqueceu de iniciar o cronômetro ou quer lançar um turno anterior? '
          'Use este botão para informar data, horário inicial e final e '
          'quilometragem manualmente.',
      icon: AppIcons.addCircle,
      mascotMood: JourneyMascotMood.explain,
      targetKey: targets.manualShiftButton,
      optional: true,
    ),
    JourneyTourStep(
      id: JourneyTourStepId.trafficLight,
      tabIndex: 0,
      badge: 'SEMÁFORO',
      title: 'Leitura automática de ofertas',
      description:
          'Com a Acessibilidade do Android ativa, o Semáforo lê ofertas nos '
          'apps selecionados (como Uber e 99) e mostra na hora se compensa '
          'em verde, amarelo ou vermelho com base em R\$/km e R\$/hora.',
      icon: AppIcons.traffic,
      mascotMood: JourneyMascotMood.explain,
      targetKey: targets.trafficLightToggle,
    ),
    JourneyTourStep(
      id: JourneyTourStepId.assistant,
      tabIndex: 0,
      badge: 'ATALHO RÁPIDO',
      title: 'Assistente flutuante',
      description:
          'Exibe uma bolha flutuante por cima de outros apps para você pausar '
          'turno, acessar atalhos rápidos ou voltar ao Direção Financeira sem '
          'procurar o ícone.',
      icon: AppIcons.spark,
      mascotMood: JourneyMascotMood.explain,
      targetKey: targets.assistantToggle,
    ),
    JourneyTourStep(
      id: JourneyTourStepId.trafficLightSettings,
      tabIndex: 0,
      badge: 'CONFIGURAÇÕES',
      title: 'Configurar semáforo',
      description:
          'Defina os valores mínimos de R\$/km e R\$/hora para cada cor '
          '(verde, amarelo e vermelho), escolha quais apps serão lidos e '
          'personalize o visual do aviso na tela.',
      icon: AppIcons.tune,
      mascotMood: JourneyMascotMood.explain,
      targetKey: targets.trafficLightSettingsButton,
    ),
    JourneyTourStep(
      id: JourneyTourStepId.costsSettings,
      tabIndex: 0,
      badge: 'CONFIGURAÇÕES',
      title: 'Configurar custos e ganhos',
      description:
          'Volte aqui sempre que o preço do combustível mudar ou quiser revisar '
          'sua meta diária, consumo do veículo, custos fixos e taxa da '
          'plataforma.',
      icon: AppIcons.fuel,
      mascotMood: JourneyMascotMood.explain,
      targetKey: targets.costsSettingsButton,
    ),
    JourneyTourStep(
      id: JourneyTourStepId.recording,
      tabIndex: 0,
      badge: 'SEGURANÇA',
      title: 'Gravação de segurança',
      description:
          'Quando quiser mais proteção em um turno, ative a gravação para '
          'registrar vídeo e áudio da tela. Ao encerrar, o arquivo fica salvo '
          'na aba Gravações.',
      icon: AppIcons.videocam,
      mascotMood: JourneyMascotMood.explain,
      targetKey: targets.recordingToggle,
    ),
    JourneyTourStep(
      id: JourneyTourStepId.recentHistory,
      tabIndex: 0,
      badge: 'HISTÓRICO',
      title: 'Seus turnos concluídos',
      description:
          'Todos os turnos encerrados aparecem nesta lista com duração, '
          'distância e combustível estimado. Toque em um turno para ver o '
          'mapa da rota percorrida ou excluir.',
      icon: AppIcons.workHistory,
      mascotMood: JourneyMascotMood.explain,
      targetKey: targets.recentHistoryHeader,
    ),
    JourneyTourStep(
      id: JourneyTourStepId.ridesTab,
      tabIndex: 1,
      badge: 'CORRIDAS',
      title: 'Histórico e filtros de corridas',
      description:
          'Na aba Corridas ficam suas viagens capturadas pelo Semáforo ou '
          'importadas. Filtre por status (Todos, Pendentes, Finalizados ou '
          'Cancelados), período e veja detalhes ou métricas no topo.',
      icon: AppIcons.car,
      mascotMood: JourneyMascotMood.explain,
      targetKey: targets.ridesFiltersBar,
    ),
    JourneyTourStep(
      id: JourneyTourStepId.importRide,
      tabIndex: 1,
      badge: 'IMPORTAÇÃO',
      title: 'Importar corrida por print',
      description:
          'Tirou print de uma corrida no app de transporte? Toque neste botão '
          'para enviar a imagem e o Direção Financeira extrai os dados '
          'automaticamente para o histórico.',
      icon: AppIcons.photoCameraBack,
      mascotMood: JourneyMascotMood.action,
      targetKey: targets.importRideFab,
    ),
    JourneyTourStep(
      id: JourneyTourStepId.recordingsTab,
      tabIndex: 2,
      badge: 'GRAVAÇÕES',
      title: 'Gravações de segurança',
      description:
          'Aqui ficam todos os vídeos gravados nos seus turnos, organizados '
          'por período e status (Todos, Gravando, Concluídas e Falhas). Você '
          'pode assistir ou excluir quando quiser.',
      icon: AppIcons.videoLibrary,
      mascotMood: JourneyMascotMood.explain,
      targetKey: targets.recordingsFiltersBar,
    ),
    JourneyTourStep(
      id: JourneyTourStepId.finish,
      tabIndex: 0,
      badge: 'TUDO PRONTO!',
      title: 'Você já conhece sua Jornada!',
      description:
          'Agora é só começar a trabalhar no seu ritmo. Sempre que quiser '
          'rever este passo a passo com o mascote, toque no ícone de ajuda (?) '
          'aqui no topo.',
      icon: AppIcons.checkCircle,
      mascotMood: JourneyMascotMood.celebrate,
      targetKey: targets.helpButton,
    ),
  ];
}
