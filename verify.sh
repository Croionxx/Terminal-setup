#!/usr/bin/env bash
set -euo pipefail

# Verification suite for macOS + Ghostty Terminal Setup
# Checks repo integrity, security hygiene, config syntax, installed tools, and shell startup.

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CHECK_INSTALLED=false
FAILURES=0

pass() { printf '\033[1;32m[PASS]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[WARN]\033[0m %s\n' "$*"; }
fail() { printf '\033[1;31m[FAIL]\033[0m %s\n' "$*" >&2; FAILURES=$((FAILURES + 1)); }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --installed) CHECK_INSTALLED=true ;;
    -h|--help)
      echo "Usage: ./verify.sh [--installed]"
      exit 0
      ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

# Ensure Homebrew binaries are on PATH during verification
if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /usr/local/bin/brew ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi

echo "=== 1. Repository Structure & Assets ==="
required_repo_files=(
  "Brewfile"
  "install.sh"
  "verify.sh"
  "README.md"
  "AGENTS.md"
  "zsh/.zshrc"
  "config/ghostty/config"
  "config/starship.toml"
  "config/fastfetch/config.jsonc"
  "config/shell/startup.sh"
  "config/yazi/theme.toml"
  "config/yazi/yazi.toml"
  "share/terminal-pokemon/manifest.tsv"
)

for rel in "${required_repo_files[@]}"; do
  if [[ -s "$REPO_DIR/$rel" ]]; then
    pass "Repo file present: $rel"
  else
    fail "Missing or empty repo file: $rel"
  fi
done

sprite_count=$(find "$REPO_DIR/share/terminal-pokemon" -maxdepth 1 -name '*.txt' | wc -l | tr -d ' ')
if [[ "$sprite_count" -ge 100 ]]; then
  pass "Pokemon sprites bundled: $sprite_count"
else
  fail "Expected >= 100 Pokemon sprites, found: $sprite_count"
fi

echo ""
echo "=== 2. Shell Script Linting ==="
if command -v shellcheck >/dev/null 2>&1; then
  if shellcheck "$REPO_DIR/install.sh" "$REPO_DIR/verify.sh"; then
    pass "shellcheck passed on install.sh and verify.sh"
  else
    fail "shellcheck reported issues on install.sh or verify.sh"
  fi
else
  warn "shellcheck not installed; skipping bash lint"
fi

if zsh -n "$REPO_DIR/zsh/.zshrc" "$REPO_DIR/config/shell/startup.sh"; then
  pass "zsh -n syntax check passed on .zshrc and startup.sh"
else
  fail "zsh syntax error in .zshrc or startup.sh"
fi

echo ""
echo "=== 3. Config & Tool Validation ==="
GHOSTTY_BIN=""
if command -v ghostty >/dev/null 2>&1; then
  GHOSTTY_BIN="$(command -v ghostty)"
elif [[ -x "/Applications/Ghostty.app/Contents/MacOS/ghostty" ]]; then
  GHOSTTY_BIN="/Applications/Ghostty.app/Contents/MacOS/ghostty"
fi

if [[ -n "$GHOSTTY_BIN" ]]; then
  if "$GHOSTTY_BIN" +validate-config --config-file="$REPO_DIR/config/ghostty/config" >/dev/null 2>&1; then
    pass "Ghostty config validated ($("$GHOSTTY_BIN" --version | head -n1))"
  else
    fail "Ghostty config validation failed"
  fi
else
  warn "Ghostty binary not found; skipping +validate-config"
fi

for cmd in starship fastfetch eza bat fzf zoxide rg fd yazi git python3; do
  if command -v "$cmd" >/dev/null 2>&1; then
    pass "Tool available: $cmd"
  else
    fail "Required tool missing from PATH: $cmd"
  fi
done

if command -v bat >/dev/null 2>&1; then
  if bat --list-themes 2>/dev/null | grep -qx "Catppuccin Mocha"; then
    pass "bat theme 'Catppuccin Mocha' available"
  else
    fail "bat theme 'Catppuccin Mocha' not found"
  fi
fi

if compgen -G "$HOME/Library/Fonts/JetBrainsMono*NerdFont*.ttf" >/dev/null 2>&1 || \
   compgen -G "/Library/Fonts/JetBrainsMono*NerdFont*.ttf" >/dev/null 2>&1; then
  pass "JetBrainsMono Nerd Font installed"
else
  fail "JetBrainsMono Nerd Font not found in ~/Library/Fonts or /Library/Fonts"
fi

if command -v fastfetch >/dev/null 2>&1; then
  if fastfetch --logo none --pipe false -c "$REPO_DIR/config/fastfetch/config.jsonc" >/dev/null 2>&1; then
    pass "Fastfetch config executed cleanly"
  else
    fail "Fastfetch failed with config/fastfetch/config.jsonc"
  fi
fi

if command -v starship >/dev/null 2>&1; then
  if STARSHIP_CONFIG="$REPO_DIR/config/starship.toml" starship print-config >/dev/null 2>&1; then
    pass "Starship config parsed cleanly"
  else
    fail "Starship config parse failed"
  fi
fi

TMP_ZDOTDIR="$(mktemp -d)"
cp "$REPO_DIR/zsh/.zshrc" "$TMP_ZDOTDIR/.zshrc"

repo_dumb_err=$(ZDOTDIR="$TMP_ZDOTDIR" TERM=dumb zsh -i -c exit 2>&1 || true)
if [[ -z "$repo_dumb_err" ]]; then
  pass "Repo zsh/.zshrc under TERM=dumb exited cleanly with no stderr"
else
  fail "Repo zsh/.zshrc under TERM=dumb emitted output: $repo_dumb_err"
fi

if ZDOTDIR="$TMP_ZDOTDIR" TERM=xterm-256color __TERM_GREETING_SHOWN=1 zsh -i -c 'command -v starship zoxide fzf eza bat rg fd yy >/dev/null' >/dev/null 2>&1; then
  pass "Repo zsh/.zshrc initialized prompt, tools, and yy() wrapper"
else
  fail "Repo zsh/.zshrc failed to initialize expected tools"
fi
rm -rf "$TMP_ZDOTDIR"

echo ""
echo "=== 4. Installed Paths & Runtime Checks ==="
if [[ "$CHECK_INSTALLED" == true ]]; then
  installed_targets=(
    "$HOME/.zshrc"
    "$HOME/.oh-my-zsh/oh-my-zsh.sh"
    "$HOME/.oh-my-zsh/custom/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh"
    "$HOME/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
    "$HOME/.config/ghostty/config"
    "$HOME/.config/starship.toml"
    "$HOME/.config/fastfetch/config.jsonc"
    "$HOME/.config/shell/startup.sh"
    "$HOME/.config/yazi/theme.toml"
    "$HOME/.config/yazi/yazi.toml"
    "$HOME/.local/share/terminal-pokemon/manifest.tsv"
  )
  for target in "${installed_targets[@]}"; do
    if [[ -e "$target" ]]; then
      pass "Installed: $target"
    else
      fail "Missing installed target: $target"
    fi
  done

  if COLUMNS=120 zsh "$HOME/.config/shell/startup.sh" pikachu >/dev/null 2>&1; then
    pass "Startup greeting (Pokemon + Fastfetch) rendered cleanly"
  else
    fail "Startup greeting failed"
  fi

  dumb_err=$(TERM=dumb zsh -i -c exit 2>&1 || true)
  if [[ -z "$dumb_err" ]]; then
    pass "Interactive zsh under TERM=dumb exited cleanly with no stderr"
  else
    fail "Interactive zsh under TERM=dumb emitted output: $dumb_err"
  fi

  if TERM=xterm-256color zsh -i -c 'command -v starship zoxide fzf eza bat rg fd yy >/dev/null' >/dev/null 2>&1; then
    pass "Interactive zsh loaded prompt, tools, and yy() wrapper"
  else
    fail "Interactive zsh failed to initialize expected tools"
  fi
fi

echo ""
echo "=== 5. Public Repo Security Hygiene ==="
if command -v gitleaks >/dev/null 2>&1; then
  if gitleaks dir "$REPO_DIR" --no-banner --redact >/dev/null 2>&1; then
    pass "gitleaks secret scan passed"
  else
    fail "gitleaks detected potential secret in repo!"
  fi
else
  warn "gitleaks not installed; skipping automated secret scan"
fi

# Check for hardcoded machine-specific home paths or obvious secret patterns (excluding docs explaining checks)
if grep -rnE '/Users/[A-Za-z0-9._-]+' "$REPO_DIR/zsh" "$REPO_DIR/config" "$REPO_DIR/Brewfile" "$REPO_DIR/install.sh" "$REPO_DIR/verify.sh" >/dev/null 2>&1; then
  fail "Found hardcoded /Users/<name> path in config or script!"
else
  pass "No hardcoded /Users/<name> paths in configs or scripts"
fi

echo ""
if [[ "$FAILURES" -eq 0 ]]; then
  pass "ALL CHECKS PASSED"
  exit 0
else
  fail "$FAILURES CHECK(S) FAILED"
  exit 1
fi
