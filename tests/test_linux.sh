#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INSTALL_SH="$REPO_ROOT/install.sh"

TMP_ROOT="$(mktemp -d)"
trap 'rm -rf "$TMP_ROOT"' EXIT

assert_eq() {
  local expected="$1"
  local actual="$2"
  local label="$3"
  if [[ "$expected" != "$actual" ]]; then
    echo "FAIL [$label]: expected '$expected', got '$actual'" >&2
    exit 1
  fi
}

assert_exists() {
  if [[ ! -e "$1" ]]; then
    echo "FAIL: expected path to exist: $1" >&2
    exit 1
  fi
}

echo "[1/4] Checking bash syntax & My-Shell URL..."
bash -n "$INSTALL_SH"
grep -q "https://github.com/lehieira/My-Shell/archive/refs/heads/main.tar.gz" "$INSTALL_SH" || { echo "FAIL: REPO_TAR_URL mismatch"; exit 1; }

echo "[2/4] Testing piped stdin execution (curl | bash simulation)..."
SANDBOX_PIPE="$TMP_ROOT/sandbox_pipe"
mkdir -p "$SANDBOX_PIPE"
PIPE_OUT="$(cat "$INSTALL_SH" | MY_SHELL_SOURCE_DIR="$REPO_ROOT" SKIP_COMMAND_PROBE=1 bash -s -- --target-home "$SANDBOX_PIPE" --skip-package-install)"
echo "$PIPE_OUT" | grep -q "Done!" || { echo "FAIL: pipe mode did not finish cleanly"; exit 1; }
assert_exists "$SANDBOX_PIPE/.config/oh-my-posh/custom.omp.json"

echo "[3/4] Testing safe merge, legacy Better-Skill block migration, backup & idempotency..."
SANDBOX_HOME="$TMP_ROOT/sandbox_home"
mkdir -p "$SANDBOX_HOME/.config/Code/User"
cat > "$SANDBOX_HOME/.bashrc" <<'EOF'
alias ll="ls -la"

# >>> Better-Skill Oh My Posh >>>
echo "legacy"
# <<< Better-Skill Oh My Posh <<<
EOF
printf '{"editor.tabSize": 2}\n' > "$SANDBOX_HOME/.config/Code/User/settings.json"

SKIP_COMMAND_PROBE=1 bash "$INSTALL_SH" --target-home "$SANDBOX_HOME" --skip-package-install
SKIP_COMMAND_PROBE=1 bash "$INSTALL_SH" --target-home "$SANDBOX_HOME" --skip-package-install

assert_exists "$SANDBOX_HOME/.config/oh-my-posh/custom.omp.json"
grep -q 'alias ll="ls -la"' "$SANDBOX_HOME/.bashrc" || { echo "FAIL: user alias lost"; exit 1; }
if grep -q '>>> Better-Skill Oh My Posh >>>' "$SANDBOX_HOME/.bashrc"; then
  echo "FAIL: legacy Better-Skill marker was not cleaned up" >&2
  exit 1
fi
OMP_COUNT="$(grep -c '>>> My-Shell Oh My Posh >>>' "$SANDBOX_HOME/.bashrc")"
assert_eq "1" "$OMP_COUNT" "idempotent My-Shell Oh My Posh block in .bashrc"
ls "$SANDBOX_HOME"/.bashrc.bak.* >/dev/null 2>&1 || { echo "FAIL: missing .bashrc backup"; exit 1; }

if [[ -e "$SANDBOX_HOME/.config/powershell/Microsoft.PowerShell_profile.ps1" ]]; then
  echo "FAIL: must not create PowerShell profile when pwsh is not installed" >&2
  exit 1
fi

if (command -v python3 >/dev/null 2>&1 && python3 -c "import json" >/dev/null 2>&1) || (command -v python >/dev/null 2>&1 && python -c "import json" >/dev/null 2>&1); then
  grep -q '"editor.tabSize"' "$SANDBOX_HOME/.config/Code/User/settings.json" || { echo "FAIL: VS Code setting lost"; exit 1; }
  grep -q 'FiraCode Nerd Font' "$SANDBOX_HOME/.config/Code/User/settings.json" || { echo "FAIL: VS Code Nerd Font missing"; exit 1; }
fi

echo "[4/4] Testing --skip-ide-settings & --dry-run..."
SANDBOX_SKIP="$TMP_ROOT/sandbox_skip"
mkdir -p "$SANDBOX_SKIP/.config/Code/User"
printf '{"editor.fontSize": 13}\n' > "$SANDBOX_SKIP/.config/Code/User/settings.json"
SKIP_COMMAND_PROBE=1 bash "$INSTALL_SH" --target-home "$SANDBOX_SKIP" --skip-package-install --skip-ide-settings
if grep -q 'FiraCode Nerd Font' "$SANDBOX_SKIP/.config/Code/User/settings.json"; then
  echo "FAIL: --skip-ide-settings still modified settings.json" >&2
  exit 1
fi
DRY_OUT="$(SKIP_COMMAND_PROBE=1 bash "$INSTALL_SH" --target-home "$SANDBOX_SKIP" --dry-run)"
echo "$DRY_OUT" | grep -q "DryRun" || { echo "FAIL: --dry-run did not report DryRun"; exit 1; }

echo "ALL MY-SHELL LINUX TESTS PASSED!"
