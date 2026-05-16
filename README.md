# dotfiles

Zsh + Powerlevel10k + Rosé Pine — portable across macOS and Linux.

## Quick start

```bash
git clone https://github.com/vijayksingh/dotfiles.git ~/dotfiles
cd ~/dotfiles && ./bootstrap.sh
```

The bootstrap script detects your OS and adapts:

| | macOS | Linux (Ubuntu/Debian) |
|---|---|---|
| Package manager | Homebrew | Linuxbrew (auto-installed) |
| Nerd Font | `brew install --cask` | Downloaded from GitHub releases |
| Ghostty config | Always linked | Linked only if Ghostty is present |
| macOS paths | Windsurf, Rancher Desktop, LM Studio, MCP CLI, Sledge | Skipped |
| Java | Zulu 21 from `/Library/Java` | OpenJDK from `/usr/lib/jvm` |

## What's included

| File | Purpose |
|------|---------|
| `.zshrc` | Zinit plugin manager, p10k prompt, aliases, fzf/zoxide integrations, OS-aware PATH |
| `.p10k.zsh` | Powerlevel10k theme config |
| `.gitconfig` | Delta pager, branch sorting, autocorrect |
| `.config/ghostty/` | Ghostty terminal config, Rosé Pine theme, CRT shaders |
| `.config/bat/themes/` | Rosé Pine syntax themes for bat |
| `bootstrap.sh` | Installs tools, symlinks configs, sets zsh as default shell |

## CLI tools installed

`eza` `bat` `fzf` `zoxide` `fd` `ripgrep` `git-delta` `fnm`

## Secrets

API keys are loaded from `~/.secrets/api_keys` (not tracked). Create the file on each machine:

```bash
mkdir -p ~/.secrets && chmod 700 ~/.secrets
touch ~/.secrets/api_keys && chmod 600 ~/.secrets/api_keys
```
