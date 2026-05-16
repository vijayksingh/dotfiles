#!/usr/bin/env bash
set -euo pipefail

# ── Dotfiles Bootstrap ─────────────────────────────────────────────
# Symlinks configs into $HOME and installs CLI tools.
# Detects macOS vs Linux and adapts accordingly.
# Safe to re-run — backs up existing files before overwriting.

DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"
BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

case "$(uname -s)" in
  Darwin) _OS=macos ;;
  Linux)  _OS=linux ;;
  *)      _OS=other ;;
esac

info()  { printf '\033[1;34m→\033[0m %s\n' "$1"; }
ok()    { printf '\033[1;32m✓\033[0m %s\n' "$1"; }
warn()  { printf '\033[1;33m!\033[0m %s\n' "$1"; }
err()   { printf '\033[1;31m✗\033[0m %s\n' "$1" >&2; }

info "Detected OS: $_OS"

# ── Symlink helper ─────────────────────────────────────────────────
link_file() {
  local src="$1" dst="$2"
  if [[ -L "$dst" ]]; then
    rm "$dst"
  elif [[ -e "$dst" ]]; then
    mkdir -p "$BACKUP_DIR"
    mv "$dst" "$BACKUP_DIR/$(basename "$dst")"
    warn "Backed up existing $(basename "$dst") → $BACKUP_DIR/"
  fi
  mkdir -p "$(dirname "$dst")"
  ln -sf "$src" "$dst"
  ok "Linked $(basename "$dst")"
}

# ── 1. Install zsh if needed ──────────────────────────────────────
if ! command -v zsh >/dev/null 2>&1; then
  info "Installing zsh..."
  if [[ "$_OS" == "macos" ]]; then
    # macOS ships with zsh, but just in case
    brew install zsh
  elif command -v apt-get >/dev/null 2>&1; then
    sudo apt-get update && sudo apt-get install -y zsh
  else
    err "No supported package manager found. Install zsh manually."
    exit 1
  fi
fi

# ── 2. Install Homebrew ───────────────────────────────────────────
if ! command -v brew >/dev/null 2>&1; then
  info "Installing Homebrew..."
  if [[ "$_OS" == "linux" ]] && command -v apt-get >/dev/null 2>&1; then
    sudo apt-get update
    sudo apt-get install -y build-essential procps curl file git
  fi
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  if [[ "$_OS" == "macos" ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  else
    eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
  fi
fi

# ── 3. Install CLI tools via Homebrew ──────────────────────────────
BREW_PACKAGES=(
  eza         # ls replacement (icons, git status)
  bat         # cat replacement (syntax highlighting)
  fzf         # fuzzy finder
  zoxide      # smart cd
  fd          # find replacement
  ripgrep     # grep replacement
  git-delta   # git diff pager
  fnm         # fast Node.js version manager
)

info "Installing CLI tools..."
for pkg in "${BREW_PACKAGES[@]}"; do
  if brew list "$pkg" &>/dev/null; then
    ok "$pkg (already installed)"
  else
    brew install "$pkg" && ok "$pkg"
  fi
done

# ── 4. Symlink dotfiles ───────────────────────────────────────────
info "Linking dotfiles..."

link_file "$DOTFILES_DIR/.zshrc"             "$HOME/.zshrc"
link_file "$DOTFILES_DIR/.zshenv"            "$HOME/.zshenv"
link_file "$DOTFILES_DIR/.zprofile"          "$HOME/.zprofile"
link_file "$DOTFILES_DIR/.p10k.zsh"          "$HOME/.p10k.zsh"
link_file "$DOTFILES_DIR/.gitconfig"         "$HOME/.gitconfig"
link_file "$DOTFILES_DIR/.gitignore_global"  "$HOME/.gitignore_global"

# bat themes
mkdir -p "$HOME/.config/bat/themes"
for f in "$DOTFILES_DIR/.config/bat/themes/"*.tmTheme; do
  [[ -f "$f" ]] && link_file "$f" "$HOME/.config/bat/themes/$(basename "$f")"
done
bat cache --build 2>/dev/null || true

# Ghostty config — link on macOS always, on Linux only if Ghostty is present
if [[ "$_OS" == "macos" ]] || command -v ghostty >/dev/null 2>&1 || [[ -d "$HOME/.config/ghostty" ]]; then
  mkdir -p "$HOME/.config/ghostty/themes" "$HOME/.config/ghostty/shaders"
  link_file "$DOTFILES_DIR/.config/ghostty/config" "$HOME/.config/ghostty/config"
  for f in "$DOTFILES_DIR/.config/ghostty/themes/"*; do
    [[ -f "$f" ]] && link_file "$f" "$HOME/.config/ghostty/themes/$(basename "$f")"
  done
  for f in "$DOTFILES_DIR/.config/ghostty/shaders/"*.glsl; do
    [[ -f "$f" ]] && link_file "$f" "$HOME/.config/ghostty/shaders/$(basename "$f")"
  done
fi

# ── 5. Install Nerd Font (for p10k icons) ─────────────────────────
if [[ "$_OS" == "macos" ]]; then
  if brew list --cask font-jetbrains-mono-nerd-font &>/dev/null; then
    ok "JetBrainsMono Nerd Font (already installed)"
  else
    info "Installing JetBrainsMono Nerd Font..."
    brew install --cask font-jetbrains-mono-nerd-font && ok "JetBrainsMono Nerd Font installed"
  fi
else
  FONT_DIR="$HOME/.local/share/fonts"
  if [[ -f "$FONT_DIR/JetBrainsMonoNLNerdFont-Regular.ttf" ]]; then
    ok "JetBrainsMono Nerd Font (already installed)"
  else
    info "Installing JetBrainsMono Nerd Font..."
    mkdir -p "$FONT_DIR"
    FONT_URL="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz"
    if curl -fsSL "$FONT_URL" | tar -xJ -C "$FONT_DIR" --wildcards '*.ttf' 2>/dev/null; then
      :
    else
      curl -fsSL "$FONT_URL" -o /tmp/nf.tar.xz
      tar -xJf /tmp/nf.tar.xz -C "$FONT_DIR" '*.ttf' 2>/dev/null
      rm -f /tmp/nf.tar.xz
    fi
    fc-cache -f "$FONT_DIR" 2>/dev/null || true
    ok "JetBrainsMono Nerd Font installed"
  fi
fi

# ── 6. macOS-specific extras ─────────────────────────────────────
if [[ "$_OS" == "macos" ]]; then
  # Ghostty is a macOS desktop app — remind to install if missing
  if ! command -v ghostty >/dev/null 2>&1 && [[ ! -d "/Applications/Ghostty.app" ]]; then
    warn "Ghostty not found — install from https://ghostty.org"
  fi
fi

# ── 7. Set default shell to zsh ──────────────────────────────────
ZSH_PATH="$(command -v zsh)"
if [[ "$SHELL" != "$ZSH_PATH" ]]; then
  info "Setting default shell to zsh..."
  if ! grep -q "$ZSH_PATH" /etc/shells 2>/dev/null; then
    echo "$ZSH_PATH" | sudo tee -a /etc/shells >/dev/null
  fi
  chsh -s "$ZSH_PATH" || warn "Could not change shell — run: chsh -s $ZSH_PATH"
fi

# ── Done ───────────────────────────────────────────────────────────
echo ""
ok "Dotfiles installed! Open a new zsh session to see the changes."
if [[ -d "$BACKUP_DIR" ]]; then
  warn "Originals backed up to: $BACKUP_DIR"
fi
