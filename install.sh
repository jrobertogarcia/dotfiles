#!/usr/bin/env bash
# ==============================================================================
# Dotfiles Bootstrap Installer
# Supports: Linux (Fedora, Debian/Ubuntu, Arch) and macOS (Apple Silicon / Intel)
# ==============================================================================
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="$HOME/.local/bin"
mkdir -p "$BIN_DIR" "$HOME/.config/zsh"

# Ensure ~/.local/bin is in PATH for this session
export PATH="$BIN_DIR:$PATH"

# Color helpers
BOLD='\033[1m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
NC='\033[0m'

info()    { echo -e "${BLUE}${BOLD}==>${NC} $*"; }
success() { echo -e "${GREEN}${BOLD}✓${NC} $*"; }
warn()    { echo -e "${YELLOW}${BOLD}!${NC} $*"; }
error()   { echo -e "${RED}${BOLD}✗${NC} $*"; exit 1; }

# Helper to check for command
has_cmd() { command -v "$1" >/dev/null 2>&1; }

# Helper to run sudo if available (non-interactive check)
has_sudo() {
  if has_cmd sudo; then
    sudo -n true 2>/dev/null
  else
    return 1
  fi
}

usage() {
  cat << USAGE
Dotfiles Installer

Usage:
  ./install.sh [OPTION]

Options:
  --all             Default. Run full bootstrap (system pkgs, tools, antidote, symlinks, git).
  --links-only      Only create configuration links (with backups). On macOS this
                    adds a loader line to ~/.zshrc instead of replacing it.
  --voxtype-only    Only create Voxtype configuration and systemd override symlinks (Linux).
  --tools-only      Only install CLI utilities and antidote.
  -h, --help        Show this help message.

USAGE
}

MODE="all"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --all)
      MODE="all"
      shift
      ;;
    --links-only|--symlinks)
      MODE="links-only"
      shift
      ;;
    --voxtype-only|--voxtype)
      MODE="voxtype-only"
      shift
      ;;
    --tools-only)
      MODE="tools-only"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      error "Unknown option: $1. Run with --help for available options."
      ;;
  esac
done

info "Starting installation (mode: $MODE) from: $DOTFILES_DIR"

# ------------------------------------------------------------------------------
# 1. System & Architecture Detection
# ------------------------------------------------------------------------------
OS="$(uname -s)"
ARCH="$(uname -m)"

case "$ARCH" in
  x86_64)  ARCH_ALT="amd64" ;;
  aarch64|arm64) ARCH_ALT="arm64" ;;
  *) error "Unsupported architecture: $ARCH" ;;
esac

info "Detected environment: $OS ($ARCH)"

# ------------------------------------------------------------------------------
# Symlinking Functions & Declarative Maps
# ------------------------------------------------------------------------------
backup_and_link() {
  local src="$1"
  local dst="$2"

  mkdir -p "$(dirname "$dst")"

  if [[ -e "$dst" && ! -L "$dst" ]]; then
    local base="${dst}.pre-dotfiles.bak"
    local backup="$base" n=1
    if [[ -e "$backup" || -L "$backup" ]]; then
      base="$base.$(date +%Y%m%d%H%M%S)"
      backup="$base"
      while [[ -e "$backup" || -L "$backup" ]]; do
        backup="$base.$n"
        n=$((n + 1))
      done
    fi
    warn "Backing up $dst to $backup"
    mv "$dst" "$backup"
  fi

  ln -sfn "$src" "$dst"
  success "Linked $dst -> $src"
}

# macOS: ~/.zshrc is owned by Lyft tooling (fnm, aactivator, localdevtools, Rancher
# append their own blocks to it), so keep it a real file and just source ours.
link_zshrc_loader() {
  local rc="$HOME/.zshrc"
  local start="### dotfiles start"
  local end="### dotfiles end"

  if [[ -L "$rc" ]]; then
    warn "$rc is a symlink; replacing it with a real file that sources the dotfiles"
    local target; target="$(readlink "$rc")"
    rm "$rc"
    [[ -f "$target" ]] && cp "$target" "$rc" || touch "$rc"
  fi
  [[ -f "$rc" ]] || touch "$rc"

  if grep -qF "$start" "$rc"; then
    success "Loader already present in $rc"
    return 0
  fi

  [[ -e "$rc.pre-dotfiles.bak" ]] || { cp "$rc" "$rc.pre-dotfiles.bak"; warn "Backed up $rc to $rc.pre-dotfiles.bak"; }

  local tmp; tmp="$(mktemp)"
  {
    echo "$start"
    echo "# Managed by $DOTFILES_DIR/install.sh (do not remove)"
    echo "[[ -f \"$DOTFILES_DIR/zsh/zshrc\" ]] && source \"$DOTFILES_DIR/zsh/zshrc\""
    echo "$end"
    echo
    cat "$rc"
  } > "$tmp"
  cat "$tmp" > "$rc"
  rm -f "$tmp"
  success "Added dotfiles loader to $rc"
}

link_core() {
  info "Linking core shell configuration..."
  if [[ "$OS" == "Darwin" ]]; then
    link_zshrc_loader
  else
    backup_and_link "$DOTFILES_DIR/zsh/zshrc"        "$HOME/.zshrc"
  fi
  backup_and_link "$DOTFILES_DIR/zsh/zsh_plugins.txt"  "$HOME/.zsh_plugins.txt"
  backup_and_link "$DOTFILES_DIR/zsh/aliases.zsh"      "$HOME/.config/zsh/aliases.zsh"
  backup_and_link "$DOTFILES_DIR/zsh/CHEATSHEET.md"    "$HOME/.config/zsh/CHEATSHEET.md"
  backup_and_link "$DOTFILES_DIR/config/starship.toml" "$HOME/.config/starship.toml"
}

link_voxtype() {
  if [[ "$OS" != "Linux" ]]; then
    warn "Voxtype is Linux-only; skipping on $OS"
    return 0
  fi
  info "Linking Voxtype configuration..."
  backup_and_link "$DOTFILES_DIR/config/voxtype/config.toml" "$HOME/.config/voxtype/config.toml"

  if has_cmd systemctl; then
    backup_and_link "$DOTFILES_DIR/systemd/user/voxtype.service.d/override.conf" \
                    "$HOME/.config/systemd/user/voxtype.service.d/override.conf"
    systemctl --user daemon-reload 2>/dev/null || true
  fi
}

link_hammerspoon() {
  if [[ "$OS" != "Darwin" ]]; then
    warn "Hammerspoon is macOS-only; skipping on $OS"
    return 0
  fi
  info "Linking Hammerspoon configuration..."
  backup_and_link "$DOTFILES_DIR/config/hammerspoon/init.lua" "$HOME/.hammerspoon/init.lua"
}

link_agents() {
  local src="$DOTFILES_DIR/config/agents"

  info "Linking agent instructions..."
  if [[ -d "$HOME/.claude" ]]; then
    # CLAUDE.md stays a local file for machine-specific instructions
    backup_and_link "$src/AGENTS.md"          "$HOME/.claude/rules/personal.md"
    backup_and_link "$src/plain.md"           "$HOME/.claude/output-styles/plain.md"
    backup_and_link "$src/code-permalinks.md" "$HOME/.claude/rules/code-permalinks.md"
  else
    warn "~/.claude not found; skipping Claude Code"
  fi

  if [[ -d "$HOME/.gemini/config" ]]; then
    backup_and_link "$src/AGENTS.md"          "$HOME/.gemini/AGENTS.md"
    backup_and_link "$src/plain.md"           "$HOME/.gemini/config/rules/plain.md"
    backup_and_link "$src/code-permalinks.md" "$HOME/.gemini/config/rules/code-permalinks.md"
  else
    warn "~/.gemini/config not found; skipping Antigravity"
  fi
}

# macOS-only extras: Ghostty Option key, Rancher compose plugin, Atuin history import
setup_macos() {
  [[ "$OS" == "Darwin" ]] || return 0
  info "Applying macOS extras..."

  # Option acts as Alt so fzf's Alt+C works (otherwise it types 'ç')
  local gcfg="$HOME/Library/Application Support/com.mitchellh.ghostty/config.ghostty"
  if [[ -d "/Applications/Ghostty.app" ]]; then
    mkdir -p "$(dirname "$gcfg")"
    if ! grep -qE '^[[:space:]]*macos-option-as-alt[[:space:]]*=' "$gcfg" 2>/dev/null; then
      printf '\nmacos-option-as-alt = true\n' >> "$gcfg"
      success "Ghostty: enabled macos-option-as-alt"
    else
      success "Ghostty: macos-option-as-alt already configured"
    fi
  fi

  # Register Rancher Desktop's compose binary as a docker CLI plugin (`docker compose`)
  if [[ -x "$HOME/.rd/bin/docker-compose" ]]; then
    mkdir -p "$HOME/.docker/cli-plugins"
    ln -sfn "$HOME/.rd/bin/docker-compose" "$HOME/.docker/cli-plugins/docker-compose"
    success "Docker: linked compose CLI plugin"
  fi

  # One-time local-only import of existing shell history (no sync account)
  if has_cmd atuin && [[ ! -e "$HOME/.local/share/atuin/history.db" ]]; then
    atuin import auto >/dev/null 2>&1 && success "Atuin: imported existing history" || warn "Atuin import skipped"
  fi
}

if [[ "$MODE" == "voxtype-only" ]]; then
  link_voxtype
  success "Voxtype symlinks established."
  exit 0
fi

if [[ "$MODE" == "links-only" ]]; then
  link_core
  link_voxtype
  link_hammerspoon
  link_agents
  setup_macos
  success "All configuration links established."
  exit 0
fi

# ------------------------------------------------------------------------------
# 2. Package Management & Core Prerequisites
# ------------------------------------------------------------------------------
info "Checking core prerequisites (zsh, git, curl)..."

install_system_packages() {
  if has_cmd dnf; then
    has_sudo && sudo dnf install -y zsh git curl fzf ripgrep || warn "No sudo access; skipping dnf install"
  elif has_cmd apt-get; then
    has_sudo && (sudo apt-get update && sudo apt-get install -y zsh git curl fzf ripgrep) || warn "No sudo access; skipping apt install"
  elif has_cmd pacman; then
    has_sudo && sudo pacman -Sy --noconfirm zsh git curl fzf ripgrep || warn "No sudo access; skipping pacman install"
  elif has_cmd brew; then
    # zsh/git/curl come from macOS (Apple git sits next to Lyft's git hooks); do not shadow them
    local pkgs=(fzf ripgrep bat eza zoxide starship atuin git-delta fd micro) missing=() p
    for p in "${pkgs[@]}"; do
      brew list --formula "$p" >/dev/null 2>&1 || missing+=("$p")
    done
    if (( ${#missing[@]} )); then
      brew install "${missing[@]}"
    fi
  fi
}

install_system_packages

has_cmd zsh  || error "zsh is required. Please install zsh on this system."
has_cmd git  || error "git is required. Please install git on this system."
has_cmd curl || error "curl is required. Please install curl on this system."

# ------------------------------------------------------------------------------
# 3. Modern CLI Utilities
# ------------------------------------------------------------------------------
info "Setting up modern CLI utilities..."

# 3.1 Starship Prompt
if ! has_cmd starship; then
  info "Installing Starship..."
  curl -sS https://starship.rs/install.sh | sh -s -- -y -b "$BIN_DIR"
fi
success "Starship ready: $(starship --version 2>/dev/null | head -n1 || echo 'installed')"

# 3.2 Zoxide (smart cd)
if ! has_cmd zoxide; then
  info "Installing Zoxide..."
  curl -sSfL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | sh
  [[ -f "$HOME/.local/bin/zoxide" ]] && cp -f "$HOME/.local/bin/zoxide" "$BIN_DIR/"
fi
success "Zoxide ready: $(zoxide --version 2>/dev/null || echo 'installed')"

# 3.3 Atuin (shell history)
if ! has_cmd atuin; then
  info "Installing Atuin..."
  curl --proto '=https' --tlsv1.2 -LsSf https://setup.atuin.sh | sh
  [[ -f "$HOME/.atuin/bin/atuin" ]] && cp -f "$HOME/.atuin/bin/atuin" "$BIN_DIR/"
fi
success "Atuin ready: $(atuin --version 2>/dev/null || echo 'installed')"

# 3.4 FZF
if ! has_cmd fzf; then
  info "Installing FZF..."
  git clone --depth 1 https://github.com/junegunn/fzf.git "$HOME/.fzf"
  "$HOME/.fzf/install" --bin
  cp -f "$HOME/.fzf/bin/fzf" "$BIN_DIR/"
fi
success "FZF ready: $(fzf --version 2>/dev/null || echo 'installed')"

# 3.5 Bat, Eza, Delta, Fd (Binary fallback for Linux x86_64)
TMP_INSTALL="$(mktemp -d)"
cleanup() { rm -rf "$TMP_INSTALL"; }
trap cleanup EXIT

if [[ "$OS" == "Linux" && "$ARCH" == "x86_64" ]]; then
  # Delta
  if ! has_cmd delta; then
    info "Downloading Delta binary..."
    curl -sL https://github.com/dandavison/delta/releases/download/0.19.2/delta-0.19.2-x86_64-unknown-linux-gnu.tar.gz | tar -xz -C "$TMP_INSTALL"
    mv -f "$TMP_INSTALL"/delta-*/delta "$BIN_DIR/"
    chmod +x "$BIN_DIR/delta"
  fi

  # Fd
  if ! has_cmd fd; then
    info "Downloading Fd binary..."
    curl -sL https://github.com/sharkdp/fd/releases/download/v10.5.0/fd-v10.5.0-x86_64-unknown-linux-gnu.tar.gz | tar -xz -C "$TMP_INSTALL"
    mv -f "$TMP_INSTALL"/fd-*/fd "$BIN_DIR/"
    chmod +x "$BIN_DIR/fd"
  fi

  # Bat
  if ! has_cmd bat; then
    info "Downloading Bat binary..."
    curl -sL https://github.com/sharkdp/bat/releases/download/v0.26.1/bat-v0.26.1-x86_64-unknown-linux-gnu.tar.gz | tar -xz -C "$TMP_INSTALL"
    mv -f "$TMP_INSTALL"/bat-*/bat "$BIN_DIR/"
    chmod +x "$BIN_DIR/bat"
  fi

  # Eza
  if ! has_cmd eza; then
    info "Downloading Eza binary..."
    curl -sL https://github.com/eza-community/eza/releases/download/v0.23.5/eza_x86_64-unknown-linux-gnu.tar.gz | tar -xz -C "$TMP_INSTALL"
    mv -f "$TMP_INSTALL"/eza "$BIN_DIR/"
    chmod +x "$BIN_DIR/eza"
  fi
fi

# ------------------------------------------------------------------------------
# 4. Antidote Plugin Manager Setup
# ------------------------------------------------------------------------------
info "Setting up Antidote..."
if [[ ! -d "$HOME/.antidote" ]]; then
  git clone --depth=1 https://github.com/mattmc3/antidote.git "$HOME/.antidote"
  success "Cloned Antidote to ~/.antidote"
else
  success "Antidote present at ~/.antidote"
fi

if [[ "$MODE" == "tools-only" ]]; then
  success "CLI utilities and Antidote setup complete."
  exit 0
fi

# ------------------------------------------------------------------------------
# 5. Backup & Symlink Dotfiles
# ------------------------------------------------------------------------------
link_core
link_voxtype
link_hammerspoon
link_agents
setup_macos

# ------------------------------------------------------------------------------
# 6. Antidote Compilation & Git Delta Configuration
# ------------------------------------------------------------------------------
info "Compiling Antidote plugins..."
zsh -c "source \$HOME/.antidote/antidote.zsh && antidote bundle < \$HOME/.zsh_plugins.txt > \$HOME/.zsh_plugins.zsh"
success "Compiled ~/.zsh_plugins.zsh"

if has_cmd delta; then
  info "Configuring Git Delta..."
  git config --global core.pager "delta"
  git config --global interactive.diffFilter "delta --color-only"
  git config --global delta.navigate true
  git config --global delta.light false
  git config --global delta.side-by-side true
  git config --global delta.line-numbers true
  success "Git Delta configured"
fi

# ------------------------------------------------------------------------------
# 7. Verification & Default Shell
# ------------------------------------------------------------------------------
info "Validating Zsh syntax..."
zsh -n "$DOTFILES_DIR/zsh/zshrc" && zsh -n "$HOME/.zshrc" && success "Syntax check passed"

if [[ "$OS" == "Darwin" ]]; then
  CURRENT_SHELL="$(dscl . -read "/Users/$USER" UserShell 2>/dev/null | awk '{print $2}')"
else
  CURRENT_SHELL="$(getent passwd "$USER" 2>/dev/null | cut -d: -f7 || true)"
fi
CURRENT_SHELL="${CURRENT_SHELL:-$SHELL}"
if [[ "$CURRENT_SHELL" != *"zsh"* ]]; then
  ZSH_PATH="$(command -v zsh)"
  info "Default shell: $CURRENT_SHELL"
  if has_cmd chsh; then
    info "Changing default shell to $ZSH_PATH..."
    chsh -s "$ZSH_PATH" || warn "Could not set shell automatically. Run: chsh -s $ZSH_PATH"
  fi
fi

echo ""
echo -e "${GREEN}${BOLD}Setup completed.${NC}"
echo -e "Start a new session: ${BOLD}exec zsh${NC}"
echo -e "Open reference: ${BOLD}dots-help${NC}"
echo ""
