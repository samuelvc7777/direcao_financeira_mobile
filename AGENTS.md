# direcao_financeira_mobile Development Guidelines

Auto-generated from all feature plans. Last updated: 2026-05-28

## Active Technologies
- Dart 3.11.1 / Flutter 3.x + Flutter, GetX, geolocator, flutter_background_service, socket_io_client, google_mlkit_text_recognition, image_picker, intl (002-otimizacao-performance-bateria)
- Dart 3.11.1 / Flutter 3.x + Flutter, GetX, intl, dartz, Supabase via os repositorios/datasources atuais, widgets compartilhados do app (003-pagamento-total-parcial-fatura)
- Supabase transactions table via `TransactionDataSource` e `SupabaseTransactionRemoteDatasource`; nao ha novo schema previsto (003-pagamento-total-parcial-fatura)
- Dart 3.11.1 / Flutter 3.x + Flutter, GetX, GetStorage, Supabase Flutter, Dio, google_mlkit_text_recognition (009-consumir-api-google-mobile)
- Supabase para configuracao remota `Company.googleApiKey`; `AppEnvironment.googleMapsApiKey` como fallback local (009-consumir-api-google-mobile)
- Dart 3.11.1 / Flutter 3.x + Flutter, GetX, dartz, GetStorage, Supabase/Nest via repositorios existentes, componentes visuais atuais do app (010-bloqueio-assinatura)
- assinatura atual em cache de usuario e fonte remota de assinatura via `ISubscriptionRepository`; nenhum novo schema previsto (010-bloqueio-assinatura)
- Dart 3.11.1 / Flutter 3.x + Flutter, GetX, in_app_update, url_launcher, flutter_test (011-banner-atualizacao-global)
- N/A para o MVP; cancelamento vale apenas em memoria na sessao atual (011-banner-atualizacao-global)

- Dart 3.11.1 / Flutter 3.x + Flutter, GetX, dartz, dio, intl, currency_text_input_formatter, supabase_flutter (001-importar-entradas-corridas)

## Project Structure

```text
src/
tests/
```

## Commands

# Add commands for Dart 3.11.1 / Flutter 3.x

## Code Style

Dart 3.11.1 / Flutter 3.x: Follow standard conventions

## Recent Changes
- 011-banner-atualizacao-global: Added Dart 3.11.1 / Flutter 3.x + Flutter, GetX, in_app_update, url_launcher, flutter_test
- 010-bloqueio-assinatura: Added Dart 3.11.1 / Flutter 3.x + Flutter, GetX, dartz, GetStorage, Supabase/Nest via repositorios existentes, componentes visuais atuais do app
- 009-consumir-api-google-mobile: Added Dart 3.11.1 / Flutter 3.x + Flutter, GetX, GetStorage, Supabase Flutter, Dio, google_mlkit_text_recognition


<!-- MANUAL ADDITIONS START -->
<!-- MANUAL ADDITIONS END -->

## graphify

This project has a knowledge graph at graphify-out/ with god nodes, community structure, and cross-file relationships.

For codebase questions, use the Graphify CLI instructions below to query the project graph before searching source files. The Codex Desktop hook is a no-op and does not inject graph context into the conversation.

Rules:
- When graphify-out/graph.json exists, run `graphify query "<question>"` before searching source files for a codebase question. Read raw files only to verify relevant details surfaced by the graph. Use `graphify path "<A>" "<B>"` for relationships and `graphify explain "<concept>"` for focused concepts. These return a scoped subgraph, usually much smaller than GRAPH_REPORT.md or raw grep output.
- Dirty graphify-out/ files are expected after hooks or incremental updates; dirty graph files are not a reason to skip graphify. Only skip graphify if the task is about stale or incorrect graph output, or the user explicitly says not to use it.
- If graphify-out/wiki/index.md exists, use it for broad navigation instead of raw source browsing.
- Read graphify-out/GRAPH_REPORT.md only for broad architecture review or when query/path/explain do not surface enough context.
- After modifying code, run `graphify update .` to keep the graph current (AST-only, no API cost).
- A committed graphify-out/graph.json is rewritten whole on every build, so a large diff to it in a pull request is expected. Do not flag it as churn or suggest skipping the graph rebuild or its hooks.
