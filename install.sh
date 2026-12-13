#!/usr/bin/env bash
set -euo pipefail

TARGET_HOME="${TARGET_HOME:-$HOME}"
REPO_TAR_URL="https://github.com/lehieira/My-Shell/archive/refs/heads/main.tar.gz"
SKIP_PACKAGE_INSTALL=0
SKIP_FONT=0
SKIP_IDE_SETTINGS=0
DRY_RUN=0
SKIP_COMMAND_PROBE="${SKIP_COMMAND_PROBE:-0}"

log_step() { printf '\033[36m[My-Shell]\033[0m %s\n' "$1"; }
log_ok()   { printf '  \033[32m[OK]\033[0m %s\n' "$1"; }
log_warn() { printf '  \033[33m[WARN]\033[0m %s\n' "$1"; }

run_sudo() {
  if [[ "$(id -u)" -eq 0 ]]; then
    "$@"
  elif command -v sudo >/dev/null 2>&1; then
    sudo "$@"
  else
    "$@"
  fi
}

backup_if_exists_diff() {
  local src="$1"
  local dst="$2"
  if [[ "$DRY_RUN" == "1" ]] || [[ ! -f "$dst" ]]; then
    return
  fi
  if cmp -s "$src" "$dst"; then
    return
  fi
  local stamp
  stamp="$(date +%Y%m%d-%H%M%S)"
  cp "$dst" "${dst}.bak.${stamp}"
  log_ok "Backed up $(basename "$dst") -> $(basename "$dst").bak.${stamp}"
}

backup_file_now() {
  local target="$1"
  if [[ "$DRY_RUN" == "1" ]] || [[ ! -f "$target" ]]; then
    return
  fi
  local stamp
  stamp="$(date +%Y%m%d-%H%M%S)"
  cp "$target" "${target}.bak.${stamp}"
  log_ok "Backed up $(basename "$target") -> $(basename "$target").bak.${stamp}"
}

merge_marked_block() {
  local target_file="$1"
  local start_marker="$2"
  local end_marker="$3"
  local block_content="$4"

  if [[ "$DRY_RUN" == "1" ]]; then
    log_step "[DryRun] Would update $target_file"
    return
  fi

  mkdir -p "$(dirname "$target_file")"
  if [[ ! -f "$target_file" ]]; then
    printf '%s\n' "$block_content" > "$target_file"
    log_ok "Created $target_file"
    return
  fi

  # Strip both current My-Shell block and legacy Better-Skill block cleanly
  local tmp_out
  tmp_out="$(mktemp)"
  awk -v s1="$start_marker" -v e1="$end_marker" \
      -v s2="# >>> Better-Skill Oh My Posh >>>" -v e2="# <<< Better-Skill Oh My Posh <<<" '
    $0 == s1 || $0 == s2 { skip=1; next }
    $0 == e1 || $0 == e2 { skip=0; next }
    !skip { print }
  ' "$target_file" > "$tmp_out"

  local tmp_final
  tmp_final="$(mktemp)"
  awk '{ lines[NR]=$0 } END {
    last=NR
    while (last > 0 && lines[last] ~ /^[[:space:]]*$/) last--
    for (i=1; i<=last; i++) print lines[i]
  }' "$tmp_out" > "$tmp_final"

  if [[ -s "$tmp_final" ]]; then
    printf '\n%s\n' "$block_content" >> "$tmp_final"
  else
    printf '%s\n' "$block_content" > "$tmp_final"
  fi

  if ! cmp -s "$target_file" "$tmp_final"; then
    backup_file_now "$target_file"
    mv "$tmp_final" "$target_file"
    log_ok "Merged Oh My Posh block into $target_file"
  else
    rm -f "$tmp_final"
    log_ok "Profile already up to date: $target_file"
  fi
  rm -f "$tmp_out"
}

merge_ide_json_settings() {
  local settings_path="$1"
  local parent_dir
  parent_dir="$(dirname "$settings_path")"
  if [[ ! -d "$parent_dir" ]] || [[ "$DRY_RUN" == "1" ]]; then
    return
  fi

  local has_pwsh="false"
  if [[ "$SKIP_COMMAND_PROBE" != "1" ]] && command -v pwsh >/dev/null 2>&1; then
    has_pwsh="true"
  fi

  local py_cmd=""
  if command -v python3 >/dev/null 2>&1 && python3 -c "import json" >/dev/null 2>&1; then
    py_cmd="python3"
  elif command -v python >/dev/null 2>&1 && python -c "import json" >/dev/null 2>&1; then
    py_cmd="python"
  fi

  if [[ -n "$py_cmd" ]]; then
    local py_settings_path="$settings_path"
    if command -v cygpath >/dev/null 2>&1; then
      py_settings_path="$(cygpath -w "$settings_path")"
    fi
    backup_file_now "$settings_path"
    "$py_cmd" - "$py_settings_path" "$has_pwsh" <<'PYEOF'
import json, os, re, sys
path, has_pwsh = sys.argv[1], sys.argv[2] == "true"
data = {}
if os.path.exists(path):
    with open(path, "r", encoding="utf-8") as f:
        raw = f.read().strip()
    if raw:
        cleaned = re.sub(r"(?m)^\s*//.*$", "", raw)
        try:
            data = json.loads(cleaned)
        except Exception:
            sys.exit(0)
data["terminal.integrated.fontFamily"] = "FiraCode Nerd Font"
if has_pwsh:
    data["terminal.integrated.defaultProfile.linux"] = "pwsh"
with open(path, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2, ensure_ascii=False)
    f.write("\n")
PYEOF
    log_ok "Merged IDE terminal settings -> $settings_path"
  fi
}

install_unix_packages() {
  local os_id="unknown"
  if [[ -f /etc/os-release ]]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    os_id="${ID:-unknown}"
  fi

  log_step "Installing dependencies (curl, git, unzip, fontconfig) for distro: $os_id"
  if command -v apt-get >/dev/null 2>&1; then
    run_sudo env DEBIAN_FRONTEND=noninteractive apt-get update -qq </dev/null
    run_sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq curl git unzip fontconfig ca-certificates tar </dev/null
  elif command -v dnf >/dev/null 2>&1; then
    run_sudo dnf install -y curl git unzip fontconfig ca-certificates tar </dev/null
  elif command -v pacman >/dev/null 2>&1; then
    run_sudo pacman -Sy --noconfirm --needed curl git unzip fontconfig tar </dev/null
  elif command -v apk >/dev/null 2>&1; then
    run_sudo apk add --no-cache curl git unzip fontconfig ca-certificates tar bash </dev/null
  elif [[ "$(uname -s)" == "Darwin" ]] && command -v brew >/dev/null 2>&1; then
    brew install git curl </dev/null
  fi

  local bin_dir="$TARGET_HOME/.local/bin"
  if [[ "$(id -u)" -eq 0 ]] && [[ -d /usr/local/bin ]]; then
    bin_dir="/usr/local/bin"
  fi
  mkdir -p "$bin_dir"

  # Oh My Posh
  if ! command -v oh-my-posh >/dev/null 2>&1 && [[ ! -x "$bin_dir/oh-my-posh" ]] && [[ ! -x "$TARGET_HOME/.local/bin/oh-my-posh" ]]; then
    log_step "Installing Oh My Posh..."
    curl -fsSL https://ohmyposh.dev/install.sh </dev/null | bash -s -- -d "$bin_dir"
    export PATH="$bin_dir:$PATH"
    log_ok "Installed Oh My Posh -> $bin_dir/oh-my-posh"
  else
    log_ok "Oh My Posh already installed"
  fi

  # FiraCode Nerd Font
  if [[ "$SKIP_FONT" == "0" ]]; then
    local font_dir="$TARGET_HOME/.local/share/fonts/FiraCodeNerdFont"
    if [[ "$(uname -s)" == "Darwin" ]]; then
      font_dir="$TARGET_HOME/Library/Fonts/FiraCodeNerdFont"
    fi
    if [[ ! -d "$font_dir" ]] || [[ -z "$(ls -A "$font_dir" 2>/dev/null || true)" ]]; then
      log_step "Installing FiraCode Nerd Font..."
      local tmp_font
      tmp_font="$(mktemp -d)"
      if curl -fsSL "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/FiraCode.zip" -o "$tmp_font/FiraCode.zip" </dev/null; then
        mkdir -p "$font_dir"
        unzip -qo "$tmp_font/FiraCode.zip" "*.ttf" -d "$font_dir" || true
        if command -v fc-cache >/dev/null 2>&1; then
          fc-cache -f "$font_dir" >/dev/null 2>&1 || true
        fi
        log_ok "Installed FiraCode Nerd Font -> $font_dir"
      else
        log_warn "Could not download FiraCode Nerd Font."
      fi
      rm -rf "$tmp_font"
    else
      log_ok "FiraCode Nerd Font already installed"
    fi
  fi
}

TEMP_BOOTSTRAP=""
cleanup() {
  if [[ -n "$TEMP_BOOTSTRAP" ]] && [[ -d "$TEMP_BOOTSTRAP" ]]; then
    rm -rf "$TEMP_BOOTSTRAP"
  fi
}

main() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --target-home)
        TARGET_HOME="$2"
        shift 2
        ;;
      --skip-package-install)
        SKIP_PACKAGE_INSTALL=1
        shift
        ;;
      --skip-font)
        SKIP_FONT=1
        shift
        ;;
      --skip-ide-settings)
        SKIP_IDE_SETTINGS=1
        shift
        ;;
      --dry-run)
        DRY_RUN=1
        shift
        ;;
      -h|--help)
        cat <<'EOF'
Usage: install.sh [options]
  --target-home <dir>       Target home directory (default: $HOME)
  --skip-package-install    Skip apt/dnf/pacman/brew, Oh My Posh & font downloads
  --skip-font               Skip downloading FiraCode Nerd Font
  --skip-ide-settings       Skip merging VS Code / Antigravity IDE settings.json
  --dry-run                 Print planned actions without writing files
EOF
        exit 0
        ;;
      *)
        echo "Unknown option: $1" >&2
        exit 1
        ;;
    esac
  done

  trap cleanup EXIT

  local script_dir=""
  if [[ -n "${BASH_SOURCE[0]:-}" ]] && [[ -f "${BASH_SOURCE[0]}" ]]; then
    script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  fi

  local source_root="${MY_SHELL_SOURCE_DIR:-$script_dir}"
  if [[ -z "$source_root" ]] || [[ ! -d "$source_root/terminal" ]]; then
    log_step "Bootstrapping My-Shell bundle from GitHub..."
    TEMP_BOOTSTRAP="$(mktemp -d)"
    curl -fsSL "$REPO_TAR_URL" -o "$TEMP_BOOTSTRAP/bundle.tar.gz" </dev/null
    tar -xzf "$TEMP_BOOTSTRAP/bundle.tar.gz" -C "$TEMP_BOOTSTRAP"
    source_root="$(find "$TEMP_BOOTSTRAP" -mindepth 1 -maxdepth 1 -type d | head -n1)"
    if [[ -z "$source_root" ]] || [[ ! -d "$source_root/terminal" ]]; then
      echo "Failed to extract My-Shell bundle." >&2
      exit 1
    fi
  fi

  if [[ "$SKIP_PACKAGE_INSTALL" == "0" ]]; then
    if [[ "$DRY_RUN" == "1" ]]; then
      log_step "[DryRun] Would install distro prerequisites, Oh My Posh, and FiraCode Nerd Font"
    else
      install_unix_packages
    fi
  fi

  local omp_dst="$TARGET_HOME/.config/oh-my-posh/custom.omp.json"
  if [[ "$DRY_RUN" == "1" ]]; then
    log_step "[DryRun] Would copy Oh My Posh theme -> $omp_dst"
  else
    mkdir -p "$(dirname "$omp_dst")"
    backup_if_exists_diff "$source_root/terminal/oh-my-posh/custom.omp.json" "$omp_dst"
    cp "$source_root/terminal/oh-my-posh/custom.omp.json" "$omp_dst"
    log_ok "Installed Oh My Posh theme -> $omp_dst"
  fi

  if [[ "$SKIP_COMMAND_PROBE" != "1" ]] && command -v pwsh >/dev/null 2>&1; then
    local pwsh_prof="$TARGET_HOME/.config/powershell/Microsoft.PowerShell_profile.ps1"
    local pwsh_block
    pwsh_block="$(cat <<'EOF'
# >>> My-Shell Oh My Posh >>>
$env:PATH = "$HOME/.local/bin:$env:PATH"
$ompConfig = [System.IO.Path]::Combine($HOME, '.config', 'oh-my-posh', 'custom.omp.json')
if ((Get-Command oh-my-posh -ErrorAction SilentlyContinue) -and (Test-Path $ompConfig)) {
    oh-my-posh init pwsh --config $ompConfig | Invoke-Expression
}
# <<< My-Shell Oh My Posh <<<
EOF
)"
    merge_marked_block "$pwsh_prof" "# >>> My-Shell Oh My Posh >>>" "# <<< My-Shell Oh My Posh <<<" "$pwsh_block"
  fi

  local bash_block
  bash_block="$(cat <<'EOF'
# >>> My-Shell Oh My Posh >>>
export PATH="$HOME/.local/bin:$PATH"
if command -v oh-my-posh >/dev/null 2>&1 && [ -f "$HOME/.config/oh-my-posh/custom.omp.json" ]; then
  eval "$(oh-my-posh init bash --config "$HOME/.config/oh-my-posh/custom.omp.json")"
fi
# <<< My-Shell Oh My Posh <<<
EOF
)"
  merge_marked_block "$TARGET_HOME/.bashrc" "# >>> My-Shell Oh My Posh >>>" "# <<< My-Shell Oh My Posh <<<" "$bash_block"

  if [[ -f "$TARGET_HOME/.zshrc" ]] || { [[ "$SKIP_COMMAND_PROBE" != "1" ]] && command -v zsh >/dev/null 2>&1; }; then
    local zsh_block
    zsh_block="$(cat <<'EOF'
# >>> My-Shell Oh My Posh >>>
export PATH="$HOME/.local/bin:$PATH"
if command -v oh-my-posh >/dev/null 2>&1 && [ -f "$HOME/.config/oh-my-posh/custom.omp.json" ]; then
  eval "$(oh-my-posh init zsh --config "$HOME/.config/oh-my-posh/custom.omp.json")"
fi
# <<< My-Shell Oh My Posh <<<
EOF
)"
    merge_marked_block "$TARGET_HOME/.zshrc" "# >>> My-Shell Oh My Posh >>>" "# <<< My-Shell Oh My Posh <<<" "$zsh_block"
  fi

  if [[ "$SKIP_IDE_SETTINGS" == "0" ]]; then
    local vscode_settings ag_settings
    if [[ "$(uname -s)" == "Darwin" ]]; then
      vscode_settings="$TARGET_HOME/Library/Application Support/Code/User/settings.json"
      ag_settings="$TARGET_HOME/Library/Application Support/Antigravity/User/settings.json"
    else
      vscode_settings="$TARGET_HOME/.config/Code/User/settings.json"
      ag_settings="$TARGET_HOME/.config/Antigravity/User/settings.json"
    fi
    merge_ide_json_settings "$vscode_settings"
    merge_ide_json_settings "$ag_settings"
  fi

  log_step "Done! Open a new terminal (or run 'source ~/.bashrc' / 'source ~/.zshrc') to enjoy My-Shell."
}

main "$@"
