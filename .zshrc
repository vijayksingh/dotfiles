# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
typeset -g POWERLEVEL9K_INSTANT_PROMPT=quiet
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# ── OS detection ───────────────────────────────────────────────────
case "$(uname -s)" in
  Darwin) _OS=macos ;;
  Linux)  _OS=linux ;;
  *)      _OS=other ;;
esac

# ── PATH (set once, no duplicates) ──────────────────────────────────
typeset -U path
export BUN_INSTALL="$HOME/.bun"

if [[ "$_OS" == "macos" ]]; then
  export HOMEBREW_PREFIX="${HOMEBREW_PREFIX:-/opt/homebrew}"
  export JAVA_HOME="/Library/Java/JavaVirtualMachines/zulu-21.jdk/Contents/Home"
  export MCP_CLI_BIN="$HOME/.mcp-cli/bin"
  export SLEDGE_BIN="$HOME/.sledge/bin"
else
  export HOMEBREW_PREFIX="${HOMEBREW_PREFIX:-/home/linuxbrew/.linuxbrew}"
  [[ -d "/usr/lib/jvm/java-21-openjdk-amd64" ]] && export JAVA_HOME="/usr/lib/jvm/java-21-openjdk-amd64"
fi

export SDKMAN_DIR="$HOME/.sdkman"

path=(
  $HOME/.local/bin
  ${JAVA_HOME:+$JAVA_HOME/bin}
  $BUN_INSTALL/bin
  $HOME/.pixi/bin
  $HOMEBREW_PREFIX/bin
  $HOMEBREW_PREFIX/sbin
  $path
  $HOME/go/bin
  $HOME/.rvm/bin
  $HOME/.cargo/bin
)

# macOS-only paths (tools that don't exist on Linux)
if [[ "$_OS" == "macos" ]]; then
  path=(
    ${MCP_CLI_BIN:+$MCP_CLI_BIN}
    ${SLEDGE_BIN:+$SLEDGE_BIN}
    $HOME/.codeium/windsurf/bin
    $HOME/.rd/bin
    $HOME/.lmstudio/bin
    $path
  )
fi

# ── Homebrew env ───────────────────────────────────────────────────
if [[ -d "$HOMEBREW_PREFIX" ]]; then
  export HOMEBREW_CELLAR="$HOMEBREW_PREFIX/Cellar"
  export HOMEBREW_REPOSITORY="$HOMEBREW_PREFIX"
  export MANPATH="$HOMEBREW_PREFIX/share/man${MANPATH+:$MANPATH}:"
  export INFOPATH="$HOMEBREW_PREFIX/share/info:${INFOPATH:-}"
fi

# ── fnm (cached — avoids subprocess on every shell) ────────────────
_fnm_cache="${XDG_CACHE_HOME:-$HOME/.cache}/fnm-env-cache.zsh"
if command -v fnm >/dev/null 2>&1; then
  if [[ ! -f "$_fnm_cache" || "$_fnm_cache" -ot "$(command -v fnm)" ]]; then
    fnm env --use-on-cd --corepack-enabled --shell zsh > "$_fnm_cache"
  fi
  source "$_fnm_cache" >/dev/null 2>&1
fi
unset _fnm_cache

# bun completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun" 2>/dev/null

# Generated for envman. Do not edit.
[ -s "$HOME/.config/envman/load.sh" ] && source "$HOME/.config/envman/load.sh" 2>/dev/null

[[ -f "$HOME/.local/bin/env" ]] && . "$HOME/.local/bin/env" 2>/dev/null

# ── Zinit ───────────────────────────────────────────────────────────
ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"
if [ ! -d "$ZINIT_HOME" ]; then
   mkdir -p "$(dirname $ZINIT_HOME)"
   git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
fi
source "${ZINIT_HOME}/zinit.zsh"

# Powerlevel10k — load synchronously (needed for prompt)
zinit ice depth=1; zinit light romkatv/powerlevel10k

# Plugins — turbo mode: defer loading until after prompt renders
zinit ice wait lucid
zinit light zdharma-continuum/fast-syntax-highlighting

zinit ice wait lucid
zinit light zsh-users/zsh-completions

zinit ice wait lucid atload"_zsh_autosuggest_start"
zinit light zsh-users/zsh-autosuggestions

zinit ice wait lucid atload"bindkey '^[[A' history-substring-search-up; bindkey '^[[B' history-substring-search-down"
zinit light zsh-users/zsh-history-substring-search

zinit ice wait lucid
zinit light MichaelAquilina/zsh-you-should-use

zinit ice wait lucid
zinit light Aloxaf/fzf-tab

# ── Completions (cached — only regenerate once a day) ──────────────
autoload -Uz compinit
_zcomp="${ZDOTDIR:-$HOME}/.zcompdump"
if [[ "$_OS" == "macos" ]]; then
  if [[ -f "$_zcomp" && $(date +'%j') == $(stat -f '%Sm' -t '%j' "$_zcomp" 2>/dev/null) ]]; then
    compinit -C
  else
    compinit
  fi
else
  if [[ -f "$_zcomp" && $(date +'%j') == $(stat -c '%j' "$_zcomp" 2>/dev/null | cut -d. -f1 | xargs -I{} date -d @{} +'%j' 2>/dev/null || echo 0) ]]; then
    compinit -C
  else
    compinit
  fi
fi
unset _zcomp
zinit cdreplay -q

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# ── Dotted separator between commands (works with transient prompt) ──
autoload -Uz add-zsh-hook
_dotted_separator() {
  if [[ -z "${_dotted_sep_ready:-}" ]]; then
    _dotted_sep_ready=1
    return
  fi
  print -P '%F{240}${(l:$COLUMNS::·:)}%f'
}
add-zsh-hook precmd _dotted_separator

# ── Keybindings ─────────────────────────────────────────────────────
bindkey -e
bindkey '^p' history-search-backward
bindkey '^n' history-search-forward

# ── History ─────────────────────────────────────────────────────────
HISTSIZE=10000
HISTFILE=~/.zsh_history
SAVEHIST=$HISTSIZE
HISTDUP=erase
setopt appendhistory sharehistory hist_ignore_space hist_ignore_all_dups hist_save_no_dups hist_ignore_dups hist_find_no_dups
setopt auto_cd
setopt correct
setopt interactive_comments

# ── Completion styling ──────────────────────────────────────────────
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' menu no
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls --color $realpath'
zstyle ':fzf-tab:complete:__zoxide_z:*' fzf-preview 'ls --color $realpath'

# ── Aliases ─────────────────────────────────────────────────────────
alias ld='eza -lD --icons --git'
alias lf='eza -lF --icons --color=always | grep -v /'
alias lh='eza -dl .* --icons --git --group-directories-first'
alias ll='eza -al --icons --git --group-directories-first'
alias ls='eza -a --icons --color=always'
alias lt='eza -al --icons --git --sort=modified'
alias tree='eza --tree --icons --color=always -I="node_modules|.git|dist|build|.next|__pycache__|.venv|target"'
alias vim='nvim'
alias c='clear'
alias cat='bat'
alias ..='cd ..'
alias ...='cd ../..'
alias mkdir='mkdir -p'
alias df='df -h'
alias du='du -h'
alias gz='git log --graph --oneline --decorate --all'
alias gs='git status -sb'
alias gd='git diff'
alias gp='git push'
alias gl='git pull'

# ── Theme & pager ──────────────────────────────────────────────────
export BAT_THEME="rose-pine"
export MANPAGER="sh -c 'col -bx | bat -l man -p'"
export FZF_DEFAULT_OPTS='--height 40% --layout=reverse --border
  --color=bg+:#26233a,bg:#191724,spinner:#f6c177,hl:#c4a7e7
  --color=fg:#e0def4,header:#c4a7e7,info:#9ccfd8,pointer:#f6c177
  --color=marker:#f6c177,fg+:#e0def4,prompt:#9ccfd8,hl+:#c4a7e7'

# ── Shell integrations (cached — avoids subprocess each shell) ─────
_fzf_cache="${XDG_CACHE_HOME:-$HOME/.cache}/fzf-zsh-cache.zsh"
if command -v fzf >/dev/null 2>&1; then
  if [[ ! -f "$_fzf_cache" || "$_fzf_cache" -ot "$(command -v fzf)" ]]; then
    fzf --zsh > "$_fzf_cache"
  fi
  source "$_fzf_cache"
fi
unset _fzf_cache

_zoxide_cache="${XDG_CACHE_HOME:-$HOME/.cache}/zoxide-init-cache.zsh"
if command -v zoxide >/dev/null 2>&1; then
  if [[ ! -f "$_zoxide_cache" || "$_zoxide_cache" -ot "$(command -v zoxide)" ]]; then
    zoxide init --cmd cd zsh > "$_zoxide_cache"
  fi
  source "$_zoxide_cache"
fi
unset _zoxide_cache

# ── SDKMAN (lazy-loaded — only initializes when you use it) ────────
sdk() {
  unfunction sdk java javac gradle mvn kotlin groovy 2>/dev/null
  [[ -s "$SDKMAN_DIR/bin/sdkman-init.sh" ]] && source "$SDKMAN_DIR/bin/sdkman-init.sh"
  sdk "$@"
}
for _cmd in java javac gradle mvn kotlin groovy; do
  eval "$_cmd() { unfunction sdk java javac gradle mvn kotlin groovy 2>/dev/null; [[ -s \"\$SDKMAN_DIR/bin/sdkman-init.sh\" ]] && source \"\$SDKMAN_DIR/bin/sdkman-init.sh\"; $_cmd \"\$@\" }"
done
unset _cmd

# Load API keys from a secure file (not tracked in version control)
[[ -r ~/.secrets/api_keys ]] && source ~/.secrets/api_keys
