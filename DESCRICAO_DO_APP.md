# Direção Financeira

O **Direção Financeira** é um aplicativo de gestão financeira e de jornada de trabalho para motoristas de aplicativo. Ele reúne o controle de entradas, despesas, contas, cartões, faturas e metas com o acompanhamento de turnos, corridas, rotas e gravações. O motorista consegue acompanhar quanto recebeu, quanto gastou e quanto a operação rendeu por corrida, por quilômetro e por hora.

Um dos principais recursos é o **Semáforo de Corridas**. No Android, com as permissões necessárias, ele exibe um painel sobre os aplicativos de corrida compatíveis e usa cores para indicar como a oferta se encaixa nos critérios do motorista, como ganhos por quilômetro, ganhos por hora e avaliação do passageiro. O app também calcula quanto o motorista precisa faturar para cobrir os custos e alcançar o lucro desejado.

Quando o OCR identifica uma corrida aceita da Uber ou da 99, o motorista pode abrir o resumo pelo botão flutuante, escolher a forma de pagamento e finalizar a corrida. A aba Corridas também permite a finalização manual.

## Navegação

O inventário inclui as quatro abas principais e as telas abertas diretamente ou por uma rota. A tela de cadastro manual de corrida tem rota cadastrada, mas não foi identificado um botão de acesso a ela.

[Rotas do app](lib/app/routes/app_pages.dart) · [Navegação principal](lib/app/presentation/modules/initial/initial_view.dart)

## O que tem em cada tela

### Abas principais

| Nº | Tela | O que tem e o que dá para fazer |
|---|---|---|
| 1 | **Início** | Resumo do mês com saldo, entradas, saídas, contas, cartões, gráfico de despesas por categoria, últimas transações e metas. Permite trocar o mês e ocultar os valores. |
| 2 | **Transações / Finanças** | Extrato mensal agrupado por dia, com totais de entradas e saídas e filtros por tipo. Permite adicionar lançamentos, editar e excluir registros. |
| 3 | **Jornada** | Reúne **Turnos**, **Corridas** e **Gravações**. Permite iniciar e encerrar turnos com rastreamento, cadastrar turnos retroativos, filtrar o histórico, importar prints de corridas e consultar ou excluir gravações. |
| 4 | **Ajustes** | Perfil com foto, acesso à assinatura e às indicações, vídeo demonstrativo, tema escuro, notificações de fatura e opção de sair. Também dá acesso às configurações financeiras, de trabalho e de suporte. |

### Acesso à conta

| Nº | Tela | O que tem e o que dá para fazer |
|---|---|---|
| 5 | **Login** | Entrada por e-mail e senha, com acesso ao cadastro e opção de solicitar um link de recuperação por e-mail. |
| 6 | **Cadastro** | Criação de conta com nome, e-mail, telefone, senha e confirmação. Aceita código de indicação e mostra os requisitos da senha. |
| 7 | **Redefinição de senha** | Aberta pelo link de recuperação. Permite digitar e confirmar uma nova senha. |

### Gestão financeira

| Nº | Tela | O que tem e o que dá para fazer |
|---|---|---|
| 8 | **Nova entrada** | Registra um ganho ou recebimento com valor, data, conta, categoria, descrição opcional e status de recebido ou pendente. Permite configurar recorrência mensal. |
| 9 | **Nova saída** | Registra uma despesa com valor, data, conta, categoria, descrição opcional e status de pago ou pendente. Também permite recorrência mensal. |
| 10 | **Compra no cartão de crédito** | Lança uma compra à vista ou parcelada, com valor, data, cartão, categoria e descrição. Também é usada para editar compras. |
| 11 | **Categorias** | Organiza categorias personalizadas de entradas e saídas para classificar os lançamentos. |
| 12 | **Contas bancárias e carteira** | Lista contas e carteiras cadastradas, com seus saldos e acesso ao cadastro e à edição. |
| 13 | **Cadastro e edição de conta** | Formulário com nome, banco ou instituição, tipo de conta, saldo inicial e cor. |
| 14 | **Cartões de crédito e faturas** | Mostra cartões, limite e faturas abertas ou fechadas. Permite registrar o pagamento **total ou parcial** de uma fatura e escolher a conta de origem. |
| 15 | **Cadastro e edição de cartão** | Formulário com nome, bandeira, últimos quatro dígitos, limite, dia de fechamento, dia de vencimento e cor. |
| 16 | **Minhas Metas** | Exibe metas ativas, concluídas e arquivadas. Permite criar e editar metas com valor desejado, valor atual, descrição e prazo, além de acompanhar o progresso. |

### Turnos, corridas e desempenho

| Nº | Tela | O que tem e o que dá para fazer |
|---|---|---|
| 17 | **Métricas Operacionais** | Analisa os resultados do período com ganhos, custos e lucro líquido. Mostra indicadores por corrida, por hora e por quilômetro, além da distribuição por forma de pagamento. |
| 18 | **Estatísticas do Turno** | Mostra total de turnos, tempo total, duração média e quilômetros rodados no período selecionado. |
| 19 | **Rota do Turno** | Exibe no mapa o trajeto rastreado, com início, fim, distância, quantidade de pontos GPS e duração. |
| 20 | **Mapa em tela cheia** | Amplia o mapa do turno para o motorista explorar o percurso registrado. |
| 21 | **Detalhes da Corrida** | Reúne rota, distância, duração, valor, forma de pagamento e informações do passageiro. Permite corrigir dados do registro. |
| 22 | **Importar print** | Abre uma imagem da galeria e tenta ler a distância e a duração da corrida e do deslocamento até o embarque. O motorista revisa as medidas, informa valor e forma de pagamento e pode criar uma corrida ou atualizar uma existente. |
| 23 | **Adicionar corrida manualmente** | Formulário para informar plataforma, passageiro, valor, pagamento, origem, paradas e destino. Tem opção de informar ou estimar distância e duração. A tela existe no código e tem rota cadastrada. |

### Configurações de trabalho

| Nº | Tela | O que tem e o que dá para fazer |
|---|---|---|
| 24 | **Assistente de custos e ganhos** | Configuração guiada em seis etapas que cobre objetivo de lucro, jornada, quilometragem, custos do veículo, combustível e taxa da plataforma. |
| 25 | **Configurar custos e ganhos** | Permite revisar os custos e ver quanto é preciso faturar por semana, por dia, por quilômetro e por hora. Os critérios calculados podem ser aplicados ao Semáforo. |
| 26 | **Configurar Semáforo** | Ajusta os limites de ganho por quilômetro, ganho por hora e nota do passageiro. Também permite configurar apps monitorados, posição, tema, tamanho, indicadores e modo para daltonismo. |
| 27 | **Configurar gravação** | Ajusta resolução, quadros por segundo, áudio, câmera e compressão das gravações. |

### Assinatura, suporte e indicações

| Nº | Tela | O que tem e o que dá para fazer |
|---|---|---|
| 28 | **Minha Assinatura** | Mostra planos Premium, valores, ciclo de cobrança, status e validade. Permite assinar, renovar ou restaurar compras pela Google Play conforme a situação da conta. |
| 29 | **Ajuda** | Reúne vídeos de orientação e acesso ao atendimento pelo WhatsApp. |
| 30 | **Vídeo em tela cheia** | Exibe os tutoriais e o vídeo demonstrativo, com opção de abrir o vídeo externamente quando necessário. |
| 31 | **Indicações** | Permite compartilhar a indicação, acompanhar pessoas indicadas e consultar valores pendentes, aprovados e pagos. Também permite solicitar saque via Pix e consultar o histórico. |

### Consumo de combustível

| Nº | Tela | O que tem e o que dá para fazer |
|---|---|---|
| 32 | **Consumo de combustível** | Calcula o consumo em km/L a partir da distância percorrida e dos litros abastecidos. Permite conferir e salvar a medição. |
| 33 | **Histórico de medições** | Exibe as medições salvas na conta do motorista. |

Alguns recursos dependem do **Premium**, e funções como o Semáforo sobre outros apps e a gravação dependem das **permissões do Android**. O inventário foi feito a partir do código, sem executar os fluxos em um aparelho.
