#!/usr/bin/env bash
# Validate a bundled pi skill.
#
#   check-skills.sh <skill-dir> [--expect <name>]
#       Check the SKILL.md frontmatter: a non-empty `name:` (equal to --expect,
#       or to the directory name by default), a non-empty single-line
#       `description:`, no unknown keys, and a size budget.
#
#   check-skills.sh <skill-dir> [--expect <name>] --compile \
#       --theme <theme.typ> [--package-path <dir>] [--font-path <dir>]
#       Additionally compile every references/*.typ that imports the shared
#       theme, so examples cannot silently drift. The package path and font
#       path let this run without network access.
#
# Budget options:
#   --max-bytes <n>        Maximum SKILL.md size (default 16000).
#   --max-description <n>  Maximum description length (default 200).
#
# Exits non-zero on the first problem.
set -euo pipefail

usage() {
  sed -n '2,22p' "$0" | sed 's/^# \{0,1\}//'
}

skill=""
expect=""
compile=0
theme=""
pkgpath=""
fontpath=""
maxbytes=16000
maxdesc=200

while [ $# -gt 0 ]; do
  case "$1" in
  --expect)
    expect="${2:?--expect needs a name}"
    shift 2
    ;;
  --compile)
    compile=1
    shift
    ;;
  --theme)
    theme="${2:?--theme needs a path}"
    shift 2
    ;;
  --package-path)
    pkgpath="${2:?--package-path needs a directory}"
    shift 2
    ;;
  --font-path)
    fontpath="${2:?--font-path needs a directory}"
    shift 2
    ;;
  --max-bytes)
    maxbytes="${2:?--max-bytes needs a number}"
    shift 2
    ;;
  --max-description)
    maxdesc="${2:?--max-description needs a number}"
    shift 2
    ;;
  -h | --help)
    usage
    exit 0
    ;;
  -*)
    echo "check-skills: unknown option: $1" >&2
    exit 1
    ;;
  *)
    [ -z "$skill" ] || {
      echo "check-skills: unexpected argument: $1" >&2
      exit 1
    }
    skill="$1"
    shift
    ;;
  esac
done

fail() {
  echo "check-skills: $*" >&2
  exit 1
}

[ -n "$skill" ] || fail "usage: check-skills.sh <skill-dir> [--expect <name>] [--compile --theme <theme.typ> ...]"
[ -d "$skill" ] || fail "$skill is not a directory"
[ -f "$skill/SKILL.md" ] || fail "$skill/SKILL.md is missing"
[ -n "$expect" ] || expect=$(basename "$skill")

case "$expect" in
*[!a-z0-9-]* | -* | *- | *--*) fail "$expect is not a valid skill name" ;;
esac

frontmatter=$(sed -n '2,/^---$/p' "$skill/SKILL.md")
name=$(printf '%s\n' "$frontmatter" | sed -n 's/^name:[[:space:]]*//p' | head -1)
desc=$(printf '%s\n' "$frontmatter" | sed -n 's/^description:[[:space:]]*//p' | head -1)

[ -n "$name" ] || fail "$expect/SKILL.md has no 'name:' in its frontmatter"
[ "$name" = "$expect" ] || fail "$expect/SKILL.md declares name '$name', expected '$expect'"
[ -n "$desc" ] || fail "$expect/SKILL.md has an empty 'description:'"
[ "${#desc}" -le "$maxdesc" ] ||
  fail "$expect/SKILL.md description is ${#desc} characters, budget is $maxdesc"
# Pi parses frontmatter as YAML. An unquoted colon in the description turns the
# rest of the line into a mapping and breaks the skill at load time.
case "$desc" in
*": "*) fail "$expect/SKILL.md description contains ': ', which breaks YAML parsing" ;;
esac

bytes=$(wc -c <"$skill/SKILL.md")
[ "$bytes" -le "$maxbytes" ] ||
  fail "$expect/SKILL.md is $bytes bytes, budget is $maxbytes"

# Known Agent Skills frontmatter keys. Anything else is usually a typo.
unknown=$(
  printf '%s\n' "$frontmatter" |
    sed -n 's/^\([a-zA-Z-][a-zA-Z0-9-]*\):.*/\1/p' |
    grep -v -E '^(name|description|license|compatibility|metadata|allowed-tools|disable-model-invocation)$' ||
    true
)
[ -z "$unknown" ] || fail "$expect/SKILL.md has unknown frontmatter keys: $(echo $unknown)"

# Every reference the skill points at should exist. Two files are copied in at
# build time and are not kept in the source tree: the Typst snippet library and
# the shared theme.
refs=$(
  grep -oE 'references/[A-Za-z0-9._-]+' "$skill/SKILL.md" | sort -u || true
)
for ref in $refs; do
  case "$ref" in
  references/typst.lua | references/theme.typ) continue ;;
  esac
  [ -f "$skill/$ref" ] || fail "$expect/SKILL.md points at missing $ref"
done

echo "check-skills: $expect frontmatter OK ($bytes bytes, description ${#desc} chars)"

[ "$compile" -eq 1 ] || exit 0
[ -n "$theme" ] || fail "--compile requires --theme <theme.typ>"
[ -f "$theme" ] || fail "theme not found: $theme"
command -v typst >/dev/null 2>&1 || fail "typst is not on PATH (needed for --compile)"

# Compile out-of-tree so the package/theme imports resolve under a stable root.
root=$(mktemp -d)
mkdir -p "$root/templates"
cp "$theme" "$root/templates/theme.typ"

shopt -s nullglob
examples=("$skill"/references/*.typ)
shopt -u nullglob

compiled=0
for ex in "${examples[@]}"; do
  if ! grep -qE '^[[:space:]]*#import "/templates/theme\.typ"' "$ex"; then
    echo "check-skills: skip $(basename "$ex") (fragment, no theme import)"
    continue
  fi
  # install, not cp: the source files are read-only in the store, and cp would
  # create a read-only destination that the next example cannot overwrite.
  install -m 0644 "$ex" "$root/example.typ"
  args=(compile --root "$root")
  [ -n "$pkgpath" ] && args+=(--package-path "$pkgpath")
  [ -n "$fontpath" ] && args+=(--font-path "$fontpath")
  log="$root/typst.log"
  if ! typst "${args[@]}" "$root/example.typ" "$root/out.pdf" 2>"$log"; then
    cat "$log" >&2
    fail "failed to compile $(basename "$ex")"
  fi
  # Warnings still produce a PDF, so they must be caught explicitly. Font
  # fallbacks are exempt: the build image only ships DejaVu, so the theme's
  # first-choice families always warn there. A `**` emphasis or an unclosed
  # delimiter is a real document error.
  bad=$(grep '^warning:' "$log" | grep -v '^warning: unknown font family' || true)
  if [ -n "$bad" ]; then
    cat "$log" >&2
    fail "$(basename "$ex") compiled with warnings"
  fi
  echo "check-skills: compiled $(basename "$ex")"
  compiled=$((compiled + 1))
done

if [ "$compiled" -eq 0 ]; then
  echo "check-skills: $expect has no compilable reference examples"
fi
