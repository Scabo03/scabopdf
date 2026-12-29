# ScaboPDF

Pipeline e app per iPad, iPhone e Mac per leggere PDF giuridici complessi con VoiceOver, in modo accessibile e strutturato.

## Status (29 December 2026)

- **ScaboPDF for iPad and iPhone** — a pure Swift/UIKit app (`app/ios`): import → processing chain → reading views (Lettura
  Continua and the other layouts of the product document), with a single continuous VoiceOver container over the body. On
  TestFlight: last build 82 (internal testers; external testers have 79), next 83.
- **ScaboPDF for Mac** — in the same App Store record (`app/macos/ScaboMac`): the same processing chain as the iPad, a native
  reading view, and the «Modelli e officina» window with local models for scanned pages. On TestFlight: last build 18 (internal
  testers; external testers have 15), next 19.
- **Minimum system** — iOS and iPadOS 26, macOS 26.
- **Layer 1** (`pipeline/`, Python) — 13 PDF corpus plugins and three backends (PDF-native, Akoma Ntoso XML, EPUB IPZS) emitting
  the schema 0.7.0 contract. Largely dormant since May 2026: the apps read the PDFs on device with the Swift processing chain.

## Layout

- `app/ios/ScaboApp` — the iPad and iPhone app target
- `app/ios/ScaboCore` — SwiftPM library: document model, reading, plugins, spoken text
- `app/ios/ScaboChain` — SwiftPM library: the processing chain shared by iPad and Mac, with the PDFKit extractor
- `app/ios/ScaboPageStructure` — SwiftPM library: the page-structure model in Core ML (weights in Git LFS)
- `app/ios/ScaboGuide` — SwiftPM library: the spoken guide shared by iPad and Mac
- `app/ios/ScaboAtmosphere` — SwiftPM library: the decorations of the atmospheres and their slow light, shared by iPad and Mac
- `app/macos/ScaboMac` — the Mac app package
- `app/ios/scripts` — tests and nets (`validate.sh`, `rete_*.sh`, `confronto_letture_ipad_mac.sh`)
- `pipeline/` — Layer 1, Python extraction pipeline (PyMuPDF + Pydantic)
- `shared/schema.json` — canonical JSON contract, version 0.7.0
- `docs/` — documents, mapped in `docs/INDICE.md`

## Documents

- `docs/INDICE.md` — the map of every document, active or historical
- `docs/CARRYOVER.md` — the current project state (3.17); the history is in `docs/archivio/CARRYOVER_STORICO.md`
- `docs/LAYER2_PRODUCT_DECISIONS.md` — the product document and the maintainer's decisions
- `docs/RELEASE_TESTFLIGHT.md` — the TestFlight release procedure for iPad and Mac
- `CLAUDE.md` — the rules for Claude Code sessions; `docs/REGOLE_DEI_GIRI.md` — the rules of every work session
- `docs/ARCHITECTURAL_NOTES.md` — the architectural notes of the Layer 1 pipeline
- `docs/VALIDATION_LOOP.md` — the app tests (`validate.sh`); `docs/DEVELOPMENT.md` — the Layer 1 (Python) bootstrap

## License

MIT
