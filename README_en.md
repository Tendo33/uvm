<div align="center">

<img src="docs/assets/hero.webp" alt="uvm" width="100%" />

<br />

<h3>Named, shared environments and per-project auto-activation on top of <code>uv</code> — the conda workflow without conda's overhead.</h3>

<p>
  <a href="CHANGELOG.md"><img src="https://img.shields.io/badge/Version-1.3.6-8B5CF6?style=flat&labelColor=0D1117" alt="Version 1.3.6" /></a>
  <a href="https://www.gnu.org/software/bash/"><img src="https://img.shields.io/badge/Shell-Bash_3.2%2B_%7C_Zsh-1F2937?style=flat&labelColor=0D1117&logo=gnubash&logoColor=E5E7EB" alt="Bash 3.2+ | Zsh" /></a>
  <a href="https://github.com/Tendo33/uvm/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/Tendo33/uvm/ci.yml?branch=main&style=flat&label=CI&labelColor=0D1117&color=1F2937&logo=githubactions&logoColor=E5E7EB" alt="CI Status" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-1F2937?style=flat&labelColor=0D1117" alt="License MIT" /></a>
</p>

<p>
  <a href="#quick-start">Quick Start</a> &nbsp;·&nbsp;
  <a href="#highlights">Highlights</a> &nbsp;·&nbsp;
  <a href="#architecture">Architecture</a> &nbsp;·&nbsp;
  <a href="#reference">Reference</a>
</p>

<sub><a href="README.md">简体中文</a> &nbsp;/&nbsp; <strong>English</strong></sub>

<br />

<img src="docs/assets/showcase.webp" alt="uvm Terminal Showcase" width="100%" />

</div>

## Highlights

- **Named shared environment layer** — A thin ~3,000-line Bash wrapper (`bin/` + `lib/`) delegating every interpreter and package operation to `uv`, backed by atomic per-environment metadata (`~/.config/uvm/envs.d/*.env`) for activation by name from any directory.
- **Trusted auto-activation** — Hooked via `eval "$(uvm shell-hook)"` with `$PWD` caching and a single-pass upward directory scan. Prioritizes the nearest trusted `.venv`, then `.uvmrc`; local `.venv` scripts require explicit `uvm trust` before auto-sourcing.
- **Full lifecycle & mirror management** — Covers `create`, `run`, `rename`, `clone`, and `export` / `import` via `uv pip` (no pre-installed `pip` needed), plus managed PyPI and Python-download mirrors written cleanly into `uv.toml`.
- **Idempotent config & self-diagnostics** — Marked comment blocks in shell RC and `uv.toml` keep reinstalls and uninstalls clean. Ships with grouped `uvm doctor` checks, `uvm repair`, hook version-drift warnings, and `uvm update` syncing both `uvm` and `uv`.

<div align="center">

<img src="docs/screenshots/environments.webp" alt="Named environments arranged in a tree, with one trusted path connected to a terminal" width="84%" />

<sub>Shared named environments and trusted local <code>.venv</code> paths orchestrated through one shell hook</sub>

</div>

### Why uvm

| Task | Without `uvm` | With `uvm` |
| --- | --- | --- |
| Create a named env | `uv venv ~/uv_envs/myenv --python 3.11` | `uvm create myenv --python 3.11` |
| Activate by name | `source ~/uv_envs/myenv/bin/activate` | `uvm activate myenv` |
| Auto-activate per project | manual activation | `.uvmrc` or an explicitly trusted `.venv` |
| List all environments | `ls ~/uv_envs` | `uvm list` / `uvm status --json` |
| Move envs across machines | manual freeze & recreate | `uvm export` / `uvm import` |

## Quick Start

### One-Line Install (Non-Interactive)

```bash
curl -fsSL https://raw.githubusercontent.com/Tendo33/uvm/main/install.sh | bash -s -- -y
source ~/.zshrc   # Bash users: source ~/.bashrc
```

### Everyday Usage

```bash
# Create and activate a named environment
uvm create myenv --python 3.11
uvm activate myenv

# Install packages and inspect active state
uv pip install requests
uvm status

# Leave the environment, or run one-off commands without activating
uvm deactivate
uvm run myenv python -V
```

> [!NOTE]
> Requirements: Bash ≥ 3.2 or Zsh and [`uv`](https://docs.astral.sh/uv/) (the interactive installer can install `uv` for you on Linux/macOS). Supports Linux, macOS, and Windows Git Bash; PowerShell and CMD are **not** supported.

## Architecture

`uvm` never manages Python interpreters or dependency resolution itself: `create` invokes `uv venv` and package commands invoke `uv pip`. `uvm` owns environment bookkeeping, trust enforcement, and shell integration.

```mermaid
%%{init: {'theme': 'base', 'themeVariables': {'primaryColor': '#111827', 'primaryTextColor': '#F9FAFB', 'primaryBorderColor': '#374151', 'lineColor': '#6B7280', 'secondaryColor': '#1F2937', 'tertiaryColor': '#0D1117', 'fontFamily': 'ui-sans-serif, system-ui, sans-serif'}}}%%
flowchart LR
    A["uvm create myenv<br/>--python 3.11"] --> B["uv venv<br/>delegated creation"]
    B --> C["Metadata Record<br/>~/.config/uvm/envs.d/myenv.env"]
    C --> D["uvm shell-hook<br/>manual activate or cd hook"]
    D --> E["Trust Boundary<br/>.uvmrc or trusted .venv"]
    E --> F["Active Shell<br/>UVM_ACTIVE_ENV + uv / pip"]

    classDef surface fill:#111827,stroke:#374151,color:#F9FAFB,stroke-width:1.2px
    classDef accent fill:#8B5CF6,stroke:#8B5CF6,color:#FFFFFF,stroke-width:1.4px
    class A,B,C,E,F surface
    class D accent
```

### Auto-Activation

With `eval "$(uvm shell-hook)"` enabled, changing directories triggers a single upward pass in this priority order (and deactivates automatically when leaving the project tree):

1. Nearest trusted parent `.venv`
2. Nearest parent `.uvmrc`

```bash
# Option A: auto-activate a local project .venv
cd ~/project && uv venv && uvm trust

# Option B: auto-activate a shared named environment
uvm create shared-311 --python 3.11
echo "shared-311" > ~/project/.uvmrc
```

> [!IMPORTANT]
> A local `.venv/bin/activate` script is executable shell code. `uvm` never sources one automatically until you explicitly trust its canonical path with `uvm trust`, and `uvm delete` clears that trust record automatically. Shared `.uvmrc` environments managed by `uvm` require no trust step.

## Reference

Daily commands at a glance (see [docs/EXAMPLES.md](docs/EXAMPLES.md) for multi-environment, mirror, and CI walkthroughs; run `uvm doctor` first whenever shell integration behaves unexpectedly):

| Command | Purpose |
| --- | --- |
| `uvm create <name> [--python VER] [--path DIR]` | Create a named environment and register metadata |
| `uvm activate <name>` / `uvm deactivate` | Activate or leave an environment in the current shell |
| `uvm list [--all] [--json]` | List registered environments (active marked with green `*`) |
| `uvm status [--json]` | Show active environment, envs dir, and record count |
| `uvm run <name> <cmd...>` | Execute a command inside an environment without activating |
| `uvm delete <name> [--force]` | Delete an environment and clear its trust entry |
| `uvm doctor` / `uvm repair` | Grouped health check / prune stale metadata and rewrite hooks |

<details>
<summary><strong>Full Command Reference, Config Paths &amp; Marked Blocks</strong></summary>

### Environment Lifecycle

```bash
# Create, inspect, and list
uvm create myenv --python 3.12
uvm create myenv --path /work/envs/myenv
uvm list --all          # includes source column (managed / discovered)
uvm list --json         # JSON array output
uvm status --json       # {"active_env":...,"active_path":...,"envs_dir":...,"records":...}

# Run, rename, clone, and delete
uvm run myenv pytest tests/
uvm rename myenv myenv-v2     # updates metadata name; warns on stale .uvmrc references
uvm clone myenv myenv-copy    # duplicates env and ports packages via uv pip
uvm delete myenv --force      # refuses active env; removes path trust entry

# Export and import (via uv pip freeze / install — no pre-installed pip required)
uvm export myenv > requirements.txt
uvm import restored --from requirements.txt
```

### Trust, Scanning & Initialization

```bash
uvm trust               # trust ./.venv
uvm trust /path/to/.venv
uvm trust list
uvm untrust /path/to/.venv

uvm init                # initialize config, mirror, and scan default envs dir
uvm scan                # register existing venvs in UVM_ENVS_DIR
uvm scan /path/to/envs  # alias: uvm register /path/to/envs
```

### Configuration & Mirrors

```bash
uvm config show
uvm config get envs-dir
uvm config set envs-dir ~/my-envs

# PyPI package index mirror (managed block in uv.toml)
uvm config mirror set https://pypi.tuna.tsinghua.edu.cn/simple
uvm config mirror show
uvm config mirror remove

# Python interpreter download mirror (python-install-mirror in uv.toml)
uvm config python-mirror set https://mirror.nju.edu.cn/github-release/astral-sh/python-build-standalone
uvm config python-mirror show
uvm config python-mirror remove
```

If an unmanaged setting of the same kind already exists in `uv.toml`, `uvm` leaves it untouched. Environment variables `UV_DEFAULT_INDEX` and `UV_PYTHON_INSTALL_MIRROR` take precedence over these blocks, and `uvm config show` highlights when they are active.

### Configuration Paths & Marked Blocks

| Item | Default | Override / Behavior |
| --- | --- | --- |
| `UVM_HOME` | `~/.config/uvm` | export before installing |
| `UVM_ENVS_DIR` | `~/uv_envs` | `uvm config set envs-dir` |
| Config file | `~/.config/uvm/config` | parsed as `KEY="value"` lines, never sourced as shell |
| Metadata | `~/.config/uvm/envs.d/*.env` | one file per env, atomic `mktemp` + `mv` writes |
| uv config | `~/.config/uv/uv.toml` | `XDG_CONFIG_HOME` |
| Binaries & libs | `~/.local/bin/uvm`, `~/.local/lib/uvm` | — |

```bash
# >>> uvm path >>>
export PATH="${HOME}/.local/bin:$PATH"
# <<< uvm path <<<

# >>> uvm shell >>>
eval "$(uvm shell-hook)"
# <<< uvm shell <<<
```

```toml
# >>> uvm mirror >>>
[[index]]
url = "https://pypi.tuna.tsinghua.edu.cn/simple"
default = true
# <<< uvm mirror <<<
```

</details>

<details>
<summary><strong>Advanced Install, Upgrade/Uninstall, Platforms &amp; Troubleshooting</strong></summary>

### Interactive & Custom-Flag Install

```bash
# Interactive wizard (recommended first time: envs dir, uv install, auto-activation)
curl -fsSL https://raw.githubusercontent.com/Tendo33/uvm/main/install.sh -o install.sh
bash install.sh
rm install.sh

# CI / custom flags (missing uv is a hard error in -y mode)
curl -fsSL https://raw.githubusercontent.com/Tendo33/uvm/main/install.sh | bash -s -- -y --envs-dir /path/to/envs
curl -fsSL https://raw.githubusercontent.com/Tendo33/uvm/main/install.sh | bash -s -- -y --mirror https://pypi.tuna.tsinghua.edu.cn/simple

# Local dev clone or install without shell hook
git clone https://github.com/Tendo33/uvm.git && cd uvm
bash install.sh --no-shell-hook
```

On Windows (Git Bash), install `uv` in PowerShell first:

```powershell
powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
```

### Upgrade & Uninstall

```bash
# Check or upgrade (also runs uv self update by default)
uvm update --check
uvm update             # upgrade uvm and uv
uvm update --no-uv     # upgrade uvm only
uvm update --uv        # upgrade uv only
uvm update v1.3.6      # pin target release (downgrades are refused)
exec "$SHELL"          # reload shell after upgrading

# Uninstall (removes binary, libs, UVM_HOME, and marked blocks; keeps your venvs and uv)
bash uninstall.sh
bash uninstall.sh --force
bash uninstall.sh --keep-shell-config
UVM_HOME=/custom/path bash uninstall.sh --force
```

### Platform Support

| Platform | Status |
| --- | --- |
| Linux | Supported |
| macOS | Supported |
| Windows Git Bash | Supported (install `uv` in PowerShell first) |
| PowerShell / CMD | Not supported |

### Common Fixes

- **`uvm: command not found`**: run `source ~/.zshrc` (or `~/.bashrc`), then `uvm doctor`. If `PATH ~/.local/bin` reports missing, re-run `bash install.sh -y`.
- **`uvm activate` asks for shell integration**: run `uvm repair && source ~/.zshrc`.
- **Environment missing from `uvm list`**: run `uvm repair` or `uvm scan`, then inspect `uvm list --all`.
- **Auto-activation not firing**: run `uvm doctor` to inspect hook status and pending `.venv` trust warnings.
- **Old hook version after `uvm update`**: reload your shell with `exec "$SHELL"`.

</details>

---

<div align="center">
  <sub>Licensed under <a href="LICENSE">MIT</a> &nbsp;·&nbsp; Built by <a href="https://github.com/Tendo33">Simon Sun (@Tendo33)</a></sub>
</div>
