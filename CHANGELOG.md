# Changelog

All notable changes to this project are documented here.

Format follows [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).
Versions follow [Semantic Versioning](https://semver.org/).

---

## [1.3.6] — 2026-12-04

### Changed
- `uvm list` and `uvm list --json` avoid per-environment `basename`, `grep`, and subshell forks, and `uvm_json_escape` uses a fast path when strings contain no JSON control characters.
- `uvm_parent_dir` writes directly to a caller variable via `printf -v`, and `.uvmrc` reading uses shell builtins instead of `head | tr`, reducing subshell forks in the shell auto-activation hook.
- `scan_and_register_envs` computes the timestamp once per scan, and `init_uvm_config` skips `mkdir -p` when metadata directories already exist.

### Fixed
- Replaced all variable `printf` format strings with constant format strings and ANSI-C color definitions, fixing a format-string injection vector in the `.uvmrc` warning and removing all `SC2059` ShellCheck suppressions (now enforced in CI).

---

## [1.3.5] — 2026-11-30

### Changed
- Every document is linked from the README, and screenshots live in one directory.
- `init` and `scan` are documented in both README editions.

---

## [1.3.4] — 2026-11-18

### Changed
- The auto-activation hook walks the directory tree once instead of twice. Finding a `.venv` and a `.uvmrc` used to be two separate upward walks; `uvm_find_upward_targets` reports both from a single pass.
- Parent directories are computed with parameter expansion (`uvm_parent_dir`) instead of forking `dirname` for every level. The hook runs on every `cd`, so the forks dominated its cost: 17.9 ms → 4.7 ms per call on a project four levels deep.

### Fixed
- `uvm_generate_shell_hook` now exports `uvm_parent_dir` and `uvm_find_upward_targets`. Without them the generated hook called an undefined function and `.uvmrc` auto-activation silently stopped working in the user's shell.

### Added
- Tests that load the generated hook text in a clean shell: one checks every function the hook calls is defined by it, the other checks `.uvmrc` auto-activation resolves end to end. The existing suite sourced the library directly, so it could not see a missing export.

---

## [1.3.3] — 2026-11-17

### Fixed
- ShellCheck SC2119: `uvm_status` in dispatcher now passes `"$@"`
- ShellCheck SC2088: tilde in quoted string replaced with `$HOME` in hook drift warning
- BATS test for `uvm_doctor` updated to match new grouped output (`Records` instead of `Metadata records`)

---

## [1.3.1] — 2026-11-17

### Changed
- `uvm update` now also updates `uv` by default via `uv self update`; pass `--no-uv` to skip
- `uvm update --uv` updates only `uv` without touching `uvm`
- `uvm update --check` now reports both `uvm` and `uv` version status side by side
- Bash and Zsh completions updated to offer `--no-uv` and `--uv` flags for `uvm update`

---

## [1.3.0] — 2026-11-17

### Added
- `uvm status` shows the active environment, envs-dir, and record count at a glance; `--json` flag for machine-readable output
- `uvm rename` warns when `.uvmrc` files in the current directory tree still reference the old name after a rename
- `uvm delete` now clears the trust entry for the deleted path so a future venv at the same location is not silently auto-activated
- Hook version drift detection: after `uvm update`, the shell hook warns once per session if its embedded version does not match the installed binary, prompting a shell reload
- `uvm update --check` now uses the GitHub releases API for the `latest` channel instead of downloading the full installer — much lighter and no temp file

### Changed
- `uvm_auto_activate` caches `$PWD` and re-detects only when the directory changes, eliminating redundant filesystem traversal on every prompt (significant on NFS or deep directory trees)
- `uvm trust` invalidates the auto-activation cache immediately so a trust-then-activate flow in the same directory works without changing directories
- `uvm list` does a two-pass scan to compute column width dynamically; long environment names no longer break column alignment
- `uvm list`, `uvm doctor`, and `uvm status` output uses color and bold when stdout is a terminal; piped output is plain text
- `uvm doctor` output is grouped into Installation, Configuration, Shell integration, and Metadata sections with `[OK]` / `[WARN]` prefixes
- CI `consistency` job now extracts the version dynamically from `bin/uvm` instead of hardcoding it, so it stays correct across releases automatically
- CI smoke matrix now includes `ubuntu-latest` alongside macOS and Windows Git Bash
- README and README_CN fully rewritten: Why uvm → Quick start → Install → Common commands → Full reference → Auto-activation → Configuration → Troubleshooting → Uninstall
- Non-interactive pipe installation (`curl … | bash -s -- -y`) is now documented and tested

### Fixed
- `uvm delete` no longer leaves a stale trust entry that would silently auto-activate a future venv at the same path
- `uvm rename` no longer silently leaves `.uvmrc` references pointing at a name that no longer exists

---

## [1.2.3] — 2026-10-08

### Added
- `uvm config get/set envs-dir` changes the directory for new environments and registers the environments already inside it
- `uvm config python-mirror set|show|remove` manages uv's `python-install-mirror` for Python interpreter downloads
- `uvm update --check` reports the installed and available versions without installing
- Installer option `--no-shell-hook`

### Changed
- `uvm config show` lists every effective setting, including the uv config file and both mirror URLs; `config mirror show` prints the configured URL
- `uvm update` skips reinstalling when already on the latest release, keeps auto-activation off for users who installed without it, and reminds you to restart the shell
- The uvm config file is parsed as `KEY="value"` lines instead of being sourced as shell code, and writes keep unrelated lines; the `printf %q` format written by earlier releases is still read
- An unmanaged `python-install-mirror` no longer blocks `config mirror set`; only an unmanaged `[[index]]` does
- Interactive reinstall offers the configured environment directory as the default
- Removed the unused `templates/uv.toml.template`

### Fixed
- `uvm update` no longer ends with a bash `syntax error` and exit code 2 after a successful update: the installer now swaps files in with an atomic `mv` instead of overwriting the running `bin/uvm`, and `bin/uvm` exits on the same line that calls `main`

---

## [1.2.2] — 2026-10-08

### Changed
- CI now tests uv 0.10.0, 0.12.23, and `latest`, and runs weekly to catch regressions from new uv releases
- The install-and-lifecycle smoke test now runs on both macOS and Windows Git Bash against uv 0.12.23 and `latest`, and checks that uv itself reads the mirror block, including with `XDG_CONFIG_HOME` set
- `uvm doctor` shows the resolved uv config file and reports stale mirror blocks

### Fixed
- Mirror configuration is written where uv actually reads it: `$XDG_CONFIG_HOME/uv/uv.toml` when set, and `%APPDATA%\uv\uv.toml` on Windows Git Bash
- Managed mirror blocks left by earlier releases in an ignored `~/.config/uv/uv.toml` are removed on the next `config mirror set` or `config mirror remove`

---

## [1.2.1] — 2026-08-07

### Added
- Explicit `uvm trust`, `uvm untrust`, and `uvm trust --list` controls for local project virtual environments
- CI coverage across Ubuntu, macOS, Windows Git Bash, uv 0.10.0, and uv 0.12.2

### Changed
- Package clone, export, and import now use `uv pip --python` and work with standard uv environments that do not contain pip
- `rename` now changes only the managed name and preserves the virtual environment directory
- Custom environment paths and installer environment roots are stored as canonical absolute paths
- Self-update preserves the configured environment root and refuses to install an older release
- Release creation now depends on the reusable quality workflow

### Fixed
- Mirror configuration now emits only supported `[[index]]` TOML and validates it with uv before installation
- JSON output now escapes names, paths, versions, and timestamps correctly
- Missing CLI and installer option values now fail immediately instead of looping or shifting invalid arguments
- Clone and import failures are propagated and partially-created managed environments are rolled back
- Interactive installer answers are no longer lost through command substitution
- Bash prompt hooks preserve command exit status and support both scalar and array `PROMPT_COMMAND`

### Security
- Local `.venv/bin/activate` scripts are never sourced by automatic activation until the canonical environment path is explicitly trusted
- Mirror URLs reject unsafe characters and unmanaged mirror ownership is detected before writing

## [1.2.0] — 2026-04-26

### Added
- `uvm run <env> <cmd>` — execute a command inside an environment without activating it
- `uvm rename <old> <new>` — rename an environment (moves directory when under `UVM_ENVS_DIR`)
- `uvm clone <src> <dst>` — clone an environment and its installed packages
- `uvm export <env>` — print installed packages (`pip freeze`) to stdout
- `uvm import <env> --from <file>` — create environment and install from a requirements file
- `uvm update` — self-update uvm from the latest release
- `uvm list --json` — machine-readable JSON output for scripting
- `uvm config mirror set <url>` / `mirror remove` / `mirror show` — granular mirror management
- Bash tab-completion (`completions/uvm.bash`)
- Zsh tab-completion (`completions/_uvm`)
- macOS added to BATS CI matrix

### Changed
- Mirror configuration is now opt-in: `setup_uv_mirror` requires an explicit URL; non-interactive install no longer silently writes a Chinese mirror
- `install.sh` gains `--mirror <url>` and `--no-mirror` flags; interactive wizard asks for mirror URL
- `uvm repair` no longer re-applies the mirror block unless one was already configured
- `uvm doctor` now prints actionable fix hints next to each problem status
- `uvm create` post-success message adapts to whether shell integration is loaded in the current session
- `get_shell_rc_file` on Windows Git Bash now returns `~/.bash_profile` (login shell RC) instead of `~/.bashrc`
- `uvm_get_iso_timestamp` falls back to BSD-compatible `date -u` on macOS
- Help text updated to document all new commands

### Security
- `uvm_load_env_record` and `_uvm_hook_get_env_path` replaced `source "$record_file"` with a safe key=value line parser — injected shell code in metadata files can no longer execute
- `uvm_write_env_record_unlocked` now writes plain single-quoted values instead of `printf '%q'` output, consistent with the new parser

### Removed
- `fix-shell-hook.sh` — fully superseded by `uvm repair`

---

## [1.1.1] - 2026-04-12

### Fixed
- Installer now respects an externally supplied `UVM_HOME` instead of forcing `~/.config/uvm`
- Release-scoped `install.sh` now keeps remote downloads pinned to the matching `v<version>` ref by default
- Uninstall now respects an explicitly supplied `UVM_HOME` and still reports the configured managed environments directory

### Changed
- Added release checks to verify `bin/uvm`, `install.sh`, and the installer download ref stay aligned with the release tag
- Expanded BATS coverage around installer and uninstaller configuration behavior

---

## [1.1.0] - 2026-04-12

### Changed
- Reworked metadata storage to managed record files under `envs.d/`
- Added `uvm doctor` and `uvm repair`
- Hardened environment name validation and delete-path safety checks
- Switched shell integration and mirror configuration to managed block updates
- Rebuilt install/uninstall flows around the shared configuration layer
- Added Windows Git Bash smoke coverage in CI

---

## [1.0.5] - 2026-02-25

### Fixed
- CI build: fixed "file changed as we read it" error during GitHub Release packaging

---

## [1.0.4] - 2026-02-24

### Fixed
- CI quality: resolved all ShellCheck static analysis warnings (SC2155, SC2034, SC1090)
  - SC2155: split `local var=$(cmd)` into two-step assignments to avoid masking return values (26 instances)
  - SC2034: removed/renamed unused variables `is_remote_install`, `show_all`
  - SC1090: added `# shellcheck source=/dev/null` directives for non-constant `source` paths

---

## [1.0.3] - 2026-02-24

### Security
- Path traversal protection: environment names in `.uvmrc` are now validated against the whitelist `^[a-zA-Z0-9_-]+$`, rejecting `../` and special characters
- Command injection fix: replaced `eval echo "$path"` in `install.sh` with safe Bash parameter expansion `"${path/#\~/$HOME}"`

### Changed
- Auto-activation upward search depth capped at 5 levels to avoid unnecessary disk I/O in deeply nested directories

### Added
- GitHub Actions CI (`.github/workflows/ci.yml`): ShellCheck, cross-platform syntax checks (Ubuntu + macOS), BATS tests, security regression tests
- GitHub Actions Release (`.github/workflows/release.yml`): version consistency validation, packaging, and GitHub Release creation on `v*` tags
- BATS test suite (`tests/uvm.bats`) covering core commands and security regression cases

---

## [1.0.2] - 2025-12-26

### Changed
- Installer and uninstaller rewritten to download-then-execute pattern, enabling interactive prompts when piped from curl
- Users can now customise install options interactively

---

## [1.0.1] - 2025-12-26

### Fixed
- Critical: fixed config file corruption during interactive install when `check_uv()` stdout polluted the config file
- Added `>&2` redirects to prevent stdout contamination from UV version output

### Added
- One-command remote install via curl/wget
- `uninstall.sh` with interactive and force modes
- Uninstall documentation (`project_document/UNINSTALL.md`)
- Automatic shell config backup on uninstall

### Changed
- Simplified interactive install prompts
- Improved environment directory selection UX

---

## [1.0.0] - 2025-12-26

### Added
- Initial release of uvm (UV Manager)
- Core commands: `create`, `activate`, `deactivate`, `delete`, `list`
- Auto-activation with two modes: local `.venv` (priority 1) and `.uvmrc` shared environment (priority 2)
- Cross-platform support: Linux, macOS, Windows Git Bash
- Shell integration via `uvm shell-hook`
- Configuration management: `uvm config`
- Install script with dependency checks
- MIT license

---

[Unreleased]: https://github.com/Tendo33/uvm/compare/v1.2.3...HEAD
[1.2.3]: https://github.com/Tendo33/uvm/releases/tag/v1.2.3
[1.2.2]: https://github.com/Tendo33/uvm/releases/tag/v1.2.2
[1.2.1]: https://github.com/Tendo33/uvm/releases/tag/v1.2.1
[1.2.0]: https://github.com/Tendo33/uvm/releases/tag/v1.2.0
[1.1.1]: https://github.com/Tendo33/uvm/releases/tag/v1.1.1
[1.1.0]: https://github.com/Tendo33/uvm/releases/tag/v1.1.0
[1.0.5]: https://github.com/Tendo33/uvm/releases/tag/v1.0.5
[1.0.4]: https://github.com/Tendo33/uvm/releases/tag/v1.0.4
[1.0.3]: https://github.com/Tendo33/uvm/releases/tag/v1.0.3
[1.0.2]: https://github.com/Tendo33/uvm/releases/tag/v1.0.2
[1.0.1]: https://github.com/Tendo33/uvm/releases/tag/v1.0.1
[1.0.0]: https://github.com/Tendo33/uvm/releases/tag/v1.0.0
