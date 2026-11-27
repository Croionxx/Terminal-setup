# macOS + Ghostty Terminal Setup

A fast, reproducible, Catppuccin Mocha–themed terminal environment for **macOS + Ghostty**, built for both **aesthetics** and **daily CLI performance**.

![macOS + Ghostty Terminal Preview](assets/preview.jpg)

## What's Included

### Aesthetics
- **Ghostty** (`config/ghostty/config`) — GPU-accelerated (Metal) terminal with Catppuccin Mocha, `JetBrainsMono NFM` (size 14, `font-thicken`), translucent glass blur (`background-opacity = 0.92`, `background-blur = 20`), transparent macOS titlebar, balanced padding, and dimmed unfocused splits.
- **Starship** (`config/starship.toml`) — Powerline Catppuccin Mocha prompt with OS badge, truncated directory icons, Git branch/status, runtime versions, command duration, and timestamp.
- **Startup Dashboard** (`config/shell/startup.sh` + `config/fastfetch/config.jsonc` + `share/terminal-pokemon/`) — Displays a random ANSI Pokémon sprite (182 bundled sprites, no internet needed) alongside a centered Fastfetch system summary once per interactive session.
- **Yazi** (`config/yazi/`) — Catppuccin Mocha terminal file manager with image preview & `yy` shell wrapper (cd on exit).
- **bat** — Syntax-highlighted `cat` replacement using the built-in `Catppuccin Mocha` theme.

### Performance & Productivity
- **Zsh + Oh My Zsh** (`zsh/.zshrc`) — Async `zsh-autosuggestions`, `zsh-syntax-highlighting`, ~80ms interactive startup.
- **eza** — Icon-aware `ls`, `l`, `la`, and `tree` replacements with Git status.
- **zoxide** — Frecency-based smart `cd` (`z`).
- **fzf** — Fuzzy history (`Ctrl-R`), file (`Ctrl-T`), and directory (`Alt-C`) bindings.
- **ripgrep (`rg`) & fd** — Fast `grep` and `find` replacements.

## Quick Install (Fresh or Existing macOS)

```bash
git clone https://github.com/Croionxx/Terminal-setup.git
cd Terminal-setup
chmod +x install.sh verify.sh
./install.sh
```

> **Prerequisite:** If Xcode Command Line Tools are not installed yet, run `xcode-select --install` first (or `./install.sh` will prompt you to trigger it).

### Installer Options
- `./install.sh` — Installs Homebrew packages (`Brewfile`), Oh My Zsh + plugins, symlinks configs (backing up any existing files to `~/.config/terminal-setup-backups/`), and runs `./verify.sh`.
- `./install.sh --copy` — Copies configs instead of symlinking (standalone install).
- `./install.sh --skip-brew` — Deploys configs & Zsh plugins without running Homebrew.
- `./install.sh --update` — Fast-forwards Oh My Zsh and custom Zsh plugins.
- `./install.sh --dry-run` — Previews every action without changing anything.

## Verification

Run at any time to check tools, Ghostty config validity, font presence, Zsh startup, and secret hygiene:

```bash
./verify.sh --installed
```

## Security & Local Overrides

This repository is designed to be safe to host publicly:
- No tokens, API keys, SSH keys, `.gitconfig`, shell history, or hardcoded `/Users/<username>` paths are included.
- Put machine-specific exports, work tokens, or private aliases in `~/.zshrc.local` and `~/.zprofile` (see `zsh/.zprofile.example`), both of which are ignored by git and never tracked.
- `verify.sh` runs `gitleaks` and path/secret checks to prevent accidental leaks before pushing.

## Using With an AI Agent

Point your coding agent to [`AGENTS.md`](./AGENTS.md) — it contains the full architectural map, failure-prevention rules, and verification commands to rebuild or customize this environment automatically.
