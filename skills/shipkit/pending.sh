#!/usr/bin/env bash
# pending.sh reports which commits on the base branch are not live yet.
#
# Usage:
#   pending.sh [--live <ref>] [<repo>]   one repository in detail (default: .)
#   pending.sh --all [<dir>]             one row per releasable repository in <dir>
#                                        (default: beside this repo's main checkout)
#
# --live names the live commit when a platform reports it and the repo cannot.
#
# It fetches, then reads refs only. It never touches a working tree.
# Requires git. Uses gh, when it is usable, for GitHub deployments and open PRs.
# Bash 3.2 compatible.
set -uo pipefail

FETCH_LIMIT=${SHIPKIT_FETCH_LIMIT:-30}   # seconds for each network call
JOBS=8                                   # repositories surveyed at once
LIST_MAX=30                              # commit subjects printed in detail
RELEASE_RE='^v?[0-9]+\.[0-9]+\.[0-9]+$'
NOW=$(date +%s)

die() { echo "pending.sh: $*" >&2; exit 2; }

limited() {
  if command -v timeout >/dev/null 2>&1; then timeout "$FETCH_LIMIT" "$@"
  elif command -v gtimeout >/dev/null 2>&1; then gtimeout "$FETCH_LIMIT" "$@"
  elif command -v perl >/dev/null 2>&1; then perl -e 'alarm shift; exec @ARGV' "$FETCH_LIMIT" "$@"
  else "$@"; fi
}

age() {
  local s=$((NOW - $1))
  if [ "$s" -lt 3600 ]; then echo "<1h"
  elif [ "$s" -lt 86400 ]; then echo "$((s / 3600))h"
  else echo "$((s / 86400))d"; fi
}

# count 1 commit -> "1 commit", count 2 fix es -> "2 fixes"
count() { if [ "$1" -eq 1 ]; then echo "$1 $2"; else echo "$1 $2${3:-s}"; fi; }

add_note() { notes="${notes:+$notes; }$1"; }

common_dir() { (cd "$1" 2>/dev/null && cd "$(git rev-parse --git-common-dir 2>/dev/null)" 2>/dev/null && pwd -P); }

# Read before the fetch: a failed fetch empties FETCH_HEAD.
last_fetch() {
  local f t
  f=$(g rev-parse --git-path FETCH_HEAD)
  case $f in /*) ;; *) f="$repo/$f" ;; esac
  if [ -s "$f" ]; then
    t=$(stat -c %Y "$f" 2>/dev/null || stat -f %m "$f" 2>/dev/null)
  else
    t=$(g reflog show --date=unix -1 --format=%gd "$base" -- 2>/dev/null | sed -n 's/.*@{\([0-9]*\)}.*/\1/p')
  fi
  echo "${t:-}"
}

g() { git -C "$repo" "$@"; }

resolve_base() {
  base=$(g symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null)
  if [ -z "$base" ] || ! g rev-parse -q --verify "$base^{commit}" >/dev/null 2>&1; then
    base=
    local b
    for b in origin/main origin/master; do
      g rev-parse -q --verify "$b^{commit}" >/dev/null 2>&1 && { base=$b; break; }
    done
  fi
}

# The newest successful production deployment GitHub knows, as a SHA.
github_live() {
  command -v gh >/dev/null 2>&1 || return 1
  local ids id sha state
  ids=$(cd "$repo" && limited gh api 'repos/{owner}/{repo}/deployments?per_page=100' \
    --jq '[.[] | select(.environment | test("^prod"; "i"))][:5][] | "\(.id) \(.sha)"' 2>/dev/null </dev/null) || return 1
  while read -r id sha; do
    [ -n "$id" ] || continue
    state=$(cd "$repo" && limited gh api "repos/{owner}/{repo}/deployments/$id/statuses?per_page=1" \
      --jq '.[0].state // ""' 2>/dev/null </dev/null) || return 1
    [ "$state" = success ] && { echo "$sha"; return 0; }
  done <<<"$ids"
  return 0
}

# Sets every field the two printers read. Returns 1 for a repo with no sign of
# a release or a deploy.
survey() {
  repo=$1 live_arg=${2:-}
  notes= base= live= source= live_at= version= stuck= verdict= reason=
  total=0 feats=0 fixes=0 unparsed=0 other=0 migrations=0 oldest_fix= oldest= log= mig_files=
  local seen has_deploy_cmd=0 t sha kind

  if ! g remote get-url origin >/dev/null 2>&1; then
    [ -n "$(g tag --list 'deploy-[0-9]*' 'rollback-[0-9]*' 'v[0-9]*')" ] || return 1
    verdict=UNKNOWN reason="no origin remote"; return 0
  fi

  resolve_base
  seen=$(last_fetch)
  export GIT_TERMINAL_PROMPT=0
  if [ -z "${GIT_SSH_COMMAND:-}${GIT_SSH:-}" ] && [ -z "$(g config core.sshCommand)" ]; then
    export GIT_SSH_COMMAND="ssh -o BatchMode=yes"
  fi
  if ! limited git -C "$repo" fetch --quiet --no-recurse-submodules --tags origin >/dev/null 2>&1 </dev/null; then
    # A local tag that differs from the remote one fails --tags but not a plain fetch.
    if limited git -C "$repo" fetch --quiet --no-recurse-submodules origin >/dev/null 2>&1 </dev/null; then
      add_note "some tags did not update"
    elif [ -n "$seen" ]; then
      add_note "stale since $(date -u -d "@$seen" +%Y-%m-%d 2>/dev/null || date -u -r "$seen" +%Y-%m-%d), fetch failed"
    else
      add_note "stale, fetch failed"
    fi
  fi
  resolve_base

  [ "$(g rev-parse --is-shallow-repository)" = true ] && add_note "shallow clone, counts can be wrong"
  if [ -n "$base" ]; then
    # Buffered: under pipefail, grep -q can fail a match by closing the pipe early.
    t=$(g show "$base:package.json" 2>/dev/null)
    grep -qE '"deploy(:[A-Za-z0-9:_-]+)?"[[:space:]]*:' <<<"$t" && has_deploy_cmd=1
  fi

  # Live commit, best evidence first.
  if [ -n "$live_arg" ]; then
    live=$(g rev-parse -q --verify "$live_arg^{commit}") || { verdict=UNKNOWN reason="$live_arg is not a commit in this clone"; return 0; }
    source="given: $live_arg"
  fi
  if [ -z "$live" ]; then
    t=$(g for-each-ref --sort=-creatordate --count=1 --format='%(refname:strip=2)' 'refs/tags/deploy-[0-9]*' 'refs/tags/rollback-[0-9]*')
    if [ -n "$t" ]; then
      live=$(g rev-parse -q --verify "refs/tags/$t^{commit}") source=$t
      live_at=$(g for-each-ref --format='%(creatordate:unix)' "refs/tags/$t")
    fi
  fi
  if [ -z "$live" ]; then
    if sha=$(github_live); then
      if [ -n "$sha" ]; then
        live=$(g rev-parse -q --verify "$sha^{commit}") \
          || { verdict=UNKNOWN reason="GitHub reports ${sha:0:7} live, but this clone does not have it"; return 0; }
        source="GitHub deployment"
      fi
    else
      add_note "GitHub deployments not checked"
    fi
  fi
  if [ -z "$live" ] && [ -n "$base" ]; then
    t=$(g for-each-ref --sort=-creatordate --merged="$base" --format='%(refname:strip=2)' refs/tags | grep -E "$RELEASE_RE" | sed -n 1p)
    if [ "$has_deploy_cmd" = 1 ]; then
      verdict=UNKNOWN reason="a deploy command exists, but nothing records a deploy"; return 0
    elif [ -n "$t" ]; then
      live=$(g rev-parse -q --verify "refs/tags/$t^{commit}") source="release tag $t"
      live_at=$(g for-each-ref --format='%(creatordate:unix)' "refs/tags/$t")
    fi
  fi
  [ -n "$live" ] || {
    [ "$has_deploy_cmd" = 1 ] || [ -n "$(g tag --list | grep -E "$RELEASE_RE")" ] || {
      verdict=UNKNOWN reason="no deploy, no deployment, and no release found"; return 1; }
    verdict=UNKNOWN reason="no source names the live commit"; return 0; }
  [ -n "$base" ] || { verdict=UNKNOWN reason="no base branch found on origin"; return 0; }

  [ -n "$live_at" ] || live_at=$(g show -s --format=%ct "$live")
  version=$(g tag --points-at "$live" | grep -E "$RELEASE_RE" | tail -n 1)
  [ -n "$version" ] || version=$(g rev-parse --short "$live")

  # A release tag that no deploy ever carried. A rolled-back release was carried.
  case $source in deploy-*|rollback-*)
    t=$(g for-each-ref --sort=-creatordate --format='%(refname:strip=2)' refs/tags | grep -E "$RELEASE_RE" | sed -n 1p)
    if [ -n "$t" ] && [ -z "$(g tag --contains "$t" --list 'deploy-[0-9]*' 'rollback-[0-9]*')" ]; then stuck=$t; fi ;;
  esac
  case $source in rollback-*) add_note "rolled back" ;; esac

  # --cherry-pick drops a base commit whose patch a hotfix already took live.
  log=$(g log --cherry-pick --right-only --no-merges --format='%ct%x09%h%x09%s' "$live...$base" | LC_ALL=C tr -d '\000-\010\013-\037\177')
  if [ -n "$log" ]; then
    log=$(printf '%s\n' "$log" | awk -F'\t' -v OFS='\t' '{
      s = $3; for (i = 4; i <= NF; i++) s = s " " $i
      k = "unparsed"
      if (match(s, /^[A-Za-z]+(\([^)]*\))?!?: /)) {
        t = tolower(s); sub(/[^a-z].*/, "", t); h = substr(s, 1, RLENGTH)
        if (t == "feat") k = "feature"
        else if (t ~ /^(fix|hotfix|perf|revert)$/) k = "fix"
        else if (h ~ /!: $/) k = "feature"
        else if (t ~ /^(docs|chore|style|test|build|ci|refactor)$/) k = "other"
      } else if (s ~ /^Revert "/) k = "fix"
      print $1, $2, k, s }')
    while IFS=$'\t' read -r t sha kind _; do
      total=$((total + 1))
      case $kind in
        feature) feats=$((feats + 1)) ;; fix) fixes=$((fixes + 1)) ;;
        unparsed) unparsed=$((unparsed + 1)) ;; *) other=$((other + 1)) ;;
      esac
      if [ "$kind" = fix ]; then { [ -z "$oldest_fix" ] || [ "$t" -lt "$oldest_fix" ]; } && oldest_fix=$t; fi
      { [ -z "$oldest" ] || [ "$t" -lt "$oldest" ]; } && oldest=$t
    done <<<"$log"
  fi

  mig_files=$(g diff --no-renames --diff-filter=A --name-only "$live" "$base" \
    | grep -E '(^|/)(migrations?|migrate)/.*\.(sql|py|rb|js|ts|php|go)$' \
    | grep -vE '(__init__\.py|\.down\.sql|\.(test|spec)\.[jt]s)$')
  [ -n "$mig_files" ] && migrations=$(printf '%s\n' "$mig_files" | wc -l | tr -d ' ')

  t=$(g rev-list --count --no-merges "$base..refs/heads/${base#origin/}" 2>/dev/null || echo 0)
  [ "$t" -gt 0 ] && add_note "$(count "$t" "local commit") on ${base#origin/} not pushed"

  if [ -n "$stuck" ]; then verdict=STUCK reason="$stuck is tagged, but no deploy carries it"
  elif [ "$total" -eq 0 ] && [ "$migrations" -eq 0 ]; then verdict=LIVE reason="nothing is pending"
  elif [ $((feats + fixes + unparsed + migrations)) -gt 0 ]; then
    verdict=DEPLOY reason="$(count "$feats" feature) and $(count "$fixes" fix es) not live"
    [ "$unparsed" -gt 0 ] && reason="$reason, plus $(count "$unparsed" commit) with no type"
    [ "$migrations" -gt 0 ] && reason="$reason, with $(count "$migrations" migration)"
  else verdict=MINOR reason="only docs, tests, refactors, or chores are pending"; fi
  return 0
}

print_detail() {
  local name prs="not checked" n
  name=$(basename "$(dirname "$(common_dir "$repo")")")
  if [ -n "$live" ]; then
    printf '%-10s live %s, %s ago (%s)\n' "$name" "$version" "$(age "$live_at")" "$source"
    printf '%-10s %s: %s, %s, %s other, %s with no type. %s.\n' \
      Pending "$(count "$total" commit)" "$(count "$feats" feature)" "$(count "$fixes" fix es)" \
      "$other" "$unparsed" "$(count "$migrations" "new migration")"
  else
    printf '%-10s live commit unknown\n' "$name"
  fi
  if command -v gh >/dev/null 2>&1; then
    n=$(cd "$repo" && limited gh pr list --state open --limit 200 --json number --jq length 2>/dev/null </dev/null) && prs="$n, not counted above"
  fi
  printf '%-10s %s\n' "Open PRs" "$prs"
  printf '%-10s %s: %s\n' Verdict "$verdict" "$reason"
  [ -n "$notes" ] && printf '%-10s %s\n' Note "$notes"
  if [ $((feats + fixes + unparsed)) -gt 0 ]; then
    printf '\n'
    printf '%s\n' "$log" | awk -F'\t' -v max="$LIST_MAX" '
      $3 != "other" { n++; if (n <= max) printf "  %-8s  %s  %s\n", $3, $2, $4 }
      END { if (n > max) printf "  and %d more\n", n - max }'
  fi
  [ -n "$mig_files" ] && printf '\nMigrations\n%s\n' "$(printf '%s\n' "$mig_files" | sed 's/^/  /')"
  return 0
}

# rank, sort key, then the visible columns
print_row() {
  local rank key=9999999999 lived=-
  case $verdict in STUCK) rank=1 ;; DEPLOY) rank=2 ;; UNKNOWN) rank=3 ;; MINOR) rank=4 ;; *) rank=5 ;; esac
  # Inside a verdict: the oldest pending fix first, then the oldest pending commit.
  if [ -n "$oldest_fix" ]; then key="0$oldest_fix"; elif [ -n "$oldest" ]; then key="1$oldest"; fi
  [ -n "$live_at" ] && lived=$(age "$live_at")
  case $verdict in STUCK|UNKNOWN) notes="$reason${notes:+; $notes}" ;; esac
  if [ -n "$live" ]; then
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$rank" "$key" "$(basename "$repo")" "$verdict" \
      "$version" "$lived" "$total" "$feats" "$fixes" "$migrations" "${notes:--}"
  else
    printf '%s\t%s\t%s\t%s\t-\t-\t-\t-\t-\t-\t%s\n' "$rank" "$key" "$(basename "$repo")" "$verdict" "${notes:--}"
  fi
}

survey_all() {
  local dir=$1 pass d c url own seen_ids=$'\n' n=0 skipped=0
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/shipkit.XXXXXX") || die "no temporary directory"
  trap 'rm -rf "$tmp"' EXIT
  # The clone named after its remote goes first, so a second clone cannot hide it.
  for pass in own rest; do for d in "$dir"/*/; do
    d=${d%/}
    # Skip a plain directory that merely sits inside some outer repository.
    [ -e "$d/.git" ] || continue
    c=$(common_dir "$d"); [ -n "$c" ] || continue
    url=$(git -C "$d" remote get-url origin 2>/dev/null)
    own=${url##*/}; own=${own%.git}
    [ "$pass" = rest ] || [ "$own" = "${d##*/}" ] || continue
    # One row per repository: a linked worktree or a second clone repeats it.
    c=${url:-$c}
    case $seen_ids in *$'\n'"$c"$'\n'*) continue ;; esac
    seen_ids="$seen_ids$c"$'\n'
    n=$((n + 1))
    ( if survey "$d"; then print_row >"$tmp/$n.row"; else : >"$tmp/$n.skip"; fi ) &
    [ $((n % JOBS)) -eq 0 ] && wait
  done; done
  wait
  [ "$n" -gt 0 ] || { echo "No git repository in $dir."; return 0; }
  skipped=$(find "$tmp" -name '*.skip' | wc -l | tr -d ' ')
  local lost=$((n - skipped - $(find "$tmp" -name '*.row' -size +0 | wc -l)))
  if [ $((n - skipped)) -gt 0 ]; then
    { printf '0\t0\tPROJECT\tVERDICT\tLIVE\tAGE\tPENDING\tFEAT\tFIX\tMIGR\tNOTE\n'; cat "$tmp"/*.row; } \
      | sort -t$'\t' -k1,1n -k2,2n -k3,3 | cut -f3- | awk -F'\t' '
        { for (i = 1; i <= NF; i++) { c[NR, i] = $i; if (length($i) > w[i]) w[i] = length($i) }; nf = NF }
        END { for (r = 1; r <= NR; r++) { l = ""
          for (i = 1; i < nf; i++) l = l sprintf("%-" w[i] "s  ", c[r, i]); print l c[r, nf] } }'
    echo
  fi
  echo "$n repositories in $dir, $skipped with no release or deploy history."
  [ "$lost" -eq 0 ] || { echo "$lost repositories failed to report." >&2; return 1; }
}

all=0 live_opt= target= tmp=
while [ $# -gt 0 ]; do
  case $1 in
    --all) all=1 ;;
    --live) [ $# -ge 2 ] || die "--live needs a ref"; live_opt=$2; shift ;;
    -h|--help) sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) die "unknown option $1" ;;
    *) [ -z "$target" ] || die "give one path"; target=$1 ;;
  esac
  shift
done

if [ "$all" = 1 ]; then
  [ -z "$live_opt" ] || die "--live works on one repository"
  if [ -z "$target" ]; then
    target=$(common_dir .)
    [ -n "$target" ] || die "not in a git repository, so give a directory"
    target=$(dirname "$(dirname "$target")")
  fi
  [ -d "$target" ] || die "$target is not a directory"
  survey_all "$(cd "$target" && pwd -P)"
else
  target=$(git -C "${target:-.}" rev-parse --show-toplevel 2>/dev/null) || die "not a git repository"
  survey "$target" "$live_opt"
  print_detail
fi
