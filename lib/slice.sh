# shellcheck shell=bash

CONFIG_FROM=""
CONFIG_TO=""
CONFIG_INCLUSIVE=0

load_config() {
  local path="$1"
  local line=""
  local key=""
  local value=""
  local quoted='^[[:space:]]*([A-Za-z_]+)[[:space:]]*=[[:space:]]*"([^"]*)"[[:space:]]*$'
  local bare='^[[:space:]]*([A-Za-z_]+)[[:space:]]*=[[:space:]]*([A-Za-z]+)[[:space:]]*$'

  if [[ ! -r "$path" ]]; then
    printf 'logslice: cannot read config: %s\n' "$path" >&2
    return 2
  fi

  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%%#*}"
    if [[ "$line" =~ $quoted ]]; then
      key="${BASH_REMATCH[1]}"
      value="${BASH_REMATCH[2]}"
    elif [[ "$line" =~ $bare ]]; then
      key="${BASH_REMATCH[1]}"
      value="${BASH_REMATCH[2]}"
    else
      continue
    fi
    case "$key" in
      from)
        CONFIG_FROM="$value"
        ;;
      to)
        CONFIG_TO="$value"
        ;;
      inclusive)
        if [[ "$value" == "true" ]]; then
          CONFIG_INCLUSIVE=1
        else
          CONFIG_INCLUSIVE=0
        fi
        ;;
    esac
  done < "$path"
}

validate_window() {
  local from="$1"
  local to="$2"
  local pattern='^[0-9]{4}-[0-9]{2}-[0-9]{2}[T ][0-9]{2}:[0-9]{2}:[0-9]{2}'

  if [[ ! "$from" =~ $pattern ]]; then
    printf 'logslice: invalid --from timestamp: %s\n' "$from" >&2
    return 2
  fi
  if [[ ! "$to" =~ $pattern ]]; then
    printf 'logslice: invalid --to timestamp: %s\n' "$to" >&2
    return 2
  fi
  if [[ "$from" > "$to" ]]; then
    printf 'logslice: --from must not be after --to\n' >&2
    return 2
  fi
}

slice_file() {
  local file="$1"
  local from="$2"
  local to="$3"
  local inclusive="$4"
  local stats="$5"

  if [[ ! -r "$file" ]]; then
    printf 'logslice: cannot read log file: %s\n' "$file" >&2
    return 1
  fi

  awk -v from="$from" -v to="$to" -v inclusive="$inclusive" -v stats="$stats" '
    BEGIN {
      matched = 0
      total = 0
    }
    {
      total++
      stamp = $1
      keep = 0
      if (stamp >= from) {
        if (inclusive == 1) {
          if (stamp <= to) {
            keep = 1
          }
        } else if (stamp < to) {
          keep = 1
        }
      }
      if (keep == 1) {
        matched++
        print
      }
    }
    END {
      if (stats == 1) {
        printf "logslice: matched %d of %d lines\n", matched, total > "/dev/stderr"
      }
    }
  ' "$file"
}
