#!/usr/bin/env zsh
# Terminal Pokemon + Fastfetch startup greeting (left sprite, centered system info)

POKEMON_DIR="$HOME/.local/share/terminal-pokemon"
MANIFEST="$POKEMON_DIR/manifest.tsv"
STATE_DIR="$HOME/.config/term-state"
mkdir -p "$STATE_DIR"
LAST_FILE="$STATE_DIR/last_pokemon.txt"

if [[ ! -s "$MANIFEST" ]]; then
  exit 0
fi

REQUESTED="${1:-}"
LAST_POKE=""
if [[ -f "$LAST_FILE" ]]; then
  LAST_POKE=$(tr -d '[:space:]' < "$LAST_FILE" 2>/dev/null || true)
fi

# Pick Pokemon entry (slug \t name \t category \t dex)
ENTRY=""
if [[ -n "$REQUESTED" ]]; then
  ENTRY=$(grep -m1 "^${REQUESTED}	" "$MANIFEST" 2>/dev/null || true)
fi

if [[ -z "$ENTRY" ]]; then
  MANIFEST_ROWS=()
  while IFS= read -r line; do
    [[ -n "$line" ]] && MANIFEST_ROWS+=("$line")
  done < "$MANIFEST"

  CANDIDATES=()
  for line in "${MANIFEST_ROWS[@]}"; do
    slug="${line%%	*}"
    if [[ "$slug" != "$LAST_POKE" ]]; then
      CANDIDATES+=("$line")
    fi
  done
  if [[ ${#CANDIDATES[@]} -eq 0 ]]; then
    CANDIDATES=("${MANIFEST_ROWS[@]}")
  fi
  ENTRY="${CANDIDATES[$(( RANDOM % ${#CANDIDATES[@]} + 1 ))]}"
fi

IFS=$'\t' read -r CHOSEN DISPLAY_NAME CATEGORY DEX_NUM <<< "$ENTRY"
printf '%s' "$CHOSEN" > "$LAST_FILE"

ART_FILE="$POKEMON_DIR/${CHOSEN}.txt"
if [[ ! -f "$ART_FILE" ]]; then
  exit 0
fi

FF_TMP="$(mktemp "${TMPDIR:-/tmp}/ff-out.XXXXXX")"
trap 'rm -f "$FF_TMP"' EXIT

if command -v fastfetch >/dev/null 2>&1 && [[ -f "$HOME/.config/fastfetch/config.jsonc" ]]; then
  fastfetch --logo none --pipe false -c "$HOME/.config/fastfetch/config.jsonc" > "$FF_TMP" 2>/dev/null || true
fi

COLS="${COLUMNS:-$(tput cols 2>/dev/null || echo 120)}"

python3 - "$ART_FILE" "$FF_TMP" "$DISPLAY_NAME" "$CATEGORY" "$DEX_NUM" "$COLS" <<'PY'
import os
import re
import sys

art_path, ff_path, name, category, dex, cols_arg = sys.argv[1:7]

try:
    cols = os.get_terminal_size().columns
except OSError:
    cols = int(cols_arg) if cols_arg.isdigit() else 120

ANSI_RE = re.compile(r"\x1b(?:\[[0-9;?]*[ -/]*[@-~]|\][^\x07\x1b]*(?:\x07|\x1b\\))")

def vis_len(s: str) -> int:
    return len(ANSI_RE.sub("", s))

with open(art_path, "r", encoding="utf-8") as f:
    art_lines = [ln.rstrip("\n") for ln in f]

while art_lines and not vis_len(art_lines[0]):
    art_lines.pop(0)
while art_lines and not vis_len(art_lines[-1]):
    art_lines.pop()

art_w = max((vis_len(ln) for ln in art_lines), default=0)

# Style label in Catppuccin Mocha colors
if "Shiny" in category:
    color = "\033[1;38;2;249;226;175m"  # yellow bold
    badge = f"★ #{int(dex):03d} {name} · {category} ★"
elif any(k in category for k in ("Legendary", "Mythical", "Mega", "Primal", "Origin", "Crowned", "Ultra", "Fusion")):
    color = "\033[1;38;2;250;179;135m"  # peach bold
    badge = f"✦ #{int(dex):03d} {name} · {category} ✦"
else:
    color = "\033[1;38;2;203;166;247m"  # mauve bold
    badge = f"✦ #{int(dex):03d} {name} · {category} ✦"

label_pad = max(0, (art_w - len(badge)) // 2)
art_lines.append("")
art_lines.append(f"{' ' * label_pad}{color}{badge}\033[0m")

left_w = max((vis_len(ln) for ln in art_lines), default=0)

ff_lines = []
if os.path.exists(ff_path):
    with open(ff_path, "r", encoding="utf-8", errors="ignore") as f:
        ff_lines = [ln.rstrip("\n") for ln in f if ln.strip()]

ff_w = max((vis_len(ln) for ln in ff_lines), default=0)
left_margin = 2

print()
if ff_lines and (left_margin + left_w + 4 + ff_w) <= cols:
    # Center Fastfetch block in the terminal while keeping Pokemon on the left
    center_col = max(0, (cols - ff_w) // 2)
    ff_col = max(left_margin + left_w + 4, center_col)
    if ff_col + ff_w > cols:
        ff_col = max(left_margin + left_w + 4, cols - ff_w)

    top_pad = max(0, (len(art_lines) - len(ff_lines)) // 2)
    total_rows = max(len(art_lines), top_pad + len(ff_lines))
    for i in range(total_rows):
        art_part = art_lines[i] if i < len(art_lines) else ""
        ff_idx = i - top_pad
        ff_part = ff_lines[ff_idx] if 0 <= ff_idx < len(ff_lines) else ""
        if ff_part:
            gap = max(1, ff_col - left_margin - vis_len(art_part))
            print(f"{' ' * left_margin}{art_part}\033[0m{' ' * gap}{ff_part}\033[0m")
        else:
            print(f"{' ' * left_margin}{art_part}\033[0m")
else:
    # Narrow terminal fallback: stack Pokemon then Fastfetch centered
    for ln in art_lines:
        print(f"{' ' * left_margin}{ln}\033[0m")
    if ff_lines:
        print()
        pad = max(left_margin, (cols - ff_w) // 2)
        for ln in ff_lines:
            print(f"{' ' * pad}{ln}\033[0m")
print()
PY
