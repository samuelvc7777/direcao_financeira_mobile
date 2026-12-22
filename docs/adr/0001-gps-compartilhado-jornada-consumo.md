# Compartilhar a coleta de GPS entre Jornada e medição de combustível

A Jornada e a medição de consumo podem funcionar juntas e cobrir intervalos diferentes. Vamos usar uma única coleta de localização, com cada recurso controlando seu próprio intervalo e cálculo, para aproveitar o serviço em segundo plano e evitar coletores concorrentes. A coleta permanece ativa enquanto pelo menos um dos recursos precisar dela.

## Consequências

- Iniciar, pausar ou encerrar a Jornada afeta somente o intervalo e a distância da Jornada.
- Parar a medição de consumo encerra sua acumulação de distância e preserva qualquer Jornada ativa.
- O trajeto coletado para a Jornada segue as regras existentes. O histórico de consumo sincroniza os dados do cálculo.
