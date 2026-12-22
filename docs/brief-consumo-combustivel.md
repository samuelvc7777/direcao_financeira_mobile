# Consumo de combustível

## Objetivo

Permitir que o motorista descubra quantos quilômetros o veículo percorre por litro de combustível, por entrada manual ou com distância medida pelo GPS. A funcionalidade fica em **Ajustes → Consumo de combustível** no Direção Financeira Mobile.

## Fluxos

- **Manual.** Informar a distância em quilômetros e os litros consumidos no mesmo intervalo. Calcular e exibir o resultado em km/L.
- **GPS.** Encher o tanque, tocar em **Iniciar**, dirigir e tocar em **Parar** no próximo abastecimento com tanque cheio. Informar os litros repostos e calcular. Se houver um abastecimento intermediário, orientar o motorista a reiniciar a medição. Bloquear o cálculo se a distância ou os litros estiverem ausentes, zerados ou negativos.
- **Resultado.** Aceitar valores decimais com vírgula, preservar a precisão dos dados e arredondar o consumo para exibição. Antes de salvar, permitir que o motorista confira os valores e volte para ajustá-los.
- **Histórico.** Salvar explicitamente no resultado. Listar medições manuais e por GPS da mais recente à mais antiga. Permitir exclusão após avisar que ela vale para todos os aparelhos da conta. O km/L configurado em **Custos e ganhos** continua sendo a referência da Jornada.

## Rastreio e continuidade

A coleta GPS funciona em segundo plano após ação explícita do motorista. No Android, a notificação acompanha o serviço ativo. A Jornada e o consumo compartilham a coleta de localização e mantêm intervalos e distâncias independentes. A coleta só para quando os dois recursos estiverem inativos. Veja o [ADR da coleta compartilhada](adr/0001-gps-compartilhado-jornada-consumo.md).

Se faltar permissão ou localização, informar o que impede a medição automática, oferecer os ajustes do aparelho e manter o modo manual acessível. Se houver interrupção que comprometa a distância, restaurar o rascunho no aparelho de origem para a mesma conta e indicar que a leitura está incompleta. Permitir informar a distância do hodômetro para concluir manualmente ou descartar a medição. A distância sem cobertura de GPS não pode aparecer como se tivesse sido medida.

## Dados e sincronização

- Conservar o rascunho no aparelho de origem, separado pela conta que iniciou a medição.
- Sincronizar somente as medições salvas. Para o histórico, bastam data, método, distância, litros, resultado e identificador do registro. A rota da medição de consumo fica fora dessa sincronização. A Jornada segue suas regras de rota.
- Permitir consultar registros disponíveis no aparelho e salvar offline. Exibir **Sincronização pendente** até a confirmação remota. A retomada após reconexão ou reinício precisa preservar as operações pendentes. Repetir uma operação de salvamento sem criar duplicatas.
- Replicar exclusões para os outros aparelhos. Ao sincronizar após ficar offline, um aparelho não deve recriar uma medição já excluída.
- Isolar acesso remoto, histórico local, rascunhos e operações pendentes pela conta titular. Aproveitar a estrutura de autenticação e sincronização do app. A implementação ainda precisa verificar o controle de acesso remoto e o isolamento entre contas para as novas medições.

## Critérios de aceitação

1. Informar **152,4 km** e **12,7 L** no modo manual mostra **12,0 km/L**. Valores inválidos impedem o cálculo e indicam o campo a corrigir.
2. Iniciar a medição GPS, bloquear a tela, dirigir e parar registra apenas a distância do intervalo da medição. O cálculo usa os litros repostos no próximo abastecimento completo.
3. Com Jornada e medição simultâneas, encerrar qualquer uma preserva o rastreio da outra. Salvar uma medição mantém o valor atual de **Custos e ganhos**.
4. Sem permissão de GPS, o fluxo manual permanece utilizável. Uma interrupção sinalizada oferece conclusão por hodômetro ou descarte. O rascunho só é recuperado no aparelho e conta de origem.
5. Salvar offline mostra um registro pendente. Após voltar à rede e sincronizar, os dois aparelhos exibem uma única medição. Excluir em um aparelho faz a medição desaparecer dos demais quando sincronizarem.
6. Trocar de conta não revela rascunhos ou histórico de outra conta e não envia operações pendentes em nome dela.

Ficam para depois o cadastro de veículos, a edição de medições salvas e a transferência de uma medição em andamento entre aparelhos.

[Registro da entrevista](entrevistas/8c3ba8adae41115fd5d29039.md) · [Glossário](../GLOSSARY.md)
