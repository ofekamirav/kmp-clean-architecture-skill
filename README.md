<div align="center">

# 🧩 KMP Clean Architecture Skill

**An AI-assistant skill that scaffolds production-grade Kotlin Multiplatform apps — Clean Architecture, offline-first sync, cross-platform navigation, and a Firebase Functions backend — from battle-tested patterns.**

![Kotlin Multiplatform](https://img.shields.io/badge/Kotlin_Multiplatform-7F52FF?style=for-the-badge&logo=kotlin&logoColor=white)
![Jetpack Compose](https://img.shields.io/badge/Jetpack_Compose-4285F4?style=for-the-badge&logo=jetpackcompose&logoColor=white)
![SwiftUI](https://img.shields.io/badge/SwiftUI-F05138?style=for-the-badge&logo=swift&logoColor=white)

![Ktor](https://img.shields.io/badge/Ktor-087CFA?style=flat-square&logo=ktor&logoColor=white)
![Koin](https://img.shields.io/badge/Koin-DI-FF8C00?style=flat-square)
![SqlDelight](https://img.shields.io/badge/SqlDelight-DB-2C8EBB?style=flat-square)
![Firebase](https://img.shields.io/badge/Firebase-gitlive-DD2C00?style=flat-square&logo=firebase&logoColor=FFCA28)
![SKIE](https://img.shields.io/badge/SKIE-Swift_interop-F05138?style=flat-square)
![License: MIT](https://img.shields.io/badge/License-MIT-green?style=flat-square)

</div>

---

## ✨ What it does

Install once — then any supported AI assistant knows how to:

- 🏗️ **Scaffold a new KMP project** with Clean Architecture (`domain` / `data` / `features`), after asking you 5 direction questions (data strategy, DB, iOS interop, backend depth, UI stack)
- ➕ **Add a feature end-to-end**: model → repository → use cases → ViewModel → screen → Koin wiring → navigation route
- 🔄 **Offline-first sync**: `sync_state` columns, optimistic writes with rollback, standalone sync managers, typed `SyncErrorBus`
- 🧭 **Cross-platform navigation**: sealed `Screen` + NavHost (Android) / state-driven SwiftUI switch via SKIE (iOS), or **Navigation 3** for shared Compose UI
- ☁️ **Firebase Functions backend**: `withCallable` wrapper (zod validation, rate limiting, error normalization), callable client, signed image uploads, AI/LLM proxy with local caching + RAG
- 🛡️ **Production-grade error handling**: `Result<R, E>` + `ErrorParser` + per-domain error mappers — no raw `Throwable.message` ever reaches the UI
- 🔢 **Version resilience**: zero hardcoded versions — every dependency is a `<<VERIFY_LATEST>>` token verified against live sources

### 🆕 Modern vs Legacy — you choose

Every pattern with a newer official alternative is offered as an explicit choice:

| Concern | 🚀 Modern (recommended) | 🏛️ Legacy (still supported) |
|---|---|---|
| ViewModel | `androidx.lifecycle.ViewModel` in `commonMain` | Custom `BaseViewModel` expect/actual |
| Session storage | Single common impl on **DataStore KMP** | Per-platform DataStore / NSUserDefaults |
| Navigation (shared UI) | **Navigation 3** — backstack-as-state | Sealed `Screen` + NavHost |
| iOS interop | SKIE (JetBrains Swift Export tracked, not stable yet) | Plain framework |

---

## 🤖 Supported AI Assistants

| Assistant | Install location |
|---|---|
| ![Claude](https://img.shields.io/badge/Claude_Code-D97757?style=flat-square&logo=claude&logoColor=white) | `~/.claude/skills/` |
| ![Gemini](https://img.shields.io/badge/Antigravity-4285F4?style=flat-square&logo=googlegemini&logoColor=white) | `~/.gemini/antigravity/skills/` (global) or `<project>/.agents/skills/` |
| ![Cursor](https://img.shields.io/badge/Cursor-000000?style=flat-square) | `~/.cursor/rules/` (global) + `.cursor/rules/` (project) |
| ![Copilot](https://img.shields.io/badge/GitHub_Copilot-8957E5?style=flat-square&logo=githubcopilot&logoColor=white) | `~/.copilot/skills/` (CLI) + `.github/copilot-instructions.md` (project) |

---

## 🛠️ Setup

### Install

```bash
chmod +x install.sh
./install.sh
```

This will:
1. Compile references + templates into a single `kmp-guide.md` (generic guide)
2. Generate the Cursor `.mdc` rule and Copilot instructions
3. Copy the skill to every supported assistant directory on your machine

> Running inside this repo installs **global** targets only. To add project-level rules to your app repo, copy `cursor/kmp-clean-architecture.mdc` → `.cursor/rules/`, `copilot/copilot-instructions.md` → `.github/`, or `generic/kmp-guide.md` → project root.

### Uninstall

```bash
./uninstall.sh
```

### Try it

Open your assistant in any project and say:

```
start a new KMP project
```

The skill activates and asks the STEP 0 direction questions before generating a single file.

---

## 📂 Project Structure

```
├── kmp-clean-architecture/
│   ├── SKILL.md                 # Main skill: STEP 0 questions, core rules, red flags
│   ├── reference/               # architecture, module-structure, navigation-and-shell, tech-stack
│   ├── templates/               # UseCase, Repository (per data strategy), ViewModel (modern+legacy),
│   │   │                        # MainViewModel shell, SessionManager, Navigation (Nav3 + Android/iOS),
│   │   │                        # SqlDelight, Firestore RemoteDataSource, SyncManager,
│   │   │                        # Koin, error handling, external API client, Screen
│   │   └── backend/             # Firebase Functions scaffold + withCallable wrapper,
│   │                            # callable client (KMP), signed image upload, AI/LLM proxy + RAG
│   ├── checklists/              # new-project / new-feature end-to-end checklists
│   └── scripts/                 # check-versions.sh (version drift self-check)
├── scripts/                     # Build scripts (generic / cursor / copilot variants)
├── install.sh                   # Build & install to all assistants
└── uninstall.sh                 # Remove from all assistants
```

---

## 🏛️ Architectural Blueprint

```
┌─────────────────────────────────────────────────┐
│  PRESENTATION   Compose (Android) · SwiftUI (iOS)│
│                 or shared Compose Multiplatform  │
└────────────────────────┬────────────────────────┘
                         ↓ binds ViewModels
┌─────────────────────────────────────────────────┐
│  FEATURES       ViewModel + State + Event        │
│                 + UseCases bundle · shell MainVM  │
└────────────────────────┬────────────────────────┘
                         ↓ calls
┌─────────────────────────────────────────────────┐
│  DOMAIN         models · repository interfaces   │
│                 · use cases — PURE Kotlin         │
└────────────────────────┬────────────────────────┘
                         ↑ implements
┌─────────────────────────────────────────────────┐
│  DATA           repositories · SqlDelight/Room    │
│                 · Firestore/Ktor · session · sync │
└─────────────────────────────────────────────────┘
```

1. **Presentation** — platform UI calling shared ViewModels
2. **Features** — shared ViewModels, sealed States/Events, UseCase bundles, shell `MainViewModel` (auth + sync + nav gating)
3. **Domain** — pure Kotlin: models, repository interfaces, single-method use cases
4. **Data** — repository impls, local DB (SqlDelight/Room), remote data sources (gitlive Firestore / Ktor), session, sync managers

---

## 🔄 Keeping it fresh

- `kmp-clean-architecture/scripts/check-versions.sh` — queries Maven Central for the latest stable of every listed dependency
- `.github/workflows/version-check.yml` — quarterly automated drift check, opens an issue on mismatch
- `.github/workflows/build-variants.yml` — rebuilds the cursor/copilot/generic variants on every push

## 📄 License

[MIT](LICENSE)
