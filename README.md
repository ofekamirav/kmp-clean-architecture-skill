# Kotlin Multiplatform (KMP) Clean Architecture Skill

A reusable repository-level skill and set of instructions for AI assistants to help you scaffold, implement, and develop Kotlin Multiplatform (KMP/KMM) applications adhering to Clean Architecture principles.

It provides structured guidelines, architectural templates, and rules for managing dependencies, navigation, database persistence (SqlDelight/Room), remote networking (Ktor/Firebase), DI (Koin), platform integrations, and backend infrastructure via Firebase Cloud Functions (callable wrappers, external API proxies, signed image uploads, AI/LLM proxying with local caching).

---

## 🚀 Supported AI Assistants

This repository compiles and configures instructions for the leading AI assistants:

*   **Claude Code** (`~/.claude/skills/`)
*   **Antigravity** (`~/.gemini/config/skills/`)
*   **Cursor** (Project-level `.cursor/rules/` and global `~/.cursor/rules/`)
*   **GitHub Copilot & Copilot CLI** (Project-level `.github/copilot-instructions.md` and global `~/.copilot/skills/`)

---

## 🛠️ Setup & Usage

### Installation

To build all guides/rules and install them to your active AI assistants, run:

```bash
chmod +x install.sh
./install.sh
```

This script will:
1. Compile references and templates into a single `kmp-guide.md` file.
2. Generate Cursor rule `.mdc` files and Copilot Markdown instructions.
3. Symlink/copy rules to all supported assistant directories on your machine.

### Uninstallation

To remove all skills and rules from your machine, run:

```bash
chmod +x uninstall.sh
./uninstall.sh
```

---

## 📂 Project Structure

```
├── kmp-clean-architecture/
│   ├── SKILL.md                 # Main skill instructions, STEP 0 questions, rules, red flags
│   ├── reference/               # architecture, module-structure, navigation-and-shell, tech-stack
│   ├── templates/               # UseCase, Repository (per data strategy), ViewModel,
│   │   │                        # MainViewModel shell, SessionManager, Navigation (Android+iOS),
│   │   │                        # SqlDelight, Firestore RemoteDataSource, SyncManager,
│   │   │                        # Koin, error handling, external API client, Screen
│   │   └── backend/             # Firebase Functions scaffold + withCallable wrapper,
│   │                            # callable client (KMP), signed image upload, AI/LLM proxy + RAG
│   ├── checklists/              # new-project / new-feature end-to-end checklists
│   └── scripts/                 # check-versions.sh (version drift self-check)
├── scripts/                     # Build scripts (generic / cursor / copilot variants)
├── install.sh                   # Compilation & Installation script
└── uninstall.sh                 # Uninstallation script
```

---

## 🏛️ Architectural Blueprint

The skill guides assistants to generate code following this layering structure:

1.  **Presentation**: Platform-specific UI (Compose Multiplatform / SwiftUI) calling shared ViewModels.
2.  **Features**: Shared ViewModels, States, Events, and UseCase bundles.
3.  **Domain**: Pure Kotlin. Models, Repository interfaces, and UseCases.
4.  **Data**: Repository implementations, local DB caching (SqlDelight/Room), and remote data sources (Ktor/Firebase).
