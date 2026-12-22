# direcao_financeira_mobile

Aplicativo Flutter do projeto Direcao Financeira.

## Contexto atual

- App mobile em Flutter
- Arquitetura com separacao por camadas e uso extensivo de GetX
- Foco atual de refatoracao: `lib/app/presentation/modules/journey/`

## Desenvolvimento Flutter

- Separe a page/view da composicao visual
- Mantenha a view responsavel pela estrutura macro da tela
- Extraia secoes, cards, itens e blocos visuais para widgets menores quando isso melhorar legibilidade, reuso ou manutencao

## Documentação do projeto

- [Descrição do aplicativo e inventário de telas](DESCRICAO_DO_APP.md)
- [Glossário](GLOSSARY.md)
- [Escopo do consumo de combustível](docs/brief-consumo-combustivel.md)
- [Decisão sobre GPS compartilhado](docs/adr/0001-gps-compartilhado-jornada-consumo.md)

## Referencias

- [Flutter docs](https://docs.flutter.dev/)
