#!/usr/bin/env bash
# ask.sh — agent にプロンプトを送り、ターン完了まで待ち、出力を読む。
#
# usage: ask.sh <name> (<text> | @<file>) [--timeout MS] [--lines N] [--out FILE]
#   --timeout : 全体の待ち時間（既定 540000 = 9 分。Bash ツールの上限 10 分に収める。
#               長い実装は run_in_background で呼び、3600000 などを渡す）
#   --lines   : 完了後に読む行数（既定 300）
#   --out     : 読んだ出力をこのファイルにも保存する
#
# exit code:
#   0 = idle/done で完了し出力を読んだ
#   3 = blocked（承認 or 質問 UI）。出力を読んでから人間/オーケストレーターが判断する
#   4 = timeout（まだ working の可能性。再送しないこと）
#   5 = 送信できなかった（busy / stalled / 不明）。agent read で状態を見る
set -uo pipefail

if [ "${HERDR_ENV:-}" != 1 ]; then echo "ask.sh: not inside Herdr" >&2; exit 2; fi
if [ $# -lt 2 ]; then echo "usage: ask.sh <name> (<text>|@<file>) [--timeout MS] [--lines N] [--out FILE]" >&2; exit 2; fi

name=$1; arg=$2; shift 2
timeout_ms=540000; lines=300; out=""
while [ $# -gt 0 ]; do
  case "$1" in
    --timeout) timeout_ms=$2; shift 2;;
    --lines) lines=$2; shift 2;;
    --out) out=$2; shift 2;;
    *) echo "ask.sh: unknown option $1" >&2; exit 2;;
  esac
done

if [[ "$arg" == @* ]]; then
  file=${arg#@}
  [ -f "$file" ] || { echo "ask.sh: prompt file not found: $file" >&2; exit 2; }
  text=$(<"$file")
else
  text=$arg
fi

status_of() { jq -r '.result.agent.agent_status // empty' 2>/dev/null; }
seq_of()    { jq -r '.result.agent.completion_seq // 0' 2>/dev/null; }
read_out() { # agent read はプレーンテキストを返す（JSON ではない）。連続する空行は 1 行に詰める
  herdr agent read "$name" --source recent-unwrapped --lines "$lines" 2>/dev/null | cat -s
}
emit() { # emit <state> ; 出力を stdout（と --out）へ
  local st=$1 body seq1
  seq1=$(herdr agent get "$name" 2>/dev/null | seq_of)
  body=$(read_out)
  [ -n "$out" ] && printf '%s\n' "$body" > "$out"
  printf '### ask.sh %s state=%s seq_before=%s seq_after=%s\n' "$name" "$st" "$seq0" "$seq1"
  printf '%s\n' "$body"
}

pre=$(herdr agent get "$name" 2>&1) || { echo "ask.sh: agent get failed: $pre" >&2; exit 5; }
st0=$(status_of <<<"$pre"); seq0=$(seq_of <<<"$pre")
case "$st0" in
  blocked) echo "ask.sh: agent '$name' is already blocked; inspect before sending" >&2; emit blocked; exit 3;;
  working) echo "ask.sh: agent '$name' is still working; do not send a new prompt" >&2; exit 5;;
esac

start=$(date +%s)
# 1) 送信し、ターンが始まった（working / blocked）ことを確認する
sub=$(herdr agent prompt "$name" "$text" --wait --until working --until blocked --timeout 15000 2>&1); rc=$?
if [ $rc -ne 0 ]; then
  if grep -q agent_prompt_stalled <<<"$sub"; then
    # 送信はされたがターン開始を観測できなかった。短時間で終わった可能性があるので seq を見る
    now=$(herdr agent get "$name" 2>/dev/null)
    if [ "$(seq_of <<<"$now")" != "$seq0" ]; then emit "$(status_of <<<"$now")"; exit 0; fi
  fi
  echo "ask.sh: prompt submission problem: $sub" >&2; exit 5
fi
if [ "$(status_of <<<"$sub")" = blocked ]; then emit blocked; exit 3; fi

# 2) idle / done / blocked になるまで待つ（全体 timeout 内でチャンク分割）
while :; do
  elapsed=$(( ($(date +%s) - start) * 1000 ))
  remain=$(( timeout_ms - elapsed ))
  if [ $remain -le 0 ]; then
    echo "ask.sh: timeout after ${timeout_ms}ms; agent may still be working. Do NOT resend." >&2; exit 4
  fi
  chunk=$remain; [ $chunk -gt 540000 ] && chunk=540000
  res=$(herdr agent wait "$name" --timeout "$chunk" 2>&1); rc=$?
  st=$(status_of <<<"$res")
  if [ $rc -eq 0 ] && [ -n "$st" ]; then
    case "$st" in
      blocked) emit blocked; exit 3;;
      idle|done)
        # seq が進んでいなければ古い idle を見ている可能性 → 少し待って再確認
        if [ "$(seq_of <<<"$res")" = "$seq0" ]; then
          sleep 2; again=$(herdr agent get "$name" 2>/dev/null)
          if [ "$(status_of <<<"$again")" = working ]; then continue; fi
          echo "ask.sh: warning: completion_seq did not advance ($seq0); verify output manually" >&2
        fi
        emit "$st"; exit 0;;
    esac
  fi
  # timeout など → 残り時間があればもう一周
  grep -q '"timeout"' <<<"$res" || { echo "ask.sh: wait error: $res" >&2; exit 5; }
done
