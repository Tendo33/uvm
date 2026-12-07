<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/hero-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="docs/assets/hero-light.svg">
  <img alt="uvm" src="docs/assets/hero-light.svg" width="100%">
</picture>

<br/>

<p><strong>Named, shared environments and per-project auto-activation on top of <code>uv</code> — the conda workflow without conda's overhead.</strong></p>

<p>
  <a href="CHANGELOG.md"><img src="https://img.shields.io/badge/Version-1.3.6-7C3AED?style=flat-square&labelColor=18181B" alt="Version 1.3.6" /></a>
  <a href="https://www.gnu.org/software/bash/"><img src="https://img.shields.io/badge/Shell-Bash_3.2%2B_%7C_Zsh-27272A?style=flat-square&labelColor=18181B&logo=gnubash&logoColor=E4E4E7" alt="Bash 3.2+ | Zsh" /></a>
  <a href="https://docs.astral.sh/uv/"><img src="https://img.shields.io/badge/uv-delegated-27272A?style=flat-square&labelColor=18181B&logo=astral&logoColor=E4E4E7" alt="Delegated to uv" /></a>
  <a href="https://github.com/Tendo33/uvm/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/Tendo33/uvm/ci.yml?branch=main&style=flat-square&label=CI&labelColor=18181B&color=27272A&logo=githubactions&logoColor=E4E4E7" alt="CI Status" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-3F3F46?style=flat-square&labelColor=18181B" alt="License MIT" /></a>
</p>

<p>
  <a href="#quick-start">Quick Start</a> &nbsp;&middot;&nbsp;
  <a href="#capabilities">Capabilities</a> &nbsp;&middot;&nbsp;
  <a href="#architecture">Architecture</a> &nbsp;&middot;&nbsp;
  <a href="#reference">Reference</a>
</p>

<sub><a href="README.md">简体中文</a> &nbsp;·&nbsp; <strong>English</strong></sub>

</div>

---

## Capabilities

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>01 · Named Shared Environments</h3>
      A thin ~3,000-line Bash layer (<code>bin/</code> + <code>lib/</code>) that delegates every interpreter and package operation to <code>uv</code>, using atomic per-environment metadata (<code>~/.config/uvm/envs.d/*.env</code>) for activation by name from any directory.
    </td>
    <td width="50%" valign="top">
      <h3>02 · Trusted Auto-Activation</h3>
      Integrated via <code>eval "$(uvm shell-hook)"</code> with <code>$PWD</code> caching and a single-pass upward directory scan. Prioritizes the nearest trusted <code>.venv</code>, then <code>.uvmrc</code>; local <code>.venv</code> scripts require explicit <code>uvm trust</code> before auto-sourcing.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>03 · Full Lifecycle & Mirror Controls</h3>
      Covers <code>create</code>, <code>run</code>, <code>rename</code>, <code>clone</code>, and <code>export</code> / <code>import</code> via <code>uv pip</code> (no pre-installed <code>pip</code> needed), plus managed PyPI and Python-download mirrors written cleanly to <code>uv.toml</code>.
    </td>
    <td width="50%" valign="top">
      <h3>04 · Idempotent Hooks & Diagnostics</h3>
      Marked blocks in shell RC and <code>uv.toml</code> keep reinstalls and uninstalls clean. Ships with grouped <code>uvm doctor</code> checks, <code>uvm repair</code>, hook version-drift warnings, and <code>uvm update</code> syncing both <code>uvm</code> and <code>uv</code>.
    </td>
  </tr>
</table>

<div align="center">
  <img src="docs/screenshots/environments.webp" alt="Named environments arranged in a tree, with one trusted path connected to a terminal" width="760">
  <br/>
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

---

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

<details>
<summary><strong>Installation Options, Upgrade & Uninstall</strong></summary>

### Interactive Install (Recommended First Time)

```bash
curl -fsSL https://raw.githubusercontent.com/Tendo33/uvm/main/install.sh -o install.sh
bash install.sh
rm install.sh
```

The wizard asks for your environment directory, whether to install `uv`, and whether to enable auto-activation. On Windows (Git Bash), install `uv` in PowerShell first:

```powershell
powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
```

### CI / Custom Flags

```bash
# Custom environment directory and PyPI mirror (missing uv is a hard error in -y mode)
curl -fsSL https://raw.githubusercontent.com/Tendo33/uvm/main/install.sh | bash -s -- -y --envs-dir /path/to/envs
curl -fsSL https://raw.githubusercontent.com/Tendo33/uvm/main/install.sh | bash -s -- -y --mirror https://pypi.tuna.tsinghua.edu.cn/simple

# Local dev clone or install without shell hook
git clone https://github.com/Tendo33/uvm.git && cd uvm
bash install.sh --no-shell-hook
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

</details>

---

## Architecture

`uvm` never manages Python interpreters or dependency resolution itself: `create` invokes `uv venv` and package commands invoke `uv pip`. `uvm` owns environment bookkeeping, trust enforcement, and shell integration.

```mermaid
%%{init: {'theme': 'base', 'themeVariables': {'primaryColor': '#18181B', 'primaryTextColor': '#F4F4F5', 'primaryBorderColor': '#3F3F46', 'lineColor': '#71717A', 'secondaryColor': '#27272A', 'tertiaryColor': '#09090B', 'fontFamily': 'ui-sans-serif, system-ui, sans-serif'}}}%%
flowchart LR
    A["uvm create myenv<br/>--python 3.11"] --> B["uv venv<br/>delegated creation"]
    B --> C["Metadata Record<br/>~/.config/uvm/envs.d/myenv.env"]
    C --> D["uvm shell-hook<br/>manual activate or cd hook"]
    D --> E["Trust Boundary<br/>.uvmrc or trusted .venv"]
    E --> F["Active Shell<br/>UVM_ACTIVE_ENV + uv / pip"]

    classDef surface fill:#18181B,stroke:#3F3F46,color:#F4F4F5,stroke-width:1.2px
    classDef accent fill:#7C3AED,stroke:#7C3AED,color:#FFFFFF,stroke-width:1.4px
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

---

## Reference

Daily commands at a glance:

| Command | Purpose |
| --- | --- |
| `uvm create <name> [--python VER] [--path DIR]` | Create a named environment and register metadata |
| `uvm activate <name>` / `uvm deactivate` | Activate or leave an environment in the current shell |
| `uvm list [--all] [--json]` | List registered environments (active marked with green `*`) |
| `uvm status [--json]` | Show active environment, envs dir, and record count |
| `uvm run <name> <cmd...>` | Execute a command inside an environment without activating |
| `uvm delete <name> [--force]` | Delete an environment and clear its trust entry |
| `uvm doctor` / `uvm repair` | Grouped health check / prune stale metadata and rewrite hooks |

> [!TIP]
> Longer multi-environment, mirror, and CI walkthroughs live in [docs/EXAMPLES.md](docs/EXAMPLES.md). Run `uvm doctor` first whenever shell integration or auto-activation behaves unexpectedly.

<details>
<summary><strong>Full Command Reference</strong></summary>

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

If an unmanaged setting of the same kind already exists in `uv.toml`, `uvm` leaves it untouched.

</details>

<details>
<summary><strong>Configuration Paths, Metadata & Marked Blocks</strong></summary>

| Item | Default | Override / Behavior |
| --- | --- | --- |
| `UVM_HOME` | `~/.config/uvm` | export before installing |
| `UVM_ENVS_DIR` | `~/uv_envs` | `uvm config set envs-dir` |
| Config file | `~/.config/uvm/config` | parsed as `KEY="value"` lines, never sourced as shell |
| Metadata | `~/.config/uvm/envs.d/*.env` | one file per env, atomic `mktemp` + `mv` writes |
| uv config | `~/.config/uv/uv.toml` | `XDG_CONFIG_HOME` |
| Binaries & libs | `~/.local/bin/uvm`, `~/.local/lib/uvm` | — |

The installer writes stable marker blocks into your shell RC and `uv.toml` so install, repair, reinstall, and uninstall remain idempotent:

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

Environment variables `UV_DEFAULT_INDEX` and `UV_PYTHON_INSTALL_MIRROR` take precedence over these blocks, and `uvm config show` highlights when they are active.

</details>

<details>
<summary><strong>Platform Support & Troubleshooting</strong></summary>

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
