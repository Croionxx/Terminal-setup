# Agent Rebuild & Maintenance Blueprint (`AGENTS.md`)

This repository is structured so an autonomous coding agent can rebuild the full **macOS + Ghostty** terminal environment on a fresh or existing Mac reliably and without leaking secrets.

## 1. Target Stack Overview

| Layer | Tool | Repo Source | Deployed Target |
| :--- | :--- | :--- | :--- |
| Terminal Emulator | Ghostty (`cask "ghostty"`) | `config/ghostty/config` | `~/.config/ghostty/config` |
| Nerd Font | JetBrainsMono Nerd Font (`cask "font-jetbrains-mono-nerd-font"`) | `Brewfile` | `~/Library/Fonts/JetBrainsMono*NerdFont*.ttf` |
| Shell | Zsh + Oh My Zsh + `zsh-autosuggestions` + `zsh-syntax-highlighting` | `zsh/.zshrc` | `~/.zshrc`, `~/.oh-my-zsh/` |
| Prompt | Starship (`brew "starship"`) | `config/starship.toml` | `~/.config/starship.toml` |
| System Info | Fastfetch (`brew "fastfetch"`) | `config/fastfetch/config.jsonc` | `~/.config/fastfetch/config.jsonc` |
| Startup Greeting | Pokémon sprite + centered Fastfetch | `config/shell/startup.sh`, `share/terminal-pokemon/` | `~/.config/shell/startup.sh`, `~/.local/share/terminal-pokemon/` |
| File Manager | Yazi (`brew "yazi"`) | `config/yazi/{theme,yazi}.toml` | `~/.config/yazi/{theme,yazi}.toml` |
| Fast CLI Tools | `eza`, `bat`, `fzf`, `zoxide`, `ripgrep`, `fd`, `git`, `gh` | `Brewfile` | Homebrew prefix (`/opt/homebrew` or `/usr/local`) |
| Lint & Security | `shellcheck`, `gitleaks` | `Brewfile` | Homebrew prefix |

## 2. Deterministic Rebuild Procedure for Agents

When asked to set up a macOS machine from this repo:

1. **Preflight OS & Xcode CLT**:
   - Confirm `uname -s` is `Darwin`.
   - Confirm `xcode-select -p` succeeds. If missing, stop and ask the user to complete `xcode-select --install` (GUI prompt).
2. **Run the Idempotent Installer**:
   - Inspect first with `./install.sh --dry-run` if the machine already has custom dotfiles.
   - Execute `./install.sh` (or `./install.sh --copy` if the repo directory will be deleted afterward).
   - Existing files at target locations are automatically backed up to `~/.config/terminal-setup-backups/<timestamp>/`.
3. **Edge Cases Already Handled by `install.sh`** (do not bypass these):
   - **Apple Silicon vs Intel**: Checks both `/opt/homebrew/bin/brew` and `/usr/local/bin/brew`.
   - **Manual Ghostty / Font Installs**: If `/Applications/Ghostty.app` or `JetBrainsMono*NerdFont*.ttf` already exists outside Homebrew, `install.sh` skips those casks via `HOMEBREW_BUNDLE_CASK_SKIP` so `brew bundle` will not error.
   - **Non-Interactive Oh My Zsh**: Clones `ohmyzsh`, `zsh-autosuggestions`, and `zsh-syntax-highlighting` with `git clone --depth=1` instead of running `curl | sh` (which prompts for `chsh` and overwrites `~/.zshrc`).
   - **Ghostty Override Shadowing**: On macOS, Ghostty reads `~/Library/Application Support/com.mitchellh.ghostty/config.ghostty` after `~/.config/ghostty/config`. Ensure that file contains only comments (or remove active overrides) if Ghostty looks wrong.
   - **Dumb Terminals**: `zsh/.zshrc` skips `starship init zsh`, `fzf --zsh`, and `startup.sh` when `TERM=dumb`, preventing Starship stderr noise in IDE/agent subshells.
4. **Verify Everything**:
   - Run `./verify.sh --installed` and confirm exit code `0` (`ALL CHECKS PASSED`).

## 3. Security Rules (Public Repository)

- **Never** commit `~/.zshrc.local`, `~/.zprofile`, `~/.gitconfig`, `~/.zsh_history`, `~/.config/term-state/`, API keys, tokens, emails, or hardcoded `/Users/<username>` paths.
- Put any machine-specific environment variables or credentials in `~/.zshrc.local` (sourced automatically at the end of `~/.zshrc`).
- Before committing changes back to this repository, always run `./verify.sh` (which runs `gitleaks` and hardcoded-path checks).
