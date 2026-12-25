#!/bin/bash
# Set up a Python dev environment on Ubuntu, Debian (including WSL2) or macOS.
# Safe to rerun. Works with the Bash 3.2 that ships with macOS.

set -euo pipefail
exec 2>&1 # send everything to stdout, so one stream shows every step

REPO=$(cd "$(dirname "$0")" && pwd)
TMP=$(mktemp -d)
ORIGINAL_PATH=$PATH
export PATH="$HOME/.local/bin:$PATH" # where uv and Claude Code are installed

STEP="0/7 Platform check"
COMMAND=""
SUMMARY=""
APT_UPDATED=no

# --- Output -------------------------------------------------------------------

step() { # step "1/7 Name"
  STEP=$1
  printf '\n[%s] %s\n' "${1%% *}" "${1#* }"
}

run() { # print a command, then execute it
  COMMAND=$*
  printf '  $ %s\n' "$COMMAND"
  "$@"
  COMMAND=""
}

note() { # note installed|current|updated|skipped|warning|next "text"
  local line
  line=$(printf '  %-10s %s' "$1" "$2")
  echo "$line"
  SUMMARY="$SUMMARY$line"$'\n'
}

die() {
  COMMAND=$1
  exit 1
}

finish() { # runs on every exit
  rm -rf "$TMP"
  if [ "$1" -eq 0 ]; then
    printf '\nSummary\n%s' "$(printf '%s' "$SUMMARY" | sort -s -k1,1)"
    printf '\n\nDone. Open a new terminal to use the new commands.\n'
  else
    printf '\nFAILED at step [%s]: %s\n' "$STEP" "${COMMAND:-$2}"
  fi
}
trap 'finish $? "$BASH_COMMAND"' EXIT

# --- Installing ---------------------------------------------------------------

has() { command -v "$1" >/dev/null 2>&1; }

run_installer() { # download an official install script, then run it
  run curl -fsSL "$1" -o "$TMP/install.sh"
  run bash "$TMP/install.sh"
}

apt_install() {
  if [ "$APT_UPDATED" = no ]; then
    run sudo apt-get update
    APT_UPDATED=yes
  fi
  run sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y "$@" # never open dialogs
}

package() { # package COMMAND APT_NAME BREW_NAME
  if has "$1"; then
    note skipped "$1 (already installed)"
    return
  fi
  if [ "$OS" = macos ]; then run brew install "$3"; else apt_install "$2"; fi
  note installed "$1"
}

uv_tool() { # uv_tool COMMAND PACKAGE
  if has "$1"; then
    note skipped "$1 (already installed)"
  else
    run uv tool install "$2"
    note installed "$1"
  fi
}

add_apt_repo() { # add_apt_repo NAME KEY_FILE KEY_URL REPO_URL SUITE COMPONENT
  if grep -rqsF "$4" /etc/apt/sources.list /etc/apt/sources.list.d; then return; fi
  printf 'Types: deb\nURIs: %s\nSuites: %s\nComponents: %s\nArchitectures: %s\nSigned-By: %s\n' \
    "$4" "$5" "$6" "$(dpkg --print-architecture)" "/etc/apt/keyrings/$2" >"$TMP/$1.sources"
  run curl -fsSL "$3" -o "$TMP/$2"
  run sudo install -D -m 644 "$TMP/$2" "/etc/apt/keyrings/$2"
  run sudo install -D -m 644 "$TMP/$1.sources" "/etc/apt/sources.list.d/$1.sources"
  APT_UPDATED=no
}

# --- Configuration files ------------------------------------------------------

update_file() { # update_file NEW DESTINATION: back up, then replace if different
  if cmp -s "$1" "$2"; then
    note skipped "$2 (up to date)"
    return
  fi
  run mkdir -p "$(dirname "$2")"
  if [ -e "$2" ]; then
    run cp -p "$2" "$2.backup-$(date +%Y%m%d-%H%M%S)"
  fi
  run cp "$1" "$2"
  note updated "$2"
}

merge_json() { # merge_json OURS DESTINATION: add what is missing, keep user values
  if uv run --quiet --no-project python - "$1" "$2" >"$TMP/merged.json" <<'PYTHON'; then
import json, pathlib, sys

def merge(user, ours):
    for key, value in ours.items():
        if key not in user:
            user[key] = value
        elif isinstance(user[key], dict) and isinstance(value, dict):
            merge(user[key], value)
        elif isinstance(user[key], list) and isinstance(value, list):
            user[key] += [item for item in value if item not in user[key]]

ours_path, user_path = map(pathlib.Path, sys.argv[1:])
ours = json.loads(ours_path.read_text("utf-8"))
text = user_path.read_text("utf-8") if user_path.exists() else ""
try:
    user = json.loads(text or "{}")
    before = json.dumps(user)
    merge(user, ours)
except (ValueError, AttributeError, TypeError) as error:
    sys.exit(f"  cannot merge {user_path}: {error}")
if json.dumps(user) == before:
    sys.stdout.write(text)
else:
    print(json.dumps(user, indent=2, ensure_ascii=False))
PYTHON
    update_file "$TMP/merged.json" "$2"
  else
    note warning "$2 is not plain JSON, so it was left alone; add the settings from $1 yourself"
    cat "$1"
  fi
}

update_claude_md() { # replace our marked block, or append it
  local file="$HOME/.claude/CLAUDE.md" block="$REPO/claude/CLAUDE.md" start=no end=no
  if grep -qsF '<!-- dev-env:start -->' "$file"; then start=yes; fi
  if grep -qsF '<!-- dev-env:end -->' "$file"; then end=yes; fi

  if [ "$start$end" = yesyes ]; then
    awk -v block="$block" '
      /<!-- dev-env:start -->/ { while ((getline line < block) > 0) print line; skip = 1 }
      !skip { print }
      /<!-- dev-env:end -->/ { skip = 0 }
    ' "$file" >"$TMP/CLAUDE.md"
  elif [ "$start$end" = nono ]; then
    if [ -s "$file" ]; then
      { cat "$file"; echo; cat "$block"; } >"$TMP/CLAUDE.md"
    else
      cp "$block" "$TMP/CLAUDE.md"
    fi
  else
    note warning "$file has only one dev-env marker, so it was left alone"
    return
  fi
  update_file "$TMP/CLAUDE.md" "$file"
}

# --- Steps --------------------------------------------------------------------

check_platform() { # sets OS and WSL
  WSL=no
  ID=unknown
  # shellcheck source=/dev/null
  if [ -r /etc/os-release ]; then . /etc/os-release; fi # sets ID and VERSION_CODENAME

  if [ "$(uname -s)" = Darwin ]; then
    OS=macos
  elif [ "$ID" = ubuntu ] || [ "$ID" = debian ]; then
    OS=linux
    if grep -qi microsoft /proc/version; then WSL=yes; fi
    # Minimal containers run as root without sudo.
    if [ "$(id -u)" -eq 0 ] && ! has sudo; then sudo() { "$@"; }; fi
  else
    die "unsupported platform; nothing was installed (needs Ubuntu, Debian or macOS)"
  fi
  echo "Platform: $OS (WSL: $WSL)"
}

load_brew() {
  local brew
  for brew in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if ! has brew && [ -x "$brew" ]; then eval "$("$brew" shellenv)"; fi
  done
}

install_base_tools() {
  if [ "$OS" = macos ]; then
    load_brew
    if has brew; then
      note skipped "Homebrew (already installed)"
    else
      run_installer https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh
      load_brew
      note installed "Homebrew"
      note next "add Homebrew to your shell profile: eval \"\$($(command -v brew) shellenv)\""
    fi
  fi
  package git git git
  package curl curl curl
  package whiptail whiptail newt
}

install_uv() {
  if ! has uv; then
    run_installer https://astral.sh/uv/install.sh
    note installed "$(uv --version)"
  elif has brew && brew list uv >/dev/null 2>&1; then
    run brew upgrade uv
    note current "$(uv --version)"
  elif [ -f "${XDG_CONFIG_HOME:-$HOME/.config}/uv/uv-receipt.json" ]; then
    run uv self update
    note current "$(uv --version)"
  else
    note warning "uv at $(command -v uv) was installed another way; upgrade it yourself"
  fi
}

install_python() {
  run uv python install --upgrade
  note current "$(uv run --no-project python --version)"
}

install_ruff_and_ty() {
  local tool bin first installed
  bin=$(uv tool dir --bin)
  installed=$(uv tool list 2>/dev/null)
  for tool in ruff ty; do
    if grep -q "^$tool " <<<"$installed"; then
      run uv tool upgrade "$tool"
      note current "$("$bin/$tool" --version)"
    elif [ -e "$bin/$tool" ]; then
      note warning "$bin/$tool was not installed by uv; upgrade it yourself"
    else
      run uv tool install "$tool"
      note installed "$("$bin/$tool" --version)"
    fi
    first=$(PATH=$ORIGINAL_PATH command -v "$tool" || true)
    if [ -n "$first" ] && [ "$first" != "$bin/$tool" ]; then
      note warning "another $tool comes first on your PATH: $first"
    fi
  done
}

install_claude() {
  local installed
  if has claude; then
    note skipped "Claude Code (already installed)"
  else
    run_installer https://claude.ai/install.sh
    note installed "Claude Code"
  fi

  installed=$(claude plugin list)
  add_plugin astral astral-sh astral-sh/agent-plugins
  add_plugin docker-skills docker docker/skills
  add_plugin security-guidance claude-plugins-official anthropics/claude-plugins-official
}

add_plugin() { # add_plugin PLUGIN MARKETPLACE REPOSITORY
  case $installed in
    *"$1@$2"*) note skipped "plugin $1 (already installed)" ;;
    *)
      run claude plugin install "$1" --marketplace "$3"
      note installed "plugin $1"
      ;;
  esac
}

copy_configuration() {
  local ruff="$HOME/.config/ruff/ruff.toml"
  update_claude_md
  merge_json "$REPO/claude/settings.json" "$HOME/.claude/settings.json"
  update_file "$REPO/claude/python-format.sh" "$HOME/.claude/hooks/python-format.sh"
  update_file "$REPO/claude/numpy-docstrings/SKILL.md" "$HOME/.claude/skills/numpy-docstrings/SKILL.md"
  if [ -e "$ruff" ] && ! cmp -s "$REPO/config/ruff.toml" "$ruff"; then
    note warning "$ruff is your own, so it was kept; ours is $REPO/config/ruff.toml"
  else
    update_file "$REPO/config/ruff.toml" "$ruff"
  fi
}

install_optional_tools() {
  local choices choice
  if [ ! -t 0 ]; then
    note skipped "optional tools (no terminal for the menu)"
    return
  fi
  if ! choices=$(whiptail --title "Optional tools" --separate-output --checklist \
    "Space selects, Enter confirms, Esc skips" 22 70 14 \
    docker "Containers" OFF \
    vscode "Editor, with extensions and settings" OFF \
    jq "JSON processor" OFF \
    ripgrep "Fast text search (rg)" OFF \
    fd "Fast file search" OFF \
    fzf "Fuzzy finder" OFF \
    bat "cat with syntax highlighting" OFF \
    tree "Directory tree" OFF \
    htop "Process viewer" OFF \
    tmux "Terminal multiplexer" OFF \
    gh "GitHub CLI" OFF \
    shellcheck "Shell script linter" OFF \
    prek "Git hooks (runs pre-commit configs)" OFF \
    betterleaks "Secret scanner" OFF \
    2>&1 >/dev/tty); then
    note skipped "optional tools (menu cancelled)"
    return
  fi

  for choice in $choices; do
    printf '\n  %s\n' "$choice"
    case $choice in
      docker) install_docker ;;
      vscode) install_vscode ;;
      gh) install_gh ;;
      ripgrep) package rg ripgrep ripgrep ;;
      fd)
        package fd fd-find fd
        link_command fdfind fd
        ;;
      bat)
        package bat bat bat
        link_command batcat bat
        ;;
      prek) uv_tool prek prek ;;
      betterleaks) uv_tool betterleaks betterleaks-cli ;;
      *) package "$choice" "$choice" "$choice" ;;
    esac
  done
}

link_command() { # Ubuntu and Debian rename fd and bat; link the usual name
  if ! has "$2" && has "$1"; then
    run mkdir -p "$HOME/.local/bin"
    run ln -s "$(command -v "$1")" "$HOME/.local/bin/$2"
  fi
}

install_docker() {
  if docker --version >/dev/null 2>&1 || [ -d /Applications/Docker.app ]; then
    note skipped "docker (already installed)"
    return
  fi
  if [ "$OS" = macos ]; then
    run brew install --cask docker-desktop
  else
    add_apt_repo docker docker.asc "https://download.docker.com/linux/$ID/gpg" \
      "https://download.docker.com/linux/$ID" "$VERSION_CODENAME" stable
    apt_install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
    note next "to use docker without sudo (this grants root access): sudo usermod -aG docker \$USER"
  fi
  note installed "docker"
}

install_gh() {
  if [ "$OS" = linux ] && ! has gh; then
    add_apt_repo github-cli githubcli-archive-keyring.gpg \
      https://cli.github.com/packages/githubcli-archive-keyring.gpg \
      https://cli.github.com/packages stable main
  fi
  package gh gh gh
}

install_vscode() {
  local app="/Applications/Visual Studio Code.app" code=code
  if [ "$WSL" = yes ] && ! has code; then
    note next "in Windows: winget install Microsoft.VisualStudioCode"
    note next "in Windows: code --install-extension ms-vscode-remote.remote-wsl, then rerun this script"
    return
  elif has code || [ -d "$app" ]; then
    note skipped "VS Code (already installed)"
  elif [ "$OS" = macos ]; then
    run brew install --cask visual-studio-code
    note installed "VS Code"
  else
    add_apt_repo vscode microsoft.asc https://packages.microsoft.com/keys/microsoft.asc \
      https://packages.microsoft.com/repos/code stable main
    apt_install code
    note installed "VS Code"
  fi
  if ! has code; then code="$app/Contents/Resources/app/bin/code"; fi

  local extension wanted installed
  # One list: the extensions the project template recommends.
  wanted=$(sed -n 's/^ *"\([^" ]*\.[^" ]*\)",*$/\1/p' "$REPO/templates/.vscode/extensions.json")
  installed=$("$code" --list-extensions)
  for extension in $wanted; do
    if ! grep -qix "$extension" <<<"$installed"; then run "$code" --install-extension "$extension"; fi
  done
  for extension in GitHub.copilot-chat GitHub.copilot; do
    if grep -qix "$extension" <<<"$installed"; then run "$code" --uninstall-extension "$extension"; fi
  done
  note installed "VS Code extensions"

  if [ "$WSL" = yes ]; then
    note next "in VS Code, run Preferences: Open User Settings (JSON) and add config/vscode-settings.json:"
    cat "$REPO/config/vscode-settings.json"
  elif [ "$OS" = macos ]; then
    merge_json "$REPO/config/vscode-settings.json" "$HOME/Library/Application Support/Code/User/settings.json"
  else
    merge_json "$REPO/config/vscode-settings.json" "$HOME/.config/Code/User/settings.json"
  fi
}

# --- Main ---------------------------------------------------------------------

cd "$REPO"
check_platform
step "1/7 Base tools"
install_base_tools

step "2/7 uv"
install_uv

step "3/7 Python"
install_python

step "4/7 Ruff and ty"
install_ruff_and_ty

step "5/7 Claude Code and plugins"
install_claude

step "6/7 Configuration"
copy_configuration

step "7/7 Optional tools"
install_optional_tools
