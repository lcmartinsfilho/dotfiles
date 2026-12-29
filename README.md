# dotfiles

Shell, sway/waybar/wofi, alacritty, kitty, tmux, htop, neovim (LazyVim) and Claude Code config.

    git clone <repo> ~/dotfiles && ~/dotfiles/install.sh

Install the tools the dotfiles depend on first (Fedora, Ubuntu/Debian, macOS and FreeBSD are
detected automatically; `DRY_RUN=1` prints the commands without running them, `DOTFILES_OS=<os>`
forces an OS; `--gui` also installs sway, waybar, wofi, rofi, alacritty, kitty and fonts):

    ./install-deps.sh [--gui]

It also installs the oh-my-zsh plugins zsh-autosuggestions and zsh-syntax-highlighting (fish-like suggestions and highlighting) and makes zsh your login shell (log out and back in for it to apply).

[Niri](https://github.com/YaLTeR/niri) is optional and kept separate (its config lives in `.config/niri/`,
which `install.sh` skips). Install it, its dependencies (waybar, wofi, mako, polkit agent, ...) and
link its config with:

    ./install-niri.sh [--deps-only|--links-only]      # Fedora only for now

Niri starts its own waybar (`.config/niri/waybar.jsonc`) and mako, so the sway setup is unaffected.

[vault-search](https://github.com/lcmartinsfilho/vault-search) (local semantic search over an Obsidian
vault, exposed to Claude Code and OpenCode as an MCP server) is optional too: `install.sh` and
`update.sh` skip it and nothing is symlinked into `$HOME`. The script clones the project to
`~/projects/vault-search` (`VAULT_SEARCH_DIR`, `VAULT_SEARCH_REPO`), sets up Ollama as a systemd user
service, writes `~/.config/vault-search/config.toml` (asks for the vault path, or `VAULT_PATH=...`),
installs the 15-minute index timer, registers the MCP server in Claude Code and OpenCode when they are
installed, and appends the usage snippet to `~/.config/opencode/AGENTS.md`. It only prints the line to
paste into the vault's `CLAUDE.md`; it never writes to the vault.

    ./install-vault-search.sh [--no-index]            # DRY_RUN=1 only prints the commands

To move the vault (default `~/lcm-local` to `~/Obsidian/lcm`; pass SRC and DEST to change them; close Obsidian first; it repoints
Obsidian's vault registry, backs up and fixes the LiveSync `data.json`, and can move a file into the vault):

    ./move-obsidian.sh [--list FILE] [SRC [DEST]]              # DRY_RUN=1 only prints the commands

The OpenSpec trees live in the private [specs](https://github.com/lcmartinsfilho/specs) repo (one folder per
project), not here. This is optional as well: `install.sh` and `update.sh` never touch it. Clone it to
`~/specs` and symlink only the `openspec/` directories with:

    ./install-specs.sh [--adopt]                      # DRY_RUN=1 only prints the commands

Update system packages, firmware and toolchains (the `upd` / `update` aliases run this):

    ./update.sh

Per-OS steps live in `scripts/os/<os>.sh`, shared helpers and steps in `scripts/common.sh`.
To support another OS, add `scripts/os/<os>.sh` defining the `os_*` hooks it needs
(see `fedora.sh`) and teach `detect_os` in `scripts/common.sh` about it.

Neovim runs on [LazyVim](https://www.lazyvim.org) (needs Neovim >= 0.11.2): `.config/nvim` enables a few
LazyVim extras (`lua/config/lazy.lua`) and keeps personal overrides in `lua/plugins/user.lua`.
LSPs, formatters and debug adapters are installed by mason on the first nvim launch
(everywhere except FreeBSD, where the script installs them from pkg/npm and `user.lua` marks
those servers `mason = false`). `update.sh` syncs plugins and mason packages via `scripts/nvim-sync.lua`.

Secrets live in untracked `~/.secrets` (sourced by `.zshrc`).

GitHub tokens are not among them: run `gh auth login` once and `gh` keeps the token in the keyring.
`install-deps.sh` installs `gh` and `github-mcp-server`; register the server per machine so it reads
the token from `gh` when it starts:

    claude mcp add --scope user github -- sh -c 't="$(gh auth token)" || exit 1; GITHUB_PERSONAL_ACCESS_TOKEN="$t" exec github-mcp-server stdio'

For OpenCode, add a `local` MCP server with the same `sh -c` command to `~/.config/opencode/opencode.jsonc`.

kitty (font ligatures) mirrors the Alacritty settings in `.config/kitty/`; switch themes by editing the
`include` line in `kitty.conf`. Under Niri, `Mod+Return` opens kitty (Alacritty if kitty is missing) and
`Mod+T` opens Alacritty. To link only its config: `./install.sh kitty`.

To install only the neovim config:

    git clone <repo> ~/dotfiles && ~/dotfiles/install.sh nvim
