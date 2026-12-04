#!/bin/bash

uvm_get_home() {
    echo "${UVM_HOME:-${HOME}/.config/uvm}"
}

uvm_get_default_envs_dir() {
    echo "${UVM_ENVS_DIR:-${HOME}/uv_envs}"
}

uvm_get_config_file() {
    echo "$(uvm_get_home)/config"
}

# Reads KEY from the uvm config file without executing it. Accepts the current
# KEY="value" format and the printf %q output written by uvm <= 1.2.2.
uvm_read_config_value() {
    local key="$1"
    local config_file="${2:-$(uvm_get_config_file)}"
    local line
    local value=""
    local found=1

    [ -f "$config_file" ] || return 1
    while IFS= read -r line || [ -n "$line" ]; do
        line="${line%$'\r'}"
        case "$line" in
            "${key}="*)
                value="${line#*=}"
                found=0
                ;;
        esac
    done < "$config_file"
    [ "$found" -eq 0 ] || return 1

    case "$value" in
        \"*\")
            value="${value#\"}"
            value="${value%\"}"
            ;;
        \'*\')
            value="${value#\'}"
            value="${value%\'}"
            ;;
        *\\*)
            value=$(printf '%s\n' "$value" | sed 's/\\\(.\)/\1/g')
            ;;
    esac
    printf '%s\n' "$value"
}

# Sets KEY in the uvm config file, keeping every other line intact.
uvm_write_config_value() {
    local key="$1"
    local value="$2"
    local config_file
    local temp_file

    if uvm_value_has_line_break "$value" || [[ "$value" == *'"'* ]]; then
        echo "Error: Config values cannot contain line breaks or double quotes" >&2
        return 1
    fi

    config_file=$(uvm_get_config_file)
    mkdir -p "$(dirname "$config_file")" || return 1
    temp_file=$(mktemp "${config_file}.XXXXXX") || return 1
    if [ -f "$config_file" ]; then
        grep -v "^${key}=" "$config_file" > "$temp_file" || true
    fi
    printf '%s="%s"\n' "$key" "$value" >> "$temp_file"
    mv "$temp_file" "$config_file"
}

uvm_get_env_records_dir() {
    echo "$(uvm_get_home)/envs.d"
}

uvm_get_lock_root() {
    echo "$(uvm_get_home)/locks"
}

uvm_get_legacy_envs_file() {
    echo "$(uvm_get_home)/envs.json"
}

# Mirrors uv's user-level config lookup:
# %APPDATA%\uv on Windows, otherwise $XDG_CONFIG_HOME/uv (absolute only) or ~/.config/uv.
uvm_get_uv_config_dir() {
    local platform="${UVM_PLATFORM_OVERRIDE:-$(uvm_detect_platform)}"

    if [ "$platform" = "windows" ] && [ -n "${APPDATA:-}" ]; then
        if command -v cygpath >/dev/null 2>&1; then
            echo "$(cygpath -u "$APPDATA")/uv"
        else
            echo "${APPDATA}/uv"
        fi
        return 0
    fi

    case "${XDG_CONFIG_HOME:-}" in
        /*)
            echo "${XDG_CONFIG_HOME%/}/uv"
            ;;
        *)
            echo "${HOME}/.config/uv"
            ;;
    esac
}

uvm_get_uv_config_file() {
    echo "$(uvm_get_uv_config_dir)/uv.toml"
}

# uvm <= 1.2.1 always wrote the mirror block here, even where uv does not read it.
uvm_get_legacy_uv_config_file() {
    echo "${HOME}/.config/uv/uv.toml"
}

# Prints the legacy uv.toml path when it holds a managed mirror block that uv ignores.
uvm_get_stale_mirror_config_file() {
    local legacy_file
    legacy_file=$(uvm_get_legacy_uv_config_file)

    [ "$legacy_file" != "$(uvm_get_uv_config_file)" ] || return 1
    uvm_file_contains_managed_block \
        "$legacy_file" \
        "$(uvm_get_mirror_start_marker)" \
        "$(uvm_get_mirror_end_marker)" || return 1
    echo "$legacy_file"
}

uvm_remove_stale_mirror_config() {
    local stale_file
    stale_file=$(uvm_get_stale_mirror_config_file) || return 0

    uvm_remove_managed_block \
        "$stale_file" \
        "$(uvm_get_mirror_start_marker)" \
        "$(uvm_get_mirror_end_marker)" || return 1
    echo "Removed stale mirror block from ${stale_file}"
}

uvm_get_trusted_envs_file() {
    echo "$(uvm_get_home)/trusted-local-envs"
}

uvm_get_shell_hook_start_marker() {
    echo "# >>> uvm shell >>>"
}

uvm_get_shell_hook_end_marker() {
    echo "# <<< uvm shell <<<"
}

uvm_get_mirror_start_marker() {
    echo "# >>> uvm mirror >>>"
}

uvm_get_mirror_end_marker() {
    echo "# <<< uvm mirror <<<"
}

uvm_detect_platform() {
    case "$(uname -s)" in
        Linux*)
            echo "linux"
            ;;
        Darwin*)
            echo "macos"
            ;;
        CYGWIN*|MINGW*|MSYS*)
            echo "windows"
            ;;
        *)
            echo "unknown"
            ;;
    esac
}

uvm_get_iso_timestamp() {
    # GNU date supports -Iseconds; BSD date (macOS) does not.
    # Fall back to an equivalent format that works on both.
    if date -Iseconds >/dev/null 2>&1; then
        date -Iseconds
    else
        # BSD date: produce RFC 3339 / ISO 8601 compatible output
        date -u +"%Y-%m-%dT%H:%M:%SZ"
    fi
}

uvm_resolve_dir_path() {
    local path="$1"

    if [ -z "$path" ] || [ ! -d "$path" ]; then
        return 1
    fi

    (
        cd "$path" >/dev/null 2>&1 && pwd -P
    )
}

uvm_resolve_existing_path() {
    local path="$1"

    if [ -z "$path" ] || [ ! -e "$path" ]; then
        return 1
    fi

    if [ -d "$path" ]; then
        uvm_resolve_dir_path "$path"
        return $?
    fi

    local dir_name
    local base_name

    dir_name=$(dirname "$path")
    base_name=$(basename "$path")
    dir_name=$(uvm_resolve_dir_path "$dir_name") || return 1
    printf '%s/%s\n' "$dir_name" "$base_name"
}

uvm_resolve_target_path() {
    local path="$1"
    local parent_dir
    local base_name
    local resolved_parent

    [ -n "$path" ] || return 1
    parent_dir=$(dirname "$path")
    base_name=$(basename "$path")
    [ -n "$base_name" ] && [ "$base_name" != "." ] && [ "$base_name" != ".." ] || return 1
    [ -d "$parent_dir" ] || return 1
    resolved_parent=$(uvm_resolve_dir_path "$parent_dir") || return 1
    printf '%s/%s\n' "$resolved_parent" "$base_name"
}

uvm_path_is_within() {
    local root_path="$1"
    local candidate_path="$2"
    local resolved_root
    local resolved_candidate

    resolved_root=$(uvm_resolve_existing_path "$root_path") || return 1
    resolved_candidate=$(uvm_resolve_existing_path "$candidate_path") || return 1

    case "${resolved_candidate}/" in
        "${resolved_root}/"*)
            return 0
            ;;
        *)
            return 1
            ;;
    esac
}

uvm_is_valid_env_name() {
    local env_name="$1"

    [ -n "$env_name" ] || return 1

    case "$env_name" in
        *[!/A-Za-z0-9._-]*)
            return 1
            ;;
        .*|*..*|*/*|*\\*)
            return 1
            ;;
        *)
            return 0
            ;;
    esac
}

uvm_value_has_line_break() {
    case "$1" in
        *$'\n'*|*$'\r'*) return 0 ;;
        *) return 1 ;;
    esac
}

uvm_json_escape() {
    local value="$1"
    local result=""
    local char
    local code
    local escaped
    local index=0
    local length=${#value}

    # Ordinary paths and versions need only two substitutions. Keep the
    # character loop for values containing JSON control characters.
    if [[ "$value" != *[$'\001'-$'\037']* ]]; then
        result="${value//\\/\\\\}"
        result="${result//\"/\\\"}"
        index="$length"
    fi

    while [ "$index" -lt "$length" ]; do
        char="${value:$index:1}"
        # shellcheck disable=SC1003 # The case pattern is a literal backslash.
        case "$char" in
            '"') result="${result}\\\"" ;;
            '\') result="${result}\\\\" ;;
            $'\b') result="${result}\\b" ;;
            $'\f') result="${result}\\f" ;;
            $'\n') result="${result}\\n" ;;
            $'\r') result="${result}\\r" ;;
            $'\t') result="${result}\\t" ;;
            *)
                printf -v code '%d' "'$char"
                if [ "$code" -ge 0 ] && [ "$code" -lt 32 ]; then
                    printf -v escaped '\\u%04x' "$code"
                    result="${result}${escaped}"
                else
                    result="${result}${char}"
                fi
                ;;
        esac
        index=$((index + 1))
    done

    if [ -n "${2:-}" ]; then
        printf -v "$2" '%s' "$result"
    else
        printf '%s' "$result"
    fi
}

uvm_version_is_at_least() {
    local candidate="${1#v}"
    local minimum="${2#v}"

    awk -v candidate="$candidate" -v minimum="$minimum" 'BEGIN {
        sub(/-.*/, "", candidate)
        sub(/-.*/, "", minimum)
        split(candidate, c, ".")
        split(minimum, m, ".")
        for (i = 1; i <= 3; i++) {
            cv = c[i] + 0
            mv = m[i] + 0
            if (cv > mv) exit 0
            if (cv < mv) exit 1
        }
        exit 0
    }'
}

uvm_env_activate_script() {
    local env_path="$1"

    if [ -f "${env_path}/bin/activate" ]; then
        echo "${env_path}/bin/activate"
        return 0
    fi

    if [ -f "${env_path}/Scripts/activate" ]; then
        echo "${env_path}/Scripts/activate"
        return 0
    fi

    return 1
}

uvm_env_python_binary() {
    local env_path="$1"

    if [ -f "${env_path}/bin/python" ]; then
        echo "${env_path}/bin/python"
        return 0
    fi

    if [ -f "${env_path}/Scripts/python.exe" ]; then
        echo "${env_path}/Scripts/python.exe"
        return 0
    fi

    return 1
}

uvm_is_valid_uv_env() {
    local env_path="$1"

    [ -d "$env_path" ] || return 1
    [ -f "${env_path}/pyvenv.cfg" ] || return 1
    [ -f "$env_path/bin/activate" ] || [ -f "$env_path/Scripts/activate" ]
}

get_env_python_version() {
    local env_path="$1"
    local python_binary

    python_binary=$(uvm_env_python_binary "$env_path") || {
        echo "unknown"
        return 0
    }

    "$python_binary" --version 2>&1 | awk '{print $2}'
}

uvm_load_user_config() {
    local configured_envs_dir

    export UVM_HOME="${UVM_HOME:-${HOME}/.config/uvm}"

    if configured_envs_dir=$(uvm_read_config_value UVM_ENVS_DIR); then
        UVM_ENVS_DIR="$configured_envs_dir"
    fi

    export UVM_HOME="${UVM_HOME:-${HOME}/.config/uvm}"
    export UVM_ENVS_DIR="${UVM_ENVS_DIR:-${HOME}/uv_envs}"
}

uvm_metadata_lock_path() {
    echo "$(uvm_get_lock_root)/metadata.lock"
}

uvm_acquire_metadata_lock() {
    local lock_path
    local attempts

    lock_path=$(uvm_metadata_lock_path)
    mkdir -p "$(uvm_get_lock_root)"
    attempts=0

    while ! mkdir "$lock_path" 2>/dev/null; do
        attempts=$((attempts + 1))
        if [ "$attempts" -ge 50 ]; then
            echo "Error: Timed out waiting for uvm metadata lock" >&2
            return 1
        fi
        sleep 0.1
    done

    return 0
}

uvm_release_metadata_lock() {
    rmdir "$(uvm_metadata_lock_path)" 2>/dev/null || true
}

uvm_record_file_path() {
    local env_name="$1"
    printf '%s/%s.env\n' "$(uvm_get_env_records_dir)" "$env_name"
}

uvm_load_env_record() {
    local env_name="$1"
    _uvm_load_env_record_file "$(uvm_record_file_path "$env_name")"
}

_uvm_load_env_record_file() {
    local record_file="$1"
    local line key value
    [ -f "$record_file" ] || return 1

    unset UVM_RECORD_NAME UVM_RECORD_PATH UVM_RECORD_PYTHON UVM_RECORD_CREATED

    # Safe key=value parser — never sources the file so injected shell code cannot execute.
    while IFS= read -r line || [ -n "$line" ]; do
        # Strip carriage returns (Windows line endings)
        line="${line%$'\r'}"
        case "$line" in
            UVM_RECORD_NAME=*|UVM_RECORD_PATH=*|UVM_RECORD_PYTHON=*|UVM_RECORD_CREATED=*)
                key="${line%%=*}"
                value="${line#*=}"
                # Strip surrounding single-quotes written by printf '%q' or plain quotes
                value="${value#\'}" ; value="${value%\'}"
                value="${value#\"}" ; value="${value%\"}"
                printf -v "$key" '%s' "$value"
                export "${key?}"
                ;;
        esac
    done < "$record_file"

    [ -n "${UVM_RECORD_NAME:-}" ] || return 1
    [ -n "${UVM_RECORD_PATH:-}" ] || return 1
    return 0
}

uvm_write_env_record_unlocked() {
    local env_name="$1"
    local env_path="$2"
    local python_version="$3"
    local created_at="$4"
    local record_file
    local temp_file

    record_file=$(uvm_record_file_path "$env_name")
    temp_file="${record_file}.tmp.$$"

    mkdir -p "$(uvm_get_env_records_dir)" || return 1

    # Write plain single-quoted values. Single quotes are safe since env names,
    # paths, and python version strings never contain single-quote characters.
    {
        printf "UVM_RECORD_NAME='%s'\n"    "$env_name"
        printf "UVM_RECORD_PATH='%s'\n"    "$env_path"
        printf "UVM_RECORD_PYTHON='%s'\n"  "${python_version:-unknown}"
        printf "UVM_RECORD_CREATED='%s'\n" "${created_at:-$(uvm_get_iso_timestamp)}"
    } > "$temp_file" || return 1

    mv "$temp_file" "$record_file"
}

add_env_record() {
    local env_name="$1"
    local env_path="$2"
    local python_version="$3"
    local created_at

    init_uvm_config || return 1
    created_at=$(uvm_get_iso_timestamp)

    uvm_acquire_metadata_lock || return 1
    uvm_write_env_record_unlocked "$env_name" "$env_path" "$python_version" "$created_at"
    local status=$?
    uvm_release_metadata_lock
    return $status
}

remove_env_record() {
    local env_name="$1"
    local record_file

    record_file=$(uvm_record_file_path "$env_name")
    [ -f "$record_file" ] || return 0

    uvm_acquire_metadata_lock || return 1
    rm -f "$record_file"
    local status=$?
    uvm_release_metadata_lock
    return $status
}

rename_env_record() {
    local old_name="$1"
    local new_name="$2"
    local old_record
    local new_record
    local status_code

    old_record=$(uvm_record_file_path "$old_name")
    new_record=$(uvm_record_file_path "$new_name")
    [ -f "$old_record" ] || return 1
    [ ! -e "$new_record" ] || return 1
    uvm_load_env_record "$old_name" || return 1

    local env_path="$UVM_RECORD_PATH"
    local python_version="${UVM_RECORD_PYTHON:-unknown}"
    local created_at="${UVM_RECORD_CREATED:-$(uvm_get_iso_timestamp)}"

    uvm_acquire_metadata_lock || return 1
    uvm_write_env_record_unlocked "$new_name" "$env_path" "$python_version" "$created_at"
    status_code=$?
    if [ "$status_code" -eq 0 ]; then
        rm -f "$old_record"
        status_code=$?
        if [ "$status_code" -ne 0 ]; then
            rm -f "$new_record"
        fi
    fi
    uvm_release_metadata_lock
    return "$status_code"
}

uvm_count_metadata_records() {
    local records_dir

    records_dir=$(uvm_get_env_records_dir)
    if [ ! -d "$records_dir" ]; then
        echo "0"
        return 0
    fi

    find "$records_dir" -type f -name '*.env' | wc -l | awk '{print $1}'
}

uvm_migrate_legacy_envs_file() {
    local legacy_file
    local records_dir
    local has_records
    local objects

    legacy_file=$(uvm_get_legacy_envs_file)
    records_dir=$(uvm_get_env_records_dir)

    [ -f "$legacy_file" ] || return 0
    mkdir -p "$records_dir"
    has_records=$(find "$records_dir" -type f -name '*.env' | head -n 1)
    [ -z "$has_records" ] || return 0

    objects=$(tr -d '\r\n' < "$legacy_file" | grep -o '{[^}]*}' || true)
    [ -n "$objects" ] || return 0

    while IFS= read -r object; do
        local env_name
        local env_path
        local python_version
        local created_at

        env_name=$(printf '%s' "$object" | sed -n 's/.*"name":"\([^"]*\)".*/\1/p')
        env_path=$(printf '%s' "$object" | sed -n 's/.*"path":"\([^"]*\)".*/\1/p')
        python_version=$(printf '%s' "$object" | sed -n 's/.*"python":"\([^"]*\)".*/\1/p')
        created_at=$(printf '%s' "$object" | sed -n 's/.*"created":"\([^"]*\)".*/\1/p')

        if uvm_is_valid_env_name "$env_name" && [ -n "$env_path" ]; then
            uvm_write_env_record_unlocked "$env_name" "$env_path" "$python_version" "$created_at"
        fi
    done <<EOF
$objects
EOF
}

init_uvm_config() {
    local uvm_home
    local config_file

    uvm_home=$(uvm_get_home)
    config_file=$(uvm_get_config_file)

    local records_dir="$uvm_home/envs.d"
    local lock_root
    lock_root=$(uvm_get_lock_root)
    if [ ! -d "$records_dir" ] || [ ! -d "$lock_root" ]; then
        mkdir -p "$records_dir" "$lock_root" || return 1
    fi

    if [ ! -f "$config_file" ]; then
        uvm_write_config_value UVM_ENVS_DIR "$(uvm_get_default_envs_dir)" || return 1
    fi

    uvm_migrate_legacy_envs_file
    return 0
}

uvm_list_record_names() {
    local records_dir
    local record_file

    records_dir=$(uvm_get_env_records_dir)
    [ -d "$records_dir" ] || return 0

    for record_file in "$records_dir"/*.env; do
        [ -f "$record_file" ] || continue
        record_file="${record_file##*/}"
        printf '%s\n' "${record_file%.env}"
    done
}

get_env_path() {
    local env_name="$1"
    local default_path

    uvm_is_valid_env_name "$env_name" || return 1
    init_uvm_config || return 1

    if uvm_load_env_record "$env_name"; then
        if uvm_is_valid_uv_env "$UVM_RECORD_PATH"; then
            echo "$UVM_RECORD_PATH"
            return 0
        fi
    fi

    default_path="$(uvm_get_default_envs_dir)/${env_name}"
    if uvm_is_valid_uv_env "$default_path"; then
        echo "$default_path"
        return 0
    fi

    return 1
}

scan_and_register_envs() {
    local scan_dir="$1"
    local registered_count=0
    local env_dir
    local env_name
    local python_version created_at

    init_uvm_config || return 1
    [ -d "$scan_dir" ] || return 0

    uvm_acquire_metadata_lock || return 1
    created_at=$(uvm_get_iso_timestamp)
    for env_dir in "$scan_dir"/*; do
        [ -d "$env_dir" ] || continue
        env_name="${env_dir##*/}"

        case "$env_name" in
            .*|desktop.ini|*.ico)
                continue
                ;;
        esac

        if ! uvm_is_valid_env_name "$env_name"; then
            continue
        fi

        if uvm_is_valid_uv_env "$env_dir"; then
            python_version=$(get_env_python_version "$env_dir")
            uvm_write_env_record_unlocked "$env_name" "$env_dir" "$python_version" "$created_at"
            registered_count=$((registered_count + 1))
        fi
    done
    uvm_release_metadata_lock

    echo "$registered_count"
}

uvm_prune_invalid_records() {
    local records_dir
    local record_file

    records_dir=$(uvm_get_env_records_dir)
    [ -d "$records_dir" ] || return 0

    uvm_acquire_metadata_lock || return 1
    for record_file in "$records_dir"/*.env; do
        [ -f "$record_file" ] || continue
        if ! _uvm_load_env_record_file "$record_file" || ! uvm_is_valid_uv_env "$UVM_RECORD_PATH"; then
            rm -f "$record_file"
        fi
    done
    uvm_release_metadata_lock
}

uvm_file_contains_managed_block() {
    local file_path="$1"
    local start_marker="$2"
    local end_marker="$3"

    [ -f "$file_path" ] || return 1
    grep -Fq "$start_marker" "$file_path" 2>/dev/null && grep -Fq "$end_marker" "$file_path" 2>/dev/null
}

uvm_upsert_managed_block() {
    local file_path="$1"
    local start_marker="$2"
    local end_marker="$3"
    local content="$4"
    local temp_file
    local parent_dir

    parent_dir=$(dirname "$file_path")
    mkdir -p "$parent_dir" || return 1

    temp_file=$(mktemp "${TMPDIR:-/tmp}/uvm-block.XXXXXX") || return 1

    if [ -f "$file_path" ]; then
        awk -v start="$start_marker" -v end="$end_marker" '
            $0 == start { skip = 1; next }
            $0 == end { skip = 0; next }
            skip != 1 { print }
        ' "$file_path" > "$temp_file"
    else
        : > "$temp_file"
    fi

    if [ -s "$temp_file" ]; then
        printf '\n' >> "$temp_file"
    fi

    {
        printf '%s\n' "$start_marker"
        printf '%s\n' "$content"
        printf '%s\n' "$end_marker"
    } >> "$temp_file"
    mv "$temp_file" "$file_path"
}

uvm_remove_managed_block() {
    local file_path="$1"
    local start_marker="$2"
    local end_marker="$3"
    local temp_file

    [ -f "$file_path" ] || return 0

    temp_file=$(mktemp "${TMPDIR:-/tmp}/uvm-block.XXXXXX") || return 1
    awk -v start="$start_marker" -v end="$end_marker" '
        $0 == start { skip = 1; next }
        $0 == end { skip = 0; next }
        skip != 1 { print }
    ' "$file_path" > "$temp_file"
    mv "$temp_file" "$file_path"
}

uvm_generate_shell_hook_block() {
    cat <<'EOF'
# UVM (UV Manager) - Shell Integration
eval "$(uvm shell-hook)"
EOF
}

uvm_ensure_shell_hook_configured() {
    local shell_rc="$1"

    uvm_upsert_managed_block \
        "$shell_rc" \
        "$(uvm_get_shell_hook_start_marker)" \
        "$(uvm_get_shell_hook_end_marker)" \
        "$(uvm_generate_shell_hook_block)"
}

uvm_get_python_mirror_start_marker() {
    echo "# >>> uvm python-mirror >>>"
}

uvm_get_python_mirror_end_marker() {
    echo "# <<< uvm python-mirror <<<"
}

# Prints the file with every uvm-managed uv.toml block removed.
uvm_strip_managed_uv_blocks() {
    awk \
        -v pypi_start="$(uvm_get_mirror_start_marker)" -v pypi_end="$(uvm_get_mirror_end_marker)" \
        -v python_start="$(uvm_get_python_mirror_start_marker)" -v python_end="$(uvm_get_python_mirror_end_marker)" '
        $0 == pypi_start || $0 == python_start { skip = 1; next }
        $0 == pypi_end || $0 == python_end { skip = 0; next }
        skip != 1 { print }
    ' "$1"
}

# kind: "pypi" checks for an unmanaged [[index]] table, "python" for an
# unmanaged python-install-mirror key.
uvm_file_has_unmanaged_mirror_config() {
    local file_path="$1"
    local kind="${2:-pypi}"
    local pattern='^[[:space:]]*\[\[index\]\][[:space:]]*$'

    [ -f "$file_path" ] || return 1
    if [ "$kind" = "python" ]; then
        pattern='^[[:space:]]*python-install-mirror[[:space:]]*='
    fi
    uvm_strip_managed_uv_blocks "$file_path" | grep -Eq "$pattern"
}

# Prints the quoted value of KEY inside a managed block.
uvm_read_managed_block_value() {
    local file_path="$1"
    local start_marker="$2"
    local end_marker="$3"
    local key="$4"

    [ -f "$file_path" ] || return 1
    awk -v start="$start_marker" -v end="$end_marker" -v key="$key" '
        $0 == start { inside = 1; next }
        $0 == end { inside = 0; next }
        inside && $0 ~ ("^[[:space:]]*" key "[[:space:]]*=") {
            sub(/^[^=]*=[[:space:]]*"/, "")
            sub(/".*$/, "")
            print
            found = 1
            exit
        }
        END { exit found ? 0 : 1 }
    ' "$file_path"
}

uvm_get_pypi_mirror_url() {
    uvm_read_managed_block_value \
        "$(uvm_get_uv_config_file)" \
        "$(uvm_get_mirror_start_marker)" \
        "$(uvm_get_mirror_end_marker)" \
        "url"
}

uvm_get_python_mirror_url() {
    uvm_read_managed_block_value \
        "$(uvm_get_uv_config_file)" \
        "$(uvm_get_python_mirror_start_marker)" \
        "$(uvm_get_python_mirror_end_marker)" \
        "python-install-mirror"
}

uvm_validate_mirror_url() {
    local mirror_url="$1"

    case "$mirror_url" in
        https://*|http://*|file://*) ;;
        *)
            echo "Error: Mirror URL must use https://, http://, or file://" >&2
            return 1
            ;;
    esac
    if uvm_value_has_line_break "$mirror_url" || [[ "$mirror_url" == *'"'* ]]; then
        echo "Error: Mirror URL contains unsupported characters" >&2
        return 1
    fi
}

# Rejects a uv.toml fragment that uv itself cannot parse. Skipped when uv is absent.
uvm_validate_uv_config_fragment() {
    local fragment="$1"
    local validation_file

    command -v uv >/dev/null 2>&1 || return 0
    validation_file=$(mktemp "${TMPDIR:-/tmp}/uvm-config-check.XXXXXX.toml") || return 1
    printf '%s\n' "$fragment" > "$validation_file"
    if ! uv --config-file "$validation_file" python list --only-installed >/dev/null 2>&1; then
        rm -f "$validation_file"
        echo "Error: Generated mirror configuration was rejected by uv" >&2
        return 1
    fi
    rm -f "$validation_file"
}

uvm_backup_uv_config_once() {
    local uv_config_file="$1"

    if [ -f "$uv_config_file" ] && [ ! -f "${uv_config_file}.backup" ]; then
        cp "$uv_config_file" "${uv_config_file}.backup"
    fi
}

setup_uv_mirror() {
    local mirror_url="${1:-}"
    local uv_config_file
    local mirror_block

    # No URL provided: nothing to do (opt-in only)
    if [ -z "$mirror_url" ]; then
        return 0
    fi
    uvm_validate_mirror_url "$mirror_url" || return 1

    uv_config_file=$(uvm_get_uv_config_file)
    mkdir -p "$(uvm_get_uv_config_dir)" || return 1
    if uvm_file_has_unmanaged_mirror_config "$uv_config_file" pypi; then
        echo "Error: Existing unmanaged [[index]] config conflict detected in ${uv_config_file}; leaving file unchanged" >&2
        return 1
    fi

    mirror_block=$(cat <<EOF
[[index]]
url = "${mirror_url}"
default = true
EOF
)
    uvm_validate_uv_config_fragment "$mirror_block" || return 1
    uvm_backup_uv_config_once "$uv_config_file"

    uvm_upsert_managed_block \
        "$uv_config_file" \
        "$(uvm_get_mirror_start_marker)" \
        "$(uvm_get_mirror_end_marker)" \
        "$mirror_block" || return 1

    uvm_remove_stale_mirror_config
}

# python-install-mirror is a top-level key, so its block has to precede every
# TOML table in the file; it is always written at the top.
setup_uv_python_mirror() {
    local mirror_url="$1"
    local uv_config_file
    local mirror_block
    local start_marker
    local end_marker
    local temp_file

    uvm_validate_mirror_url "$mirror_url" || return 1

    uv_config_file=$(uvm_get_uv_config_file)
    mkdir -p "$(uvm_get_uv_config_dir)" || return 1
    if uvm_file_has_unmanaged_mirror_config "$uv_config_file" python; then
        echo "Error: Existing unmanaged python-install-mirror detected in ${uv_config_file}; leaving file unchanged" >&2
        return 1
    fi

    mirror_block="python-install-mirror = \"${mirror_url}\""
    uvm_validate_uv_config_fragment "$mirror_block" || return 1
    uvm_backup_uv_config_once "$uv_config_file"

    start_marker=$(uvm_get_python_mirror_start_marker)
    end_marker=$(uvm_get_python_mirror_end_marker)
    temp_file=$(mktemp "${TMPDIR:-/tmp}/uvm-block.XXXXXX") || return 1
    {
        printf '%s\n%s\n%s\n' "$start_marker" "$mirror_block" "$end_marker"
        if [ -f "$uv_config_file" ]; then
            awk -v start="$start_marker" -v end="$end_marker" '
                $0 == start { skip = 1; next }
                $0 == end { skip = 0; next }
                skip != 1 { print }
            ' "$uv_config_file"
        fi
    } > "$temp_file"
    mv "$temp_file" "$uv_config_file"
}

uvm_trust_local_env() {
    local env_path="$1"
    local resolved_path
    local trust_file

    resolved_path=$(uvm_resolve_existing_path "$env_path" 2>/dev/null || uvm_resolve_target_path "$env_path") || {
        echo "Error: Environment path could not be resolved: ${env_path}" >&2
        return 1
    }
    uvm_is_valid_uv_env "$resolved_path" || {
        echo "Error: Not a valid virtual environment: ${resolved_path}" >&2
        return 1
    }
    uvm_value_has_line_break "$resolved_path" && {
        echo "Error: Paths containing line breaks cannot be trusted" >&2
        return 1
    }

    init_uvm_config || return 1
    trust_file=$(uvm_get_trusted_envs_file)
    uvm_acquire_metadata_lock || return 1
    touch "$trust_file" || {
        uvm_release_metadata_lock
        return 1
    }
    local status_code=0
    if ! grep -Fqx "$resolved_path" "$trust_file"; then
        printf '%s\n' "$resolved_path" >> "$trust_file"
        status_code=$?
    fi
    uvm_release_metadata_lock
    [ "$status_code" -eq 0 ] || return "$status_code"
    # Invalidate the auto-activation cache so the next prompt re-detects.
    unset _UVM_LAST_PWD
    printf '%s\n' "$resolved_path"
}

uvm_untrust_local_env() {
    local env_path="$1"
    local resolved_path
    local trust_file
    local temp_file

    resolved_path=$(uvm_resolve_existing_path "$env_path" 2>/dev/null || uvm_resolve_target_path "$env_path") || {
        echo "Error: Environment path could not be resolved: ${env_path}" >&2
        return 1
    }
    trust_file=$(uvm_get_trusted_envs_file)
    [ -f "$trust_file" ] || return 0
    uvm_acquire_metadata_lock || return 1
    temp_file=$(mktemp "${TMPDIR:-/tmp}/uvm-trust.XXXXXX") || {
        uvm_release_metadata_lock
        return 1
    }
    grep -Fvx "$resolved_path" "$trust_file" > "$temp_file" || true
    mv "$temp_file" "$trust_file"
    local status_code=$?
    uvm_release_metadata_lock
    return "$status_code"
}

uvm_is_local_env_trusted() {
    local env_path="$1"
    local resolved_path
    local trust_file

    resolved_path=$(uvm_resolve_existing_path "$env_path") || return 1
    trust_file=$(uvm_get_trusted_envs_file)
    [ -f "$trust_file" ] && grep -Fqx "$resolved_path" "$trust_file"
}

uvm_list_trusted_local_envs() {
    local trust_file
    trust_file=$(uvm_get_trusted_envs_file)
    [ -f "$trust_file" ] && cat "$trust_file"
    return 0
}

detect_shell() {
    case "${UVM_SHELL:-${SHELL:-}}" in
        */zsh)
            echo "zsh"
            return 0
            ;;
        */bash)
            echo "bash"
            return 0
            ;;
    esac

    if [ -n "${ZSH_VERSION:-}" ]; then
        echo "zsh"
        return 0
    fi

    if [ -n "${BASH_VERSION:-}" ]; then
        echo "bash"
        return 0
    fi

    echo "unknown"
}

get_shell_rc_file() {
    local platform
    platform="${UVM_PLATFORM_OVERRIDE:-$(uvm_detect_platform)}"

    case "$(detect_shell)" in
        zsh)
            echo "${HOME}/.zshrc"
            ;;
        bash)
            # Windows Git Bash login shells source .bash_profile, not .bashrc.
            # Writing to .bashrc on Windows means the hook silently fails to load
            # on new terminals opened via Git Bash shortcut (login shell).
            if [ "$platform" = "windows" ]; then
                echo "${HOME}/.bash_profile"
            elif [ -f "${HOME}/.bashrc" ]; then
                echo "${HOME}/.bashrc"
            else
                echo "${HOME}/.bash_profile"
            fi
            ;;
        *)
            echo "${HOME}/.profile"
            ;;
    esac
}

uvm_is_shell_hook_configured() {
    local shell_rc="$1"

    uvm_file_contains_managed_block \
        "$shell_rc" \
        "$(uvm_get_shell_hook_start_marker)" \
        "$(uvm_get_shell_hook_end_marker)"
}
