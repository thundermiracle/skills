#!/usr/bin/env bash
# spawn.sh — Herdr に新しい tab を作り、その root pane で agent を起動する。
#
# usage: spawn.sh <label> <name> <kind> [-- <agent-args...>]
#   label : tab のラベル（人間向け表示）
#   name  : herdr agent 名（[a-z][a-z0-9_-]{0,31}、live agent 間で一意）
#   kind  : claude | codex | ...
#   --    : 以降は agent 本体への引数
# env:
#   DEVFLOW_DIR : 設定されていれば $DEVFLOW_DIR/state.md に 1 行追記する
#
# 成功時 stdout に JSON 1 行: {"tab_id":..,"pane_id":..,"name":..,"kind":..}
# 失敗時 stderr にメッセージ、exit 1。tab は作ったまま残す（orchestrator が判断する）。
set -uo pipefail

if [ "${HERDR_ENV:-}" != 1 ]; then
  echo "spawn.sh: not inside Herdr (HERDR_ENV!=1)" >&2; exit 2
fi
if [ $# -lt 3 ]; then
  echo "usage: spawn.sh <label> <name> <kind> [-- <agent-args...>]" >&2; exit 2
fi
label=$1; name=$2; kind=$3; shift 3
[ "${1:-}" = "--" ] && shift

if ! [[ "$name" =~ ^[a-z][a-z0-9_-]{0,31}$ ]]; then
  echo "spawn.sh: invalid agent name '$name' (need [a-z][a-z0-9_-]{0,31})" >&2; exit 2
fi

# 名前衝突チェック（live agent はサーバー全体で一意）
if herdr agent list 2>/dev/null | jq -e --arg n "$name" '.result.agents[]? | select((.name? // "") == $n)' >/dev/null; then
  echo "spawn.sh: agent name '$name' already in use (see: herdr agent list)" >&2; exit 1
fi

resp=$(herdr tab create --workspace "$HERDR_WORKSPACE_ID" --cwd "$PWD" --label "$label" --no-focus 2>&1) || {
  echo "spawn.sh: tab create failed: $resp" >&2; exit 1; }
tab_id=$(jq -r '.result.tab.tab_id' <<<"$resp")
pane_id=$(jq -r '.result.root_pane.pane_id' <<<"$resp")
if [ -z "$tab_id" ] || [ "$tab_id" = null ] || [ -z "$pane_id" ] || [ "$pane_id" = null ]; then
  echo "spawn.sh: unexpected tab create response: $resp" >&2; exit 1
fi

# shell がプロンプトに戻るまで待つ（foreground process が無くなるまで、最大 15 秒）
for _ in $(seq 1 30); do
  n=$(herdr pane process-info --pane "$pane_id" 2>/dev/null | jq -r '.result.process_info.foreground_processes | length' 2>/dev/null || echo x)
  [ "$n" = 0 ] && break
  sleep 0.5
done

if [ $# -gt 0 ]; then
  out=$(herdr agent start "$name" --kind "$kind" --pane "$pane_id" --timeout 120000 -- "$@" 2>&1)
else
  out=$(herdr agent start "$name" --kind "$kind" --pane "$pane_id" --timeout 120000 2>&1)
fi
rc=$?
if [ $rc -ne 0 ]; then
  echo "spawn.sh: agent start failed (tab=$tab_id pane=$pane_id). Inspect with: herdr agent read $pane_id --source recent-unwrapped --lines 60" >&2
  echo "$out" >&2
  exit 1
fi

if [ -n "${DEVFLOW_DIR:-}" ]; then
  mkdir -p "$DEVFLOW_DIR"
  printf -- '- %s: name=%s kind=%s tab=%s pane=%s\n' "$label" "$name" "$kind" "$tab_id" "$pane_id" >> "$DEVFLOW_DIR/state.md"
fi

jq -nc --arg t "$tab_id" --arg p "$pane_id" --arg n "$name" --arg k "$kind" \
  '{tab_id:$t,pane_id:$p,name:$n,kind:$k}'
