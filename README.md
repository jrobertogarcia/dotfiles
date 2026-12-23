# Dotfiles

Zsh configuration and CLI environment for Linux and macOS (Apple Silicon and Intel). Uses Antidote for plugin management, Starship for prompts, fzf-tab for completion, and Atuin for history.

---

## Installation

Run on any target machine:

```bash
git clone https://github.com/jrobertogarcia/dotfiles.git ~/dotfiles
cd ~/dotfiles && ./install.sh
exec zsh
```

#### Modular installation flags:
- `./install.sh --links-only`: Only establish configuration symlinks (with `.bak` backups) without downloading tools.
- `./install.sh --voxtype-only`: Only link Voxtype configuration and user systemd service override (Linux only).
- `./install.sh --tools-only`: Only install CLI utilities (`starship`, `atuin`, etc.) and Antidote.

### What `install.sh` Does
1. Checks for prerequisites (`zsh`, `git`, `curl`).
2. Installs CLI utilities (`starship`, `zoxide`, `atuin`, `eza`, `bat`, `delta`, `fd`, `fzf`, `ripgrep`, `micro`). On macOS this uses Homebrew (`zsh`, `git` and `curl` come from the OS). On Linux without `sudo`, precompiled x86_64 binaries go to `~/.local/bin`.
3. Clones Antidote to `~/.antidote`.
4. Backs up existing configuration files to `*.pre-dotfiles.bak`, adding a timestamp when that name is taken.
5. Symlinks configuration files from `~/dotfiles/` to `$HOME`. On **macOS**, `~/.zshrc` stays a real file (other tools such as Lyft's dev tooling append to it); the installer only adds a marker-delimited `source` line for `zsh/zshrc` at the top.
   On macOS, `~/.hammerspoon/init.lua` (Option+1..7 app launcher) is also linked. Hammerspoon itself is not installed by the script; install it and grant it Accessibility permission.
   macOS extras: Ghostty `macos-option-as-alt = true`, `~/.docker/cli-plugins/docker-compose` for Rancher Desktop, and a one-time local `atuin import auto`.
   Agent instructions are linked for Claude Code and Antigravity when present (see [Agent instructions](#agent-instructions)).
6. Compiles Antidote plugins and configures Git to use Delta for diffs.

---

## Structure

```text
~/dotfiles/
├── install.sh                  # Bootstrap installer
├── README.md                   # Documentation
├── zsh/
│   ├── zshrc                   # Symlinked to ~/.zshrc (Linux) / sourced from ~/.zshrc (macOS)
│   ├── zsh_plugins.txt         # Symlinked to ~/.zsh_plugins.txt
│   ├── aliases.zsh             # Symlinked to ~/.config/zsh/aliases.zsh
│   └── CHEATSHEET.md           # Symlinked to ~/.config/zsh/CHEATSHEET.md
├── config/
│   ├── agents/                 # Symlinked into ~/.claude and ~/.gemini
│   │   ├── AGENTS.md           # General instructions
│   │   ├── plain.md            # Plain writing style
│   │   └── code-permalinks.md  # Code-links rule for Markdown files
│   ├── starship.toml           # Symlinked to ~/.config/starship.toml
│   ├── hammerspoon/
│   │   └── init.lua            # Symlinked to ~/.hammerspoon/init.lua (macOS)
│   └── voxtype/
│       └── config.toml         # Symlinked to ~/.config/voxtype/config.toml
└── systemd/
    └── user/
        └── voxtype.service.d/
            └── override.conf   # Symlinked to ~/.config/systemd/user/voxtype.service.d/override.conf
```

---

## Workflow

Configuration files in `$HOME` are symlinks pointing to `~/dotfiles` (on macOS `~/.zshrc` sources `zsh/zshrc` instead).

### Pushing changes:
```bash
cd ~/dotfiles
git add .
git commit -m "feat: add alias"
git push
```

### Pulling changes on another machine:
```bash
cd ~/dotfiles
git pull
reload
```

---

## Agent instructions

`config/agents/` holds the instructions shared by Claude Code and Antigravity. `install.sh` links them only for a tool whose directory (`~/.claude` or `~/.gemini/config`) exists.

| File | Claude Code | Antigravity |
|---|---|---|
| `AGENTS.md` | `~/.claude/rules/personal.md` | `~/.gemini/AGENTS.md` |
| `plain.md` | `~/.claude/output-styles/plain.md` | `~/.gemini/config/rules/plain.md` |
| `code-permalinks.md` | `~/.claude/rules/code-permalinks.md` | `~/.gemini/config/rules/code-permalinks.md` |

- Edit these files only in this repo.
- This repo is public: keep employer-specific instructions in a local file such as `~/.claude/CLAUDE.md`.
- Keep the checkout on `main`; the links break on a branch without these files.
- In Claude Code, set `outputStyle` to `Plain` on each machine.
- Install skills from [`agent-workflows`](https://github.com/jrobertogarcia/agent-workflows) with `python3 setup.py install`.

---

## Quick Reference

View the reference guide in the terminal:

```bash
dots-help
# or
cheatsheet
```

### Summary
- **Node**: `n` (`pnpm`), `ni`, `nr`, `na`, `nad`, `nx`.
- **Python**: `p` (`python3`), `pm <module>`, `pip`, `venv` (activates `.venv`), `mkvenv`.
- **Git**: `g`, `gs` (status), `gpl` (rebase pull), `gback` (previous branch), `gd` (Delta diffs).
- **Navigation**: `z <folder>` (frecency jump), `..` / `...`, `<Tab>` (fzf-tab with file and directory previews).
- **History**: `Ctrl+R` (Atuin SQLite search), `Up`/`Down` (prefix search).
- **Docker**: `d`, `dc`, `dps` (table format), `dcu`, `dcd`, `dclean`.
- **Rust/Go**: `cg` (`cargo`), `cgb`, `cgr`, `cgt`, `cgchk`, `gtt`.
- **Shell**: `c` (`clear`), `reload` (re-sources `~/.zshrc`).
