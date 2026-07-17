#!/usr/bin/env bash
set -e

SKILL_NAME="kmp-clean-architecture"
SRC_DIR="kmp-clean-architecture"

echo "Building guides and rules..."
./scripts/build-generic.sh
./scripts/build-cursor.sh
./scripts/build-copilot.sh

echo "Installing $SKILL_NAME to active AI assistants..."

# 1. Claude Code
mkdir -p "$HOME/.claude/skills"
rm -rf "$HOME/.claude/skills/$SKILL_NAME"
cp -r "$SRC_DIR" "$HOME/.claude/skills/$SKILL_NAME"
echo "✓ Claude Code"

# 2. Antigravity (global skills — available in Antigravity IDE/CLI everywhere)
mkdir -p "$HOME/.gemini/antigravity/skills"
rm -rf "$HOME/.gemini/antigravity/skills/$SKILL_NAME"
cp -r "$SRC_DIR" "$HOME/.gemini/antigravity/skills/$SKILL_NAME"
# clean up legacy wrong path from older installer versions
rm -rf "$HOME/.gemini/config/skills/$SKILL_NAME"
echo "✓ Antigravity"

# 3. Copilot CLI
mkdir -p "$HOME/.copilot/skills"
rm -rf "$HOME/.copilot/skills/$SKILL_NAME"
cp -r "$SRC_DIR" "$HOME/.copilot/skills/$SKILL_NAME"
echo "✓ Copilot CLI"

# 4. Cursor (Global)
mkdir -p "$HOME/.cursor/rules"
cp cursor/kmp-clean-architecture.mdc "$HOME/.cursor/rules/"
echo "✓ Cursor (global)"

# 5-7. Project-level copies — skip when running inside the skill repo itself,
# otherwise stale build snapshots get committed into this repo.
if [ -f "$SRC_DIR/SKILL.md" ] && [ -f "scripts/build-generic.sh" ]; then
  echo "↷ Skipping project-level copies (running inside the skill repo)."
  echo "  To add project-level rules in your app repo, copy manually:"
  echo "    cursor/kmp-clean-architecture.mdc  -> <project>/.cursor/rules/"
  echo "    copilot/copilot-instructions.md    -> <project>/.github/"
  echo "    generic/kmp-guide.md               -> <project>/kmp-guide.md"
else
  # 5. Cursor (Project)
  mkdir -p .cursor/rules
  cp cursor/kmp-clean-architecture.mdc .cursor/rules/
  echo "✓ Cursor (project)"

  # 6. GitHub Copilot (Project)
  mkdir -p .github
  cp copilot/copilot-instructions.md .github/
  echo "✓ GitHub Copilot"

  # 7. Generic (Local guide)
  cp generic/kmp-guide.md ./kmp-guide.md
  echo "✓ Generic (local guide)"
fi

echo
echo "Installation complete."
