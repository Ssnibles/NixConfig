# Send an ntfy notification for a command that has just finished.
# The fish `done` function passes the previous command's status and duration.
set -euo pipefail

status=0
duration=""
label=""

while [ $# -gt 0 ]; do
  case "$1" in
  --status)
    status="${2:-0}"
    shift 2
    ;;
  --duration)
    duration="${2:-}"
    shift 2
    ;;
  --)
    shift
    break
    ;;
  -*)
    echo "ntfy-done: unknown option: $1" >&2
    exit 2
    ;;
  *)
    break
    ;;
  esac
done
label="$*"

topic="${NTFY_DONE_TOPIC:-}"
if [ -z "$topic" ]; then
  echo "ntfy-done: NTFY_DONE_TOPIC is not set" >&2
  exit 1
fi

format_duration() {
  local seconds=$(($1 / 1000))
  if [ "$seconds" -lt 1 ]; then
    printf '<1s'
  elif [ "$seconds" -lt 60 ]; then
    printf '%ds' "$seconds"
  elif [ "$seconds" -lt 3600 ]; then
    printf '%dm %ds' "$((seconds / 60))" "$((seconds % 60))"
  else
    printf '%dh %dm' "$((seconds / 3600))" "$(((seconds % 3600) / 60))"
  fi
}

timing=""
if [ -n "$duration" ]; then
  timing=$(format_duration "$duration")
fi

host=$(uname -n)
subject="${label:-Command}"
if [ "$status" -eq 0 ]; then
  title="$host: $subject finished"
  body="$subject finished"
  [ -n "$timing" ] && body="$body in $timing"
  tags="white_check_mark"
  priority="default"
else
  title="$host: $subject failed"
  body="$subject failed"
  [ -n "$timing" ] && body="$body after $timing"
  body="$body (exit $status)"
  tags="warning"
  priority="high"
fi

# A failed notification should not turn a successful build into a failed
# prompt, so warn and carry on.
server="${NTFY_DONE_URL:-}"
token="${NTFY_DONE_TOKEN:-}"
if [ -z "$server" ] || [ -z "$token" ]; then
  echo "ntfy-done: NTFY_DONE_URL or NTFY_DONE_TOKEN is not set" >&2
  exit 0
fi
publish_args=(publish --quiet --title "$title" --priority "$priority" --tags "$tags")
[ -n "$token" ] && publish_args+=(--token "$token")
publish_args+=("$topic" "$body")
if [ -n "$server" ]; then
  if ! NTFY_URL="$server" ntfy "${publish_args[@]}"; then
    echo "ntfy-done: could not send the notification" >&2
  fi
elif ! ntfy "${publish_args[@]}"; then
  echo "ntfy-done: could not send the notification" >&2
fi
