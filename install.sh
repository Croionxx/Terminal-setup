#!/usr/bin/env bash
set -euo pipefail

# macOS + Ghostty Terminal Setup Installer
# Idempotent, non-interactive, backup-safe deployment for Apple Silicon & Intel macOS.

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_ROOT="$HOME/.config/terminal-setup-backups"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
BACKUP_DIR="$BACKUP_ROOT/$TIMESTAMP"

MODE="symlink"
SKIP_BREW=false
UPDATE_PLUGINS=false
DRY_RUN=false

log()  { printf '\033[1;34m[setup]\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[ok]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[warn]\033[0m %s\n' "$*" >&2; }
err()  { printf '\033[1;31m[error]\033[0m %s\n' "$*" >&2; }

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]

Options:
  --symlink      Deploy configs via symlinks to this repo (default)
  --copy         Deploy standalone copies instead of symlinks
  --skip-brew    Skip Homebrew check and Brewfile installation
  --update       Update Oh My Zsh and custom Zsh plugins if already present
  --dry-run      Show planned actions without modifying the system
  -h, --help     Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --symlink)   MODE="symlink" ;;
    --copy)      MODE="copy" ;;
    --skip-brew) SKIP_BREW=true ;;
    --update)    UPDATE_PLUGINS=true ;;
    --dry-run)   DRY_RUN=true ;;
    -h|--help)   usage; exit 0 ;;
    *)           err "Unknown option: $1"; usage; exit 2 ;;
  esac
  shift
done

run_cmd() {
  if [[ "$DRY_RUN" == true ]]; then
    printf '  [dry-run] %s\n' "$*"
  else
    "$@"
  fi
}

# 1. Platform check
if [[ "$(uname -s)" != "Darwin" ]]; then
  err "This setup targets macOS (Darwin). Detected: $(uname -s)"
  exit 1
fi

ARCH="$(uname -m)"
if [[ "$ARCH" == "arm64" ]]; then
  BREW_BIN="/opt/homebrew/bin/brew"
else
  BREW_BIN="/usr/local/bin/brew"
fi
log "Detected macOS ($ARCH)"

# 2. Xcode Command Line Tools check (required for git, python3, Homebrew)
if ! xcode-select -p >/dev/null 2>&1; then
  err "Xcode Command Line Tools are not installed."
  if [[ "$DRY_RUN" == false ]]; then
    warn "Triggering 'xcode-select --install'. Complete the macOS dialog, then re-run ./install.sh."
    xcode-select --install || true
  fi
  exit 1
fi

# 3. Homebrew + Brewfile packages
if [[ "$SKIP_BREW" == false ]]; then
  if ! command -v brew >/dev/null 2>&1; then
    if [[ -x "$BREW_BIN" ]]; then
      eval "$("$BREW_BIN" shellenv)"
    else
      log "Installing Homebrew..."
      if [[ "$DRY_RUN" == true ]]; then
        printf '  [dry-run] NONINTERACTIVE=1 install Homebrew\n'
      else
        NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        eval "$("$BREW_BIN" shellenv)"
      fi
    fi
  else
    eval "$(brew shellenv)"
  fi

  if command -v brew >/dev/null 2>&1; then
    # Avoid brew bundle failures when Ghostty or Nerd Font was installed manually outside Homebrew
    CASK_SKIP="${HOMEBREW_BUNDLE_CASK_SKIP:-}"
    if [[ -d "/Applications/Ghostty.app" ]] && ! brew list --cask ghostty >/dev/null 2>&1; then
      warn "Detected existing /Applications/Ghostty.app (non-Homebrew); skipping cask 'ghostty'."
      CASK_SKIP="${CASK_SKIP:+$CASK_SKIP }ghostty"
    fi
    if ! brew list --cask font-jetbrains-mono-nerd-font >/dev/null 2>&1; then
      if compgen -G "$HOME/Library/Fonts/JetBrainsMono*NerdFont*.ttf" >/dev/null 2>&1 || \
         compgen -G "/Library/Fonts/JetBrainsMono*NerdFont*.ttf" >/dev/null 2>&1; then
        warn "Detected existing JetBrainsMono Nerd Font; skipping cask 'font-jetbrains-mono-nerd-font'."
        CASK_SKIP="${CASK_SKIP:+$CASK_SKIP }font-jetbrains-mono-nerd-font"
      fi
    fi

    log "Installing Homebrew packages from Brewfile..."
    if [[ "$DRY_RUN" == true ]]; then
      printf '  [dry-run] HOMEBREW_BUNDLE_CASK_SKIP="%s" brew bundle --file="%s/Brewfile" --no-upgrade\n' "$CASK_SKIP" "$REPO_DIR"
    else
      HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_BUNDLE_CASK_SKIP="$CASK_SKIP" \
        brew bundle --file="$REPO_DIR/Brewfile" --no-upgrade
    fi
    ok "Homebrew packages ready."
  fi
else
  log "Skipping Homebrew installation (--skip-brew)."
fi

# 4. Oh My Zsh + plugins (non-interactive, never clobbers .zshrc)
OMZ_DIR="$HOME/.oh-my-zsh"
ZSH_CUSTOM_DIR="${ZSH_CUSTOM:-$OMZ_DIR/custom}"

ensure_git_repo() {
  local url="$1"
  local dest="$2"
  local label="$3"

  if [[ -d "$dest/.git" ]]; then
    if [[ "$UPDATE_PLUGINS" == true ]]; then
      log "Updating $label..."
      run_cmd git -C "$dest" pull --ff-only --quiet || warn "Could not fast-forward $label"
    else
      ok "$label already installed."
    fi
  elif [[ -e "$dest" ]]; then
    warn "$dest exists without .git; backing up before cloning $label."
    backup_target "$dest"
    run_cmd git clone --depth=1 --quiet "$url" "$dest"
  else
    log "Installing $label..."
    run_cmd mkdir -p "$(dirname "$dest")"
    run_cmd git clone --depth=1 --quiet "$url" "$dest"
  fi
}

backup_target() {
  local dst="$1"
  local rel="${dst#"$HOME"/}"
  if [[ "$rel" == "$dst" ]]; then
    rel="$(basename "$dst")"
  fi
  local bpath="$BACKUP_DIR/$rel"
  if [[ "$DRY_RUN" == true ]]; then
    printf '  [dry-run] backup %s -> %s\n' "$dst" "$bpath"
  else
    mkdir -p "$(dirname "$bpath")"
    mv "$dst" "$bpath"
  fi
}

ensure_git_repo "https://github.com/ohmyzsh/ohmyzsh.git" "$OMZ_DIR" "Oh My Zsh"
ensure_git_repo "https://github.com/zsh-users/zsh-autosuggestions.git" \
  "$ZSH_CUSTOM_DIR/plugins/zsh-autosuggestions" "zsh-autosuggestions"
ensure_git_repo "https://github.com/zsh-users/zsh-syntax-highlighting.git" \
  "$ZSH_CUSTOM_DIR/plugins/zsh-syntax-highlighting" "zsh-syntax-highlighting"

# 5. Deploy configs and assets
deploy_item() {
  local rel_src="$1"
  local dst="$2"
  local src="$REPO_DIR/$rel_src"

  if [[ ! -e "$src" ]]; then
    err "Missing source file/dir in repo: $src"
    exit 1
  fi

  run_cmd mkdir -p "$(dirname "$dst")"

  if [[ "$MODE" == "symlink" ]]; then
    if [[ -L "$dst" ]] && [[ "$(readlink "$dst")" == "$src" ]]; then
      ok "Linked: $dst"
      return 0
    fi
    if [[ -e "$dst" || -L "$dst" ]]; then
      backup_target "$dst"
    fi
    run_cmd ln -sfn "$src" "$dst"
    ok "Linked: $dst -> $src"
  else
    if [[ -e "$dst" || -L "$dst" ]]; then
      backup_target "$dst"
    fi
    if [[ -d "$src" ]]; then
      run_cmd cp -R "$src" "$dst"
    else
      run_cmd cp "$src" "$dst"
    fi
    ok "Copied: $dst"
  fi
}

log "Deploying terminal configurations (mode: $MODE)..."
deploy_item "zsh/.zshrc"                        "$HOME/.zshrc"
deploy_item "config/ghostty/config"             "$HOME/.config/ghostty/config"
deploy_item "config/starship.toml"              "$HOME/.config/starship.toml"
deploy_item "config/fastfetch/config.jsonc"     "$HOME/.config/fastfetch/config.jsonc"
deploy_item "config/shell/startup.sh"           "$HOME/.config/shell/startup.sh"
deploy_item "config/yazi/theme.toml"            "$HOME/.config/yazi/theme.toml"
deploy_item "config/yazi/yazi.toml"             "$HOME/.config/yazi/yazi.toml"
deploy_item "share/terminal-pokemon"            "$HOME/.local/share/terminal-pokemon"

# Ensure startup script is executable
run_cmd chmod +x "$REPO_DIR/config/shell/startup.sh"
if [[ "$MODE" == "copy" ]] && [[ -f "$HOME/.config/shell/startup.sh" ]]; then
  run_cmd chmod +x "$HOME/.config/shell/startup.sh"
fi

# 6. Warn if Ghostty's macOS Application Support config has active overrides
APP_SUPPORT_GHOSTTY="$HOME/Library/Application Support/com.mitchellh.ghostty/config.ghostty"
if [[ -f "$APP_SUPPORT_GHOSTTY" ]]; then
  if grep -qvE '^\s*(#|$)' "$APP_SUPPORT_GHOSTTY"; then
    warn "Non-comment lines found in '$APP_SUPPORT_GHOSTTY' — Ghostty loads it after ~/.config/ghostty/config and it may override settings."
  fi
fi

# 7. Ensure zsh is login shell
if [[ "${SHELL:-}" != */zsh ]] && command -v zsh >/dev/null 2>&1; then
  ZSH_PATH="$(command -v zsh)"
  warn "Current login shell is '${SHELL:-unknown}'. Run: chsh -s '$ZSH_PATH'"
fi

# 8. Post-install verification
if [[ "$DRY_RUN" == false ]] && [[ -x "$REPO_DIR/verify.sh" ]]; then
  log "Running verification suite..."
  "$REPO_DIR/verify.sh" --installed
fi

ok "Terminal setup complete! Open Ghostty (or reload config with Cmd+Shift+,)."
