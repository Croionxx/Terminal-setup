# PATH & Homebrew (Apple Silicon + Intel macOS)
export PATH="$HOME/.local/bin:$PATH"
if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /usr/local/bin/brew ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi

# Oh My Zsh
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="robbyrussell"
ZSH_AUTOSUGGEST_USE_ASYNC=1
plugins=(git zsh-autosuggestions zsh-syntax-highlighting)
if [[ -f "$ZSH/oh-my-zsh.sh" ]]; then
  source "$ZSH/oh-my-zsh.sh"
fi

# Starship prompt (skip on dumb terminals)
if [[ "${TERM:-}" != "dumb" ]] && command -v starship >/dev/null 2>&1; then
  eval "$(starship init zsh)"
fi

# zoxide: smart cd
if command -v zoxide >/dev/null 2>&1; then
  eval "$(zoxide init zsh)"
fi

# fzf key bindings & completion
if [[ "${TERM:-}" != "dumb" ]] && command -v fzf >/dev/null 2>&1; then
  eval "$(fzf --zsh)" 2>/dev/null || true
fi

# bat (cat with Catppuccin Mocha syntax highlighting)
if command -v bat >/dev/null 2>&1; then
  export BAT_THEME="Catppuccin Mocha"
  export BAT_STYLE="plain"
  alias cat="bat"
  alias ccat="command cat"
fi

# eza (modern ls with Nerd Font icons & git status)
if command -v eza >/dev/null 2>&1; then
  alias ls="eza --icons --group-directories-first"
  alias l="eza --long --icons --git"
  alias la="eza --long --all --icons --git"
  alias tree="eza --tree --icons"
fi

# ripgrep / fd convenience aliases
if command -v rg >/dev/null 2>&1; then
  alias grep="rg"
fi
if command -v fd >/dev/null 2>&1; then
  alias find="fd"
fi

# Yazi file manager shell wrapper (changes directory on exit)
if command -v yazi >/dev/null 2>&1; then
  function yy() {
    local tmp cwd
    tmp="$(mktemp -t "yazi-cwd.XXXXXX")"
    yazi "$@" --cwd-file="$tmp"
    if cwd="$(command cat -- "$tmp")" && [[ -n "$cwd" ]] && [[ "$cwd" != "$PWD" ]]; then
      builtin cd -- "$cwd"
    fi
    rm -f -- "$tmp"
  }
fi

# Startup aesthetic dashboard (Pokemon + Fastfetch) once per interactive session
if [[ -o interactive ]] && [[ -z "${TMUX:-}" ]] && [[ "${TERM:-}" != "dumb" ]] && [[ -z "${__TERM_GREETING_SHOWN:-}" ]]; then
  export __TERM_GREETING_SHOWN=1
  if [[ -f "$HOME/.config/shell/startup.sh" ]]; then
    zsh "$HOME/.config/shell/startup.sh"
  fi
fi

# Machine-local, untracked overrides (keep secrets/tokens/private paths here)
if [[ -f "$HOME/.zshrc.local" ]]; then
  source "$HOME/.zshrc.local"
fi
