# Shared helpers for update.sh and install-deps.sh. Source it, don't execute it.
# Expects DOTFILES_DIR to be set by the caller.

DRY_RUN=${DRY_RUN:-0}
GUI=${GUI:-0}
INSTALL_CLAUDE=${INSTALL_CLAUDE:-ask}   # ask | yes | no (install-deps.sh --claude / --no-claude)
BIN="$HOME/.local/bin"
NVM_VERSION=v0.40.3
GITHUB_MCP_VERSION=2.4.2   # local GitHub MCP server (Linux tarball, FreeBSD go build)
MISSING=()
SUDO=""

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mwarn:\033[0m %s\n' "$*" >&2; }
die()  { printf 'error: %s\n' "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
run()  { if [ "$DRY_RUN" = 1 ]; then printf '+ %s\n' "$*"; else "$@"; fi; }
version_ge() { [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -n1)" = "$2" ]; }   # $1 >= $2
# Call an OS hook if the OS file defines it.
hook() { if declare -F "$1" >/dev/null; then "$@"; fi; }

# Set OS to fedora | ubuntu | macos | freebsd. Override with DOTFILES_OS=<name> (handy for DRY_RUN tests).
detect_os() {
  if [ -n "${DOTFILES_OS:-}" ]; then OS=$DOTFILES_OS; return; fi
  case "$(uname -s)" in
    Darwin)  OS=macos ;;
    FreeBSD) OS=freebsd ;;
    Linux)
      local ids
      ids=$(. "${OS_RELEASE:-/etc/os-release}"; echo " ${ID:-} ${ID_LIKE:-} ")
      case $ids in
        *" fedora "*|*" rhel "*)   OS=fedora ;;
        *" debian "*|*" ubuntu "*) OS=ubuntu ;;
        *) die "Unsupported Linux distro:$ids(need Fedora or Ubuntu/Debian based)" ;;
      esac ;;
    *) die "Unsupported OS: $(uname -s)" ;;
  esac
}

load_os() {
  [ -f "$DOTFILES_DIR/scripts/os/$OS.sh" ] || die "No support for '$OS' (missing scripts/os/$OS.sh)"
  # shellcheck disable=SC1090
  . "$DOTFILES_DIR/scripts/os/$OS.sh"
}

# Pick the privilege escalation tool and, for sudo, ask for the password once and keep it alive.
setup_sudo() {
  if [ "$(id -u)" = 0 ]; then SUDO=""
  elif have sudo; then SUDO=sudo
  elif have doas; then SUDO=doas
  elif [ "$DRY_RUN" = 1 ]; then SUDO=sudo
  else die "Need root, sudo or doas."; fi

  if [ "$SUDO" = sudo ] && [ "$DRY_RUN" != 1 ]; then
    sudo -v
    while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done 2>/dev/null &
    KEEPALIVE_PID=$!
    trap 'kill "$KEEPALIVE_PID" 2>/dev/null || true' EXIT
  fi
}

# --- Steps shared by every OS ------------------------------------------------

# .zshrc/.zshenv/.bashrc source ~/.cargo/env. RUSTUP_INIT (set by an OS file) is a packaged rustup-init.
install_rust() {
  if [ ! -f "$HOME/.cargo/env" ]; then
    log "Installing Rust via rustup"
    if [ -n "${RUSTUP_INIT:-}" ]; then
      run "$RUSTUP_INIT" -y --no-modify-path -c clippy -c rustfmt -c rust-analyzer
    else
      run bash -c "curl -fsSL https://sh.rustup.rs | sh -s -- -y --no-modify-path -c clippy -c rustfmt -c rust-analyzer"
    fi
  elif have rustup; then
    run rustup component add clippy rustfmt rust-analyzer
  fi
  if [ -f "$HOME/.cargo/env" ]; then
    # shellcheck disable=SC1091
    . "$HOME/.cargo/env"
  fi
}

# Theme "dst", plugin git; KEEP_ZSHRC so the tracked .zshrc survives.
omz_installer() {
  KEEP_ZSHRC=yes RUNZSH=no CHSH=no sh -c \
    "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
}
install_omz() {
  [ -d "$HOME/.oh-my-zsh" ] && return 0
  log "Installing oh-my-zsh"
  run omz_installer
}

# fish-like zsh: grey inline suggestions from history + command highlighting (.zshrc lists them in plugins=(); highlighting last).
install_omz_plugins() {
  local dir="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins" p
  [ -d "$HOME/.oh-my-zsh" ] || [ "$DRY_RUN" = 1 ] || return 0
  for p in zsh-autosuggestions zsh-syntax-highlighting; do
    [ -d "$dir/$p" ] && continue
    log "Installing $p"
    run git clone --depth 1 "https://github.com/zsh-users/$p" "$dir/$p" || warn "could not install $p"
  done
}

# oh-my-zsh + its plugins (shared by install-deps.sh and install-zsh.sh).
install_zsh_env() { install_omz; install_omz_plugins; }

# Make zsh the login shell: a console/SSH login only reads .zshrc when it is. Takes effect at the next login.
login_shell() {
  if have getent; then getent passwd "$USER" | cut -d: -f7
  elif have dscl; then dscl . -read "/Users/$USER" UserShell | awk '{print $2}'
  fi
}
ensure_login_shell() {
  local zsh_path
  zsh_path=$(command -v zsh) || { [ "$DRY_RUN" = 1 ] && zsh_path=/usr/bin/zsh || { warn "zsh not found; cannot set it as login shell"; return 0; }; }
  case "$(login_shell)" in */zsh) return 0 ;; esac
  log "Setting zsh as the login shell"
  if [ -f /etc/shells ] && ! grep -qx "$zsh_path" /etc/shells; then
    if [ "$DRY_RUN" = 1 ]; then printf '+ echo %s | %s tee -a /etc/shells\n' "$zsh_path" "${SUDO:-sudo}"
    else echo "$zsh_path" | $SUDO tee -a /etc/shells >/dev/null || warn "could not add $zsh_path to /etc/shells"; fi
  fi
  if have chsh; then run chsh -s "$zsh_path" || warn "chsh failed; run: chsh -s $zsh_path"
  elif have usermod; then run $SUDO usermod -s "$zsh_path" "$USER" || warn "usermod failed; run: sudo usermod -s $zsh_path $USER"
  else warn "no chsh/usermod; set the login shell to $zsh_path manually"; fi
  LOGIN_SHELL_CHANGED=1
}

# nvm + Node LTS (needed by mason: vtsls, eslint, prettier, js-debug-adapter).
install_nvm_node() {
  if [ ! -s "$HOME/.nvm/nvm.sh" ]; then
    log "Installing nvm $NVM_VERSION"
    run bash -c "curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/$NVM_VERSION/install.sh | PROFILE=/dev/null bash"
  fi
  [ "$DRY_RUN" = 1 ] && return 0
  # nvm.sh isn't safe under errexit/nounset, so load it in a subshell with both off.
  ( set +eu; export NVM_DIR="$HOME/.nvm"; . "$NVM_DIR/nvm.sh"; nvm install --lts )
}

# settings.json hooks call `codegraph prompt-hook`.
install_codegraph() {
  have codegraph && return 0
  if have npm; then
    run npm install -g @colbymchenry/codegraph
  else
    warn "npm not on PATH yet; open a new shell and run: npm install -g @colbymchenry/codegraph"
  fi
}

# Whether to install Claude Code: never when it is already there; otherwise ask (default no),
# unless --claude / --no-claude decided it. Without a terminal to ask on, skip it.
claude_wanted() {
  have claude && return 1
  case $INSTALL_CLAUDE in yes) return 0 ;; no) return 1 ;; esac
  if [ ! -t 0 ]; then warn "not asking about Claude Code (no terminal); pass --claude to install it"; return 1; fi
  local a
  read -r -p "Install Claude Code? [y/N] " a || return 1
  case $a in [Yy]*) return 0 ;; *) return 1 ;; esac
}

# OpenSpec CLI (spec-driven workflow); `openspec init` in a project sets up its Claude Code commands.
install_openspec() {
  have openspec && return 0
  if have npm; then
    run npm install -g @fission-ai/openspec@latest
  else
    warn "npm not on PATH yet; open a new shell and run: npm install -g @fission-ai/openspec@latest"
  fi
}

install_nerd_font() {
  local archive="$1" label="$2" dir="$HOME/.local/share/fonts/$1"
  [ -d "$dir" ] && return 0
  run mkdir -p "$dir"
  run bash -c "curl -fsSL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/$archive.tar.xz | tar -xJ -C '$dir'" \
    || warn "could not install the $label"
  run fc-cache -f
}

install_nerd_symbols_font() { install_nerd_font NerdFontsSymbolsOnly "Symbols Nerd Font"; }
install_jetbrains_nerd_font() { install_nerd_font JetBrainsMono "JetBrainsMono Nerd Font"; }

# Updates for the toolchains that live outside the system package manager.
update_rust() { if have rustup; then log "rustup"; run rustup update; fi; }

update_node() {
  local nvm="${NVM_DIR:-$HOME/.nvm}/nvm.sh"
  if [ -s "$nvm" ]; then
    log "node (nvm) + npm globals"
    if [ "$DRY_RUN" = 1 ]; then
      echo "+ nvm install --lts --reinstall-packages-from=<current> --latest-npm"
      echo "+ nvm alias default 'lts/*'"
      echo "+ npm update -g"
    else
      # Subshell: nvm.sh isn't safe under errexit/nounset, and npm must run under the new node.
      ( set +eu; . "$nvm"
        prev=$(nvm current)
        case $prev in
          none|system|"") nvm install --lts --latest-npm ;;
          *)              nvm install --lts --reinstall-packages-from="$prev" --latest-npm ;;
        esac
        nvm alias default 'lts/*' >/dev/null   # new shells follow the latest LTS
        npm update -g )
    fi
  elif have npm; then
    # pkg-managed npm (FreeBSD) has a root-owned prefix; os_install_agents installs into ~/.local.
    log "npm globals"; run npm update -g --prefix "$HOME/.local"
  fi
}

update_dev_tools() {
  update_rust
  update_node
  if have claude; then log "claude"; run claude update; fi
  if have codegraph; then log "codegraph"; run codegraph upgrade; fi
  if have nvim; then
    log "nvim plugins + mason tools"
    run nvim --headless "+Lazy! sync" "+luafile $DOTFILES_DIR/scripts/nvim-sync.lua" +qa
  fi
}

# Point Claude Code and OpenCode at the local GitHub MCP server. The token is read from `gh` when the
# server starts, so it is never written to a config file or exported by the shell.
GITHUB_MCP_CMD='t="$(gh auth token)" || exit 1; GITHUB_PERSONAL_ACCESS_TOKEN="$t" exec github-mcp-server stdio'
register_github_mcp() {
  if have claude && ! claude mcp get github >/dev/null 2>&1; then
    log "Registering the GitHub MCP server in Claude Code"
    run claude mcp add --scope user github -- sh -c "$GITHUB_MCP_CMD" || warn "could not register it in Claude Code"
  fi
  have opencode || return 0
  local oc="$HOME/.config/opencode/opencode.jsonc"
  if [ "$DRY_RUN" = 1 ]; then echo "+ register the GitHub MCP server in $oc"; return 0; fi
  # Text edit, not a JSON rewrite, so comments survive. Replaces the old remote entry, which
  # needed an exported token; any other existing "github" entry is left alone.
  python3 -I - "$oc" "$GITHUB_MCP_CMD" <<'PY' || warn "could not edit $oc; add a local mcp server running: github-mcp-server stdio"
import json, os, re, sys
path, cmd = sys.argv[1:]
entry = '"github": ' + json.dumps({"type": "local", "command": ["sh", "-c", cmd], "enabled": True})
s = open(path).read() if os.path.exists(path) else '{\n  "$schema": "https://opencode.ai/config.json"\n}\n'
old = re.search(r'"github"\s*:\s*(?=\{)', s)
if old:
    # Parse the object to find its end: its strings contain braces too. Fails loudly on comments inside it.
    value, end = json.JSONDecoder().raw_decode(s, old.end())
    if "{env:GITHUB_PERSONAL_ACCESS_TOKEN}" not in json.dumps(value):
        sys.exit(0)
    new = s[:old.start()] + entry + s[end:]
elif re.search(r'"mcp"\s*:\s*\{', s):
    new = re.sub(r'("mcp"\s*:\s*\{)(\s*\})?', lambda m: m[1] + "\n    " + entry + ("\n  }" if m[2] else ","), s, count=1)
else:
    block = '"mcp": {\n    ' + entry + '\n  }'
    head = s.rstrip()[:-1].rstrip()
    new = head + ("" if head.endswith(("{", ",")) else ",") + "\n  " + block + "\n}\n"
os.makedirs(os.path.dirname(path), exist_ok=True)
open(path, "w").write(new)
print("opencode: registered the GitHub MCP server")
PY
}

# ---- Symlinking (install.sh and install-<thing>.sh) ----
# Honour DRY_RUN through `run`. Everything is relative to $DOTFILES_DIR and $HOME.

# link_file <repo-relative path>: symlink it into $HOME, moving a real file in the way to *.bak.
link_file() {
  local f=$1 bak
  run mkdir -p "$HOME/$(dirname "$f")"
  # Already resolves to the repo file (e.g. ~/.config/sway is itself a symlink into the repo): leave it.
  if [ "$(cd -P "$(dirname "$HOME/$f")" 2>/dev/null && pwd)/$(basename "$f")" = "$DOTFILES_DIR/$f" ]; then return 0; fi
  if [ -e "$HOME/$f" ] && [ ! -L "$HOME/$f" ]; then
    bak="$HOME/$f.bak"
    [ -e "$bak" ] && bak="$bak.$(date +%s)"
    run mv "$HOME/$f" "$bak"
  fi
  run ln -sfn "$DOTFILES_DIR/$f" "$HOME/$f"
}

# link_tracked [-x ERE] [pathspec...]: link every git-tracked file (limited to the pathspecs,
# minus the ones matching ERE) into $HOME.
link_tracked() {
  local excl="" f
  if [ "${1:-}" = -x ]; then excl=$2; shift 2; fi
  git -C "$DOTFILES_DIR" ls-files -- "$@" \
    | { if [ -n "$excl" ]; then grep -vE "$excl" || true; else cat; fi; } \
    | while read -r f; do link_file "$f"; done
}

# prune_links <dir>: drop symlinks under dir that point into this repo but whose target was deleted.
prune_links() {
  [ -d "$1" ] || return 0
  if [ "$DRY_RUN" = 1 ]; then find "$1" -type l ! -exec test -e {} \; -lname "$DOTFILES_DIR/*" -print
  else find "$1" -type l ! -exec test -e {} \; -lname "$DOTFILES_DIR/*" -print -delete; fi
}

# Per-OS alacritty settings: platform.toml (untracked) points at platform-<os>.toml (font size differs).
link_alacritty_platform() {
  local os=linux
  [ "$(uname -s)" = Darwin ] && os=macos
  run mkdir -p "$HOME/.config/alacritty"
  run ln -sfn "$DOTFILES_DIR/.config/alacritty/platform-$os.toml" "$HOME/.config/alacritty/platform.toml"
}
