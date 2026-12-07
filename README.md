<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/hero-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="docs/assets/hero-light.svg">
  <img alt="uvm" src="docs/assets/hero-light.svg" width="100%">
</picture>

<br/>

<p><strong>给 <code>uv</code> 加上命名、共享的环境管理层与按项目自动激活——获得 conda 的日常工作流，而不背负 conda 的运行时开销。</strong></p>

<p>
  <a href="CHANGELOG.md"><img src="https://img.shields.io/badge/Version-1.3.6-7C3AED?style=flat-square&labelColor=18181B" alt="Version 1.3.6" /></a>
  <a href="https://www.gnu.org/software/bash/"><img src="https://img.shields.io/badge/Shell-Bash_3.2%2B_%7C_Zsh-27272A?style=flat-square&labelColor=18181B&logo=gnubash&logoColor=E4E4E7" alt="Bash 3.2+ | Zsh" /></a>
  <a href="https://docs.astral.sh/uv/"><img src="https://img.shields.io/badge/uv-delegated-27272A?style=flat-square&labelColor=18181B&logo=astral&logoColor=E4E4E7" alt="Delegated to uv" /></a>
  <a href="https://github.com/Tendo33/uvm/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/Tendo33/uvm/ci.yml?branch=main&style=flat-square&label=CI&labelColor=18181B&color=27272A&logo=githubactions&logoColor=E4E4E7" alt="CI Status" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-3F3F46?style=flat-square&labelColor=18181B" alt="License MIT" /></a>
</p>

<p>
  <a href="#快速开始">快速开始</a> &nbsp;&middot;&nbsp;
  <a href="#核心能力">核心能力</a> &nbsp;&middot;&nbsp;
  <a href="#激活机制">激活机制</a> &nbsp;&middot;&nbsp;
  <a href="#命令参考">命令参考</a>
</p>

<sub><strong>简体中文</strong> &nbsp;·&nbsp; <a href="README_en.md">English</a></sub>

</div>

---

## 核心能力

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>01 · 命名与共享环境层</h3>
      约 3,000 行纯 Bash 薄封装（<code>bin/</code> + <code>lib/</code>），把所有解释器创建与包管理全部委托给 <code>uv</code>，用单环境单文件原子元数据（<code>~/.config/uvm/envs.d/*.env</code>）实现跨目录按名激活。
    </td>
    <td width="50%" valign="top">
      <h3>02 · 信任边界与自动激活</h3>
      通过 <code>eval "$(uvm shell-hook)"</code> 接入终端，切换目录时单遍向上查找（带 <code>$PWD</code> 缓存）最近受信任的 <code>.venv</code> 或 <code>.uvmrc</code>；本地 <code>.venv</code> 必须显式 <code>uvm trust</code> 后才会自动 source。
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>03 · 完整生命周期与镜像管理</h3>
      覆盖 <code>create</code>、<code>run</code>、<code>rename</code>、<code>clone</code>、<code>export</code> / <code>import</code>（基于 <code>uv pip</code>，无需预装 <code>pip</code>），并支持在 <code>uv.toml</code> 中按标记块管理 PyPI 与 Python 解释器镜像。
    </td>
    <td width="50%" valign="top">
      <h3>04 · 幂等配置与自检修复</h3>
      shell RC 与 <code>uv.toml</code> 均以起止注释标记块写入，重装与卸载干净幂等；内置 <code>uvm doctor</code> 分组诊断、<code>uvm repair</code> 自动修复、hook 版本漂移提醒与 <code>uvm update</code> 同步更新。
    </td>
  </tr>
</table>

<div align="center">
  <img src="docs/screenshots/environments.webp" alt="多个命名环境排成树状，其中一条路径受信任并接入终端" width="760">
  <br/>
  <sub>多个命名共享环境与受信任项目本地 <code>.venv</code> 统一纳入 shell hook 调度</sub>
</div>

### 为什么用 uvm

| 日常操作 | 仅用 `uv` | 使用 `uvm` |
| --- | --- | --- |
| 创建命名环境 | `uv venv ~/uv_envs/myenv --python 3.11` | `uvm create myenv --python 3.11` |
| 任意目录按名激活 | `source ~/uv_envs/myenv/bin/activate` | `uvm activate myenv` |
| 进入项目自动切换 | 手动激活 | `.uvmrc` 或显式信任的 `.venv` |
| 查看全部环境 | `ls ~/uv_envs` | `uvm list` / `uvm status --json` |
| 跨机器迁移环境 | 手动导出与重建 | `uvm export` / `uvm import` |

---

## 快速开始

### 一键安装（非交互式）

```bash
curl -fsSL https://raw.githubusercontent.com/Tendo33/uvm/main/install.sh | bash -s -- -y
source ~/.zshrc   # Bash 用户改为 source ~/.bashrc
```

### 基本用法

```bash
# 创建并激活命名环境
uvm create myenv --python 3.11
uvm activate myenv

# 在环境中安装包并查看状态
uv pip install requests
uvm status

# 退出当前环境，或不激活直接执行单条命令
uvm deactivate
uvm run myenv python -V
```

> [!NOTE]
> 运行要求：Bash ≥ 3.2 或 Zsh、已安装 [`uv`](https://docs.astral.sh/uv/)（交互式安装器可在 Linux / macOS 上自动协助安装 `uv`）。支持 Linux、macOS 与 Windows Git Bash；**不支持** PowerShell 与 CMD。

<details>
<summary><strong>更多安装方式、升级与卸载（Installation, Upgrade & Uninstall）</strong></summary>

### 交互式安装（首次推荐）

```bash
curl -fsSL https://raw.githubusercontent.com/Tendo33/uvm/main/install.sh -o install.sh
bash install.sh
rm install.sh
```

交互向导会询问默认环境目录、是否安装 `uv`、是否开启自动激活。Windows（Git Bash）请先在 PowerShell 中安装 `uv`：

```powershell
powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
```

### CI / 自定义参数安装

```bash
# 指定默认环境目录与 PyPI 镜像（非交互模式下缺少 uv 会直接报错）
curl -fsSL https://raw.githubusercontent.com/Tendo33/uvm/main/install.sh | bash -s -- -y --envs-dir /path/to/envs
curl -fsSL https://raw.githubusercontent.com/Tendo33/uvm/main/install.sh | bash -s -- -y --mirror https://pypi.tuna.tsinghua.edu.cn/simple

# 本地克隆安装或跳过 shell hook
git clone https://github.com/Tendo33/uvm.git && cd uvm
bash install.sh --no-shell-hook
```

### 升级与卸载

```bash
# 检查更新或升级（默认同时通过 uv self update 更新 uv）
uvm update --check
uvm update             # 升级 uvm 与 uv
uvm update --no-uv     # 仅升级 uvm
uvm update --uv        # 仅升级 uv
uvm update v1.3.6      # 安装指定版本（拒绝降级）
exec "$SHELL"          # 升级后重载 shell

# 卸载（移除二进制、库、UVM_HOME 与标记块；保留虚拟环境与 uv）
bash uninstall.sh
bash uninstall.sh --force
bash uninstall.sh --keep-shell-config
UVM_HOME=/custom/path bash uninstall.sh --force
```

</details>

---

## 激活机制

`uvm` 不接管 Python 解释器或包解析：所有 `create` 走 `uv venv`，所有包操作走 `uv pip`，`uvm` 负责元数据登记、路径信任边界与当前 shell 的激活接入。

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

### 按目录自动激活

开启 `eval "$(uvm shell-hook)"` 后，切换目录时单遍向上遍历并按以下优先级激活（离开项目树时自动退出）：

1. 最近的、已受信任的上层 `.venv`
2. 最近的、上层 `.uvmrc`

```bash
# 方式 A：自动激活项目本地 .venv
cd ~/project && uv venv && uvm trust

# 方式 B：自动激活命名共享环境
uvm create shared-311 --python 3.11
echo "shared-311" > ~/project/.uvmrc
```

> [!IMPORTANT]
> 本地 `.venv/bin/activate` 是可执行 shell 脚本。在你对其规范路径显式执行 `uvm trust` 之前，`uvm` 绝不会自动 source 它；删除环境（`uvm delete`）时也会同步清除该路径的信任记录。由 `uvm` 管理的 `.uvmrc` 命名环境无需额外信任步骤。

---

## 命令参考

日常最高频命令：

| 命令 | 说明 |
| --- | --- |
| `uvm create <name> [--python VER] [--path DIR]` | 创建命名环境并写入元数据 |
| `uvm activate <name>` / `uvm deactivate` | 在当前 shell 激活或退出环境（依赖 shell hook） |
| `uvm list [--all] [--json]` | 列出全部环境（当前激活项标绿色 `*`） |
| `uvm status [--json]` | 一眼查看当前环境、目录与登记数量 |
| `uvm run <name> <cmd...>` | 不切换当前 shell，直接在目标环境中执行命令 |
| `uvm delete <name> [--force]` | 删除环境并清理对应路径的信任记录 |
| `uvm doctor` / `uvm repair` | 分组检查安装健康度 / 清理过期元数据并重写 hook |

> [!TIP]
> 更多多环境协作、镜像配置与 CI 场景实战案例见 [docs/EXAMPLES.md](docs/EXAMPLES.md)。遇到 shell 集成或路径异常时优先运行 `uvm doctor`。

<details>
<summary><strong>完整命令参考（Full CLI Reference）</strong></summary>

### 环境生命周期

```bash
# 创建、列出与状态查看
uvm create myenv --python 3.12
uvm create myenv --path /work/envs/myenv
uvm list --all          # 显示来源列（managed / discovered）
uvm list --json         # JSON 数组输出
uvm status --json       # {"active_env":...,"active_path":...,"envs_dir":...,"records":...}

# 运行、重命名、克隆与删除
uvm run myenv pytest tests/
uvm rename myenv myenv-v2     # 仅改登记名，若有 .uvmrc 仍指向旧名会发出警告
uvm clone myenv myenv-copy    # 通过 uv pip 迁移已安装包
uvm delete myenv --force      # 拒绝删除当前激活环境，同时清理信任记录

# 导出与重建（走 uv pip freeze / install，无需环境预装 pip）
uvm export myenv > requirements.txt
uvm import restored --from requirements.txt
```

### 信任、扫描与初始化

```bash
uvm trust               # 信任当前目录的 .venv
uvm trust /path/to/.venv
uvm trust list
uvm untrust /path/to/.venv

uvm init                # 初始化配置、镜像并扫描登记默认目录已有环境
uvm scan                # 扫描默认 UVM_ENVS_DIR 并登记
uvm scan /path/to/envs  # 同 uvm register /path/to/envs
```

### 镜像与全局配置

```bash
uvm config show
uvm config get envs-dir
uvm config set envs-dir ~/my-envs

# PyPI 索引镜像（写入 uv.toml 的标记块）
uvm config mirror set https://pypi.tuna.tsinghua.edu.cn/simple
uvm config mirror show
uvm config mirror remove

# Python 解释器下载镜像（写入 uv.toml 的 python-install-mirror）
uvm config python-mirror set https://mirror.nju.edu.cn/github-release/astral-sh/python-build-standalone
uvm config python-mirror show
uvm config python-mirror remove
```

如果 `uv.toml` 中已存在同类型但非 `uvm` 管理的配置，uvm 会保持原样不做覆盖。

</details>

<details>
<summary><strong>配置路径、元数据与标记块（Configuration & Files）</strong></summary>

| 项目 | 默认路径 | 覆盖方式 |
| --- | --- | --- |
| `UVM_HOME` | `~/.config/uvm` | 安装前 export |
| `UVM_ENVS_DIR` | `~/uv_envs` | `uvm config set envs-dir` |
| 配置文件 | `~/.config/uvm/config` | 纯 `KEY="value"` 解析，不以 shell 执行 |
| 环境元数据 | `~/.config/uvm/envs.d/*.env` | 单环境单文件，`mktemp` + `mv` 原子写入 |
| uv 配置 | `~/.config/uv/uv.toml` | `XDG_CONFIG_HOME` |
| 二进制与库 | `~/.local/bin/uvm`、`~/.local/lib/uvm` | — |

安装器在 shell RC 与 `uv.toml` 中使用稳定起止标记块保证幂等性：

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

环境变量 `UV_DEFAULT_INDEX` 与 `UV_PYTHON_INSTALL_MIRROR` 会覆盖上述镜像块，`uvm config show` 会在它们生效时提示。

</details>

<details>
<summary><strong>平台支持与故障排查（Platform & Troubleshooting）</strong></summary>

### 平台支持

| 平台 | 支持状态 |
| --- | --- |
| Linux | 支持 |
| macOS | 支持 |
| Windows Git Bash | 支持（需先在 PowerShell 安装 `uv`） |
| PowerShell / CMD | 不支持 |

### 常见问题

- **`uvm: command not found`**：先执行 `source ~/.zshrc`（或 `~/.bashrc`），再运行 `uvm doctor`。若 `PATH ~/.local/bin` 显示缺失，重跑 `bash install.sh -y`。
- **`uvm activate` 提示需要 shell 集成**：运行 `uvm repair && source ~/.zshrc`。
- **已有环境未出现在 `uvm list`**：运行 `uvm repair` 或 `uvm scan`，并用 `uvm list --all` 检查。
- **自动激活未触发**：运行 `uvm doctor` 检查 hook 状态与待处理的 `.venv` 信任提示。
- **`uvm update` 后 shell 仍提示旧版本 hook**：执行 `exec "$SHELL"` 重载当前 shell。

</details>

---

<div align="center">
  <sub>Licensed under <a href="LICENSE">MIT</a> &nbsp;·&nbsp; Built by <a href="https://github.com/Tendo33">Simon Sun (@Tendo33)</a></sub>
</div>
