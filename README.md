# KeyNihon

Aprende japonês a escrever: pratica kanji, hiragana e katakana digitando no
teu próprio teclado, não escolhendo entre opções de múltipla escolha.

## O que já existe (MVP)

- Motor de conversão Romaji → Kana determinístico (`lib/engine/romaji_kana_engine.dart`):
  sokuon (っ/ッ), ん/ン silábico (incl. `n'` explícito e `nn` duplo), yōon
  (きゃ, しゃ, …), vogal longa em katakana (`-` → ー).
- Validador de respostas por intenção de aprendizagem, não por igualdade
  estrita de string (`lib/engine/answer_validator.dart`): `exactMatch`,
  `validKanaFallback`, `homophoneSwap`, `typoOrBufferErr`, `wrongWord`.
- Filtro de candidatos de kanji com scaffolding por lição (3 → 5 → 8+).
- Agendador SRS simplificado (inspirado em SM-2) ligado ao resultado da
  validação (`lib/engine/srs_scheduler.dart`).
- Banco de 40 palavras (N5) cobrindo 10 lições: kanji básicos, saudações em
  hiragana, adjetivos, verbos com okurigana, vocabulário katakana e
  homófonos clássicos (橋/箸, 紙/神/髪, 川/皮, 雨/飴) — `assets/data/word_bank.json`.
- Teclado próprio com 3 skins (Romaji QWERTY, grelha Hiragana, grelha
  Katakana) partilhando o mesmo contrato de callbacks.
- Progressão de lições com 4 níveis (guiado → scaffolding → pista → memória
  pura), ecrã de revisão espaçada (SRS) e persistência local
  (`shared_preferences`).

## Mockups

| Home (lições + SRS) | Lição guiada (romaji → みず) |
|---|---|
| ![Home](docs/mockups/home.png) | ![Lição guiada](docs/mockups/lesson_guided.png) |

| Lição katakana (grelha gojūon) | Lição concluída |
|---|---|
| ![Lição katakana](docs/mockups/lesson_katakana.png) | ![Lição concluída](docs/mockups/lesson_complete.png) |

> Mockups estáticos (HTML/CSS) em `docs/mockups/mockups.html`, feitos com base
> fiel no estado atual da UI (`lib/ui/screens`, `lib/ui/widgets`) — não são
> screenshots do app a correr, mas refletem a estrutura e conteúdo reais.

## Estrutura

```
lib/
  engine/     motor romaji->kana, validador, filtro de candidatos, SRS
  models/     WordEntry e sub-modelos (forms, ime, context, hints)
  data/       carregamento do word_bank.json dos assets
  state/      AppState (ChangeNotifier) com progresso e cartões SRS
  ui/screens/ Home, Lesson, Review, LessonComplete
  ui/widgets/ KeynihonKeyboard, CandidateBar
test/
  engine_test.dart   testes unitários do motor/validador/SRS (23 casos)
  widget_test.dart   smoke test do boot da app
```

## Correr localmente

```bash
export PATH="$HOME/sdk/flutter/bin:$HOME/sdk/android-sdk/cmdline-tools/latest/bin:$HOME/sdk/android-sdk/platform-tools:$PATH"
flutter pub get
flutter analyze
flutter test
flutter run            # dispositivo/emulador Android ligado
```

## Builds

- **Android**: `flutter build apk --release` — testado localmente, gera
  `build/app/outputs/flutter-apk/app-release.apk` (~20 MB).
- **iOS**: este repo não tem conta de developer Apple configurada, por isso
  o build assinado (.ipa pronto para TestFlight/App Store) ainda não é
  possível. O workflow `.github/workflows/ios.yml` corre num runner
  `macos-14`, faz `flutter build ios --release --no-codesign` e empacota o
  `.app` num `.ipa` **não assinado** só para validar que o projeto
  compila em CI a cada PR. Para gerar um `.ipa` assinado e publicável é
  preciso: conta Apple Developer, certificados/provisioning profile (ou
  fastlane match) e credenciais em GitHub Secrets.

## CI

- `.github/workflows/ci.yml`: `flutter analyze` + `flutter test` +
  `flutter build apk --release` em cada push/PR para `develop`, `staging`,
  `main`.
- `.github/workflows/ios.yml`: build iOS não assinado em runner macOS,
  artefacto de validação.
