#!/usr/bin/env bash
# The runner is the only process that sees the source tree and renders the comment.
set +x
set -euo pipefail
umask 077
fail() { printf 'SchemaTern: %s\n' "$1" >&2; exit 2; }
# Only a completed analysis may return 1. Treat failures of jq, curl or
# other runner tools as an incomplete check.
trap 'exit 2' ERR
for value in "$CG_FETCH" "$CG_COMPOSED" "$CG_IGNORE_SERVERS"; do
  [[ "$value" == true || "$value" == false ]] || fail "expected true or false for workflow switches"
done
[[ "$GITHUB_EVENT_NAME" == pull_request ]] || fail "requires a pull_request workflow"
case "$(uname -s)/$(uname -m)" in
  Linux/x86_64) target=x86_64-unknown-linux-musl ;;
  Linux/aarch64|Linux/arm64) target=aarch64-unknown-linux-musl ;;
  Darwin/arm64) target=aarch64-apple-darwin ;;
  *) fail "unsupported runner platform" ;;
esac
dist="$GITHUB_ACTION_PATH/bin/$target"
binary="$dist/schematern"
[[ -x "$binary" ]] || fail "binary missing for $target"
(cd "$dist" && if command -v sha256sum >/dev/null; then sha256sum -c SHA256SUMS; else shasum -a 256 -c SHA256SUMS; fi) || fail "checksum mismatch"

event="$GITHUB_EVENT_PATH"
pr=$(jq -er '.number | select(type=="number")' "$event")
head=$(jq -er '.pull_request.head.sha' "$event")
base=$(jq -er '.pull_request.base.sha' "$event")
private=$(jq -er 'if .repository.visibility != null then (.repository.visibility != "public" or .repository.private != false) | tostring elif (.repository.private|type) == "boolean" then .repository.private|tostring else error("invalid visibility") end' "$event")
[[ "$pr" =~ ^[1-9][0-9]*$ && "$base" =~ ^[a-f0-9]{40}$ && "$head" =~ ^[a-f0-9]{40}$ ]] || fail "invalid PR identity"
[[ "$GITHUB_REPOSITORY" =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ ]] || fail "invalid repository"
out=$(mktemp -d "$RUNNER_TEMP/schematern.XXXXXXXX")
args=(--repo "$GITHUB_WORKSPACE" --base "$base" --head "$head" --out "$out" --base-waivers)
if [[ "$CG_COMPOSED" == true ]]; then args+=(--composed); fi
if [[ "$CG_IGNORE_SERVERS" == true ]]; then args+=(--ignore-servers); fi
if [[ "$private" == false ]]; then args+=(--public); fi
while IFS= read -r spec || [[ -n "$spec" ]]; do
  if [[ -n "$spec" ]]; then args+=(--spec "$spec"); fi
done <<< "$CG_SPECS"
http() {
  local token=$1
  shift
  [[ "$token" != *$'\n'* && "$token" != *$'\r'* ]] || fail "invalid auth header"
  printf 'Authorization: Bearer %s\n' "$token" |
    curl -q --proto '=https' -fsS --connect-timeout 10 --max-time 40 --header @- \
      -H 'Content-Type: application/json' "$@"
}
worker_request() {
  local route=$1 data=$2 token
  token=$(http "$ACTIONS_ID_TOKEN_REQUEST_TOKEN" --get --data-urlencode audience=schematern \
    "$ACTIONS_ID_TOKEN_REQUEST_URL" | jq -er '.value | select(type=="string" and length>0)') || return 1
  http "$token" --data-binary "$data" "$CG_WORKER/v1/$route" | jq -e '.allowed == true' >/dev/null
}
identity=$(jq -cn --argjson pr "$pr" --arg head "$head" '{pr:$pr,head:$head}')
same_repo=$(jq -r '((.repository.id|type) == "number" and .repository.id > 0 and .pull_request.head.repo.id == .repository.id)' "$event")
if [[ -n "$AIKA1_LICENSE_KEY" ]]; then
  args+=(--offline)
  CG_WORKER=''
  CG_GITHUB_TOKEN=''
else
  if [[ -n "$CG_WORKER" && ( -z "${ACTIONS_ID_TOKEN_REQUEST_TOKEN:-}" || -z "${ACTIONS_ID_TOKEN_REQUEST_URL:-}" ) ]]; then
    if [[ "$private" == false && "$same_repo" == false ]]; then
      printf '%s\n' 'SchemaTern: public fork without OIDC. Running locally without App reporting.' >&2
      CG_WORKER=''
    else
      fail "App reporting requires id-token: write in .github/workflows/schematern.yml"
    fi
  fi
  if [[ -n "$CG_WORKER" ]]; then
    [[ "$CG_WORKER" =~ ^https://[a-zA-Z0-9.-]+$ ]] || fail "worker must be an HTTPS origin"
    worker_request authorize "$identity" || fail "Marketplace entitlement or PR identity unavailable"
  elif [[ "$private" == true ]]; then
    fail "private repos require a Marketplace installation or an offline key"
  fi
  if [[ "$CG_FETCH" == true ]]; then args+=(--fetch-base); fi
fi
status=0
"$binary" "${args[@]}" || status=$?
incomplete() {
  if [[ -n "$CG_WORKER" ]]; then
    worker_request check "$(jq -c '.+{breaking:0,safe:0,waived:0,exit:2}' <<< "$identity")" || true
  fi
  fail "$1"
}
((status<=1)) || incomplete "analysis did not finish"
[[ -s "$out/schematern.sarif" && -s "$out/migration.md" ]] || incomplete "missing report artifacts"
# Extract an allowlist of numbers even for local runs. Do not send the
# contract report, or announce output paths for a partial execution.
summary=$(jq -ces --argjson id "$identity" --argjson status "$status" '
    select(length == 1) | .[0]
    | select(.exit == $status and .exit == (if .breaking > 0 then 1 else 0 end)
        and all(.breaking,.safe,.waived; type == "number" and . >= 0 and . <= 9007199254740991 and . == floor))
    | $id + {breaking,safe,waived,exit}' "$out/schematern.json") || incomplete "invalid result summary"
{
  printf 'exit=%s\n' "$status"
  printf 'report=%s/schematern.json\n' "$out"
  printf 'sarif=%s/schematern.sarif\n' "$out"
  printf 'markdown=%s/migration.md\n' "$out"
} >> "$GITHUB_OUTPUT"
if [[ -n "$CG_WORKER" ]]; then
  worker_request check "$summary" || fail "could not publish Check Run"
fi
# A fork PR has no write token. Do not retry with a privileged pull_request_target job.
if [[ -n "$CG_GITHUB_TOKEN" && "$same_repo" == true ]]; then
  api="https://api.github.com/repos/$GITHUB_REPOSITORY/issues"
  page=1
  id=''
  while :; do
    comments=$(http "$CG_GITHUB_TOKEN" "$api/$pr/comments?per_page=100&page=$page")
    id=$(jq -er '
      if type != "array" then error("invalid comment response") else
        [.[] | select(.user.login=="github-actions[bot]" and ((.body // "") | startswith("<!-- schematern:pr:v1 -->\n")))][0].id // ""
      end' <<< "$comments")
    if [[ -n "$id" ]] || [[ $(jq length <<< "$comments") -lt 100 ]]; then break; fi
    page=$((page+1))
  done
  jq -Rs '{body:.}' "$out/migration.md" > "$out/comment.json"
  if [[ -z "$id" ]]; then
    http "$CG_GITHUB_TOKEN" -X POST --data-binary "@$out/comment.json" "$api/$pr/comments" >/dev/null
  else
    [[ "$id" =~ ^[0-9]+$ ]] || fail "invalid comment id"
    if ! jq -e --argjson id "$id" --rawfile md "$out/migration.md" 'any(.[]; .id == $id and .body == $md)' <<< "$comments" >/dev/null; then
      http "$CG_GITHUB_TOKEN" -X PATCH --data-binary "@$out/comment.json" "$api/comments/$id" >/dev/null
    fi
  fi
fi
exit "$status"
