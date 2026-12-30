# Primeiros passos do Direção Financeira

Levantamento do cliente Flutter e proposta de experiência. A classificação abaixo é uma decisão sugerida de produto. As dependências observadas estão indicadas separadamente. [Abrir a prévia local](previa-boas-vindas.html).

## Abertura

Três cenas de 5,2 segundos. O cliente acompanha uma corrida de R$ 32, vê o custo de R$ 8 de combustível e descobre que restaram R$ 24 antes de outros custos. O traçado do percurso se transforma em gráfico ilustrativo. A escolha da primeira área espera uma ação do cliente. Pular leva à escolha e mantém os requisitos de configuração.

Em Flutter, usar o tema e a tipografia do app, AnimationController para a sequência, CustomPainter para o traçado e textos acessíveis para números e títulos. Com movimento reduzido, exibir cenas estáticas com avanço manual. Pausar em segundo plano, permitir rever pela Ajuda e usar o primeiro nome apenas quando disponível. O HTML é um estudo de movimento, com nome e valores fictícios.

## O que libera cada área

| Recurso | Dependência observada | Proposta |
|---|---|---|
| Cadastro, login e retomada | Os três chegam a /initial. O cadastro prepara categorias padrão. | Identificar novas contas explicitamente. Preservar contas antigas e retomar progresso por usuário. |
| Jornada e controles de turno | O início real verifica se o rastreamento está pronto. | Exigir a prática de iniciar, pausar, retomar e encerrar um turno fictício. Solicitar localização somente ao iniciar o turno real. |
| Corridas e resultados | Há detalhes, métricas por turno, histórico e rota. | Na prática, mostrar uma oferta de exemplo, registrar uma corrida e conferir o resumo. Liberar Trabalho ao concluir. |
| Leitura da tela e semáforo | Ativação pelo serviço de acessibilidade do Android. Existem ajustes de apresentação do semáforo. | Demonstrar o reconhecimento durante a prática. Oferecer ativação e verificar o estado ao retornar. Manter a opção manual se a permissão faltar. |
| Importação por foto e gravação | Recursos separados. A importação pela aba de jornada verifica acesso premium. | Ensinar na primeira utilização. Não exigir imagem, gravação ou assinatura para avançar na demonstração. |
| Custos, consumo e ganhos | Já existe assistente para objetivo, jornada, quilometragem, veículo, combustível e plataforma. | Oferecer o assistente após a prática. Identificar estimativas que dependem da configuração. Não apresentar valores fictícios como resultado real. |
| Contas e carteira | O formulário comum de movimentação exige uma conta selecionada. | Permitir criar ou selecionar conta ou carteira dentro do guia, inclusive com saldo zero. Evitar criação duplicada ao retomar. |
| Receitas, despesas e categorias | A conta é usada na movimentação. Há gestão própria de categorias. | Exigir uma simulação de lançamento e conferência do saldo. Com conta real e prática concluída, liberar Finanças. |
| Cartões e faturas | Cartões possuem fluxo próprio. O pagamento usa conta de origem. | Mostrar crédito, fechamento e pagamento total ou parcial em exemplo opcional. Não exigir cartão real. |
| Metas, personalização e ajuda | Existem rotas próprias para metas, ajustes, ajuda, indicações e assinatura. | Metas e personalização opcionais. Manter ajuda, suporte, perfil, assinatura e saída acessíveis desde o início. |

## Progresso e bloqueios

- Quatro marcos de 25% em qualquer ordem entre áreas. Trabalho inclui registrar a corrida de exemplo e encerrar o turno simulado. Finanças inclui preparar a conta e concluir o lançamento simulado. Cada área libera com os dois marcos próprios. A escolha inicial não altera o denominador.
- Com uma área completa, abrir nela e mostrar a outra com cadeado e ação para configurar. O cartão de progresso pode ser recolhido. Recomendações opcionais ficam fora do percentual.
- Permitir trocar de área sem perder etapas. Ao interromper uma simulação, salvar apenas o ponto de retomada. Nunca disparar GPS, captura, gravação, sincronização de turno ou lançamento real durante exemplos.
- Verificar abas, atalhos, rotas diretas, Ajustes e bolha flutuante. O guia precisa abrir o cadastro de conta mesmo com Finanças bloqueada. Manter regras de assinatura independentes do progresso.
- Concluir um guia não garante permissão permanente. Revalidar permissões na ação real. Se a última conta for excluída, orientar a criação ao lançar, sem repetir a apresentação.

## Verificações antes de implementar

1. Testar um ciclo real de jornada sem conta financeira em ambiente de teste. No código móvel inspecionado não apareceu exigência bancária direta no início ou encerramento. Confirmar sincronização no servidor antes de prometer transferência automática de ganhos.
2. Validar conta nova, conta antiga sem registro de progresso, reinstalação, troca de usuário e retomada sem rede. Ausência de progresso isoladamente não identifica conta nova.
3. Testar os dois caminhos de configuração, negação de permissões, retorno dos ajustes, acesso por atalho, plano sem premium e repetição das demonstrações sem efeitos reais.

## Referências do levantamento

- [Cadastro](../lib/app/presentation/modules/register/register_controller.dart#L123), [entrada autenticada](../lib/main.dart#L58), [abas](../lib/app/presentation/modules/initial/initial_view.dart#L39), [bolha](../lib/app/core/app_bubble/app_bubble_action_controller.dart#L97) e [rotas](../lib/app/routes/app_pages.dart#L56).
- [Ciclo de turno](../lib/app/presentation/modules/journey/shift_lifecycle_coordinator.dart#L44), [encerramento e sincronização](../lib/app/data/repositories/journey_repository_impl.dart#L292), [acessibilidade](../lib/app/core/accessibility/accessibility_controller.dart#L830) e [importação](../lib/app/presentation/modules/journey/journey_view.dart#L272).
- [Assistente de custos](../lib/app/presentation/modules/costs_gains_wizard/costs_gains_wizard_presentation.dart#L32), [ajustes](../lib/app/presentation/modules/settings/settings_controller.dart#L86), [conta no lançamento](../lib/app/presentation/modules/transactions/views/transaction_form_view.dart#L152) e [cartões](../lib/app/presentation/modules/credit_cards/credit_cards_view.dart#L43).
