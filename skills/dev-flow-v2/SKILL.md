---
name: dev-flow-v2
description: "Herdr 上で複数の AI agent を束ねて機能開発を回すオーケストレーター用フロー。プランナー(Opus 5.5 max + advisor) → CTO(Opus 5.5 max) と テックリード(Codex gpt-6.1-sol max) のプランレビュー(最大 3 round) → 人間の要所判断 → 実装(Sonnet/Opus 5.5 xhigh、分割できれば並列) → 同じレビュアーのコードレビュー(最大 3 round) → セキュリティレビュー(Fable xhigh / Opus 5.5 max、最大 3 round) → PR or commit。ユーザーが /dev-flow-v2 を明示的に呼んだときだけ使う。HERDR_ENV=1 が必要。"
argument-hint: "<実装したいタスクの説明。複数なら箇条書き>"
disable-model-invocation: true
---

# dev-flow-v2

自分はオーケストレーター。プラン・実装・レビューは Herdr の別 tab に起動した agent に任せ、自分は「依頼・待つ・読む・統合する・判断する・進める」を受け持つ。

## 大原則

- 実装は impl に任せる。agent への依頼は、起動・文脈の読み直し・報告の読み直しのぶん時間とコストがかかる。そのため Step 5〜8 の修正のうち数回の編集で終わるもの（レビュー指摘や動作確認の失敗の小さな直し）は、impl に投げずに自分で直してよい。ただし impl がまだ作業中の part のファイルには手を入れない。自分で直したら Step 5-5 の動作確認を再実行し、直した内容をその step の修正記録（`fix-code-r<n>.md` など）に書く。git 操作（branch / add / commit / push / PR）は自分でやる。
- タスクごとに新しい tab を作り、既存 tab の agent は流用しない。自分が作った tab 以外は閉じない。
- 自分が作った tab は、役目を終えて以降の step で使わなくなった時点で閉じてよい（Step 8 まで待たない）。閉じる前に `herdr agent get <name>` で idle/done を確認する（working / blocked なら閉じない）。目安: planner → Step 4 の後、cto / lead → Step 6 が「問題なし」で終わった後、使えなくなった lead（Codex の上限・故障）→ lead-opus に切り替えた時点、先行 part の impl → その part をコミットした後、残りの impl → Step 7 の修正が終わった後、sec → Step 7 の後。閉じた tab は `state.md` に記録する。
- レビューは粗く。Must fix / Should fix だけ扱い、スタイル・起きないエッジケース・要件にない抽象化は捨てる。過剰設計は「削る」方向で指摘する。
- 迷ったら、まず `requirements.md` と `plan.md` に答えがあるか見る。あれば自分で決めて進める。なければ、判断に必要な背景だけを添えて人間に短く聞く。
- agent の承認ダイアログ（blocked）は自動で答えない。
- コンテキストが圧縮されたら `<DIR>/state.md` を読み直してから続ける。

## Step 0: 前提と準備

1. `test "${HERDR_ENV:-}" = 1` が通らなければ「Herdr の外なので使えない」と伝えて止まる。
2. `herdr` スキルを未読なら Skill ツールで読み、そのルール（ID は JSON から取る、`--no-focus`、blocked は勝手に答えない）に従う。`prompts.md`（このスキルと同じディレクトリ）も一度読む。
3. 変数を決める:
   - `slug`: タスク名の kebab-case、`[a-z0-9-]` で 20 文字以内。
   - `DIR`: セッションの scratchpad 配下 `dev-flow-v2/<slug>/`（絶対パス）。`mkdir -p`。
   - `S=~/.claude/skills/dev-flow-v2/scripts`、`export DEVFLOW_DIR=$DIR`。
4. `$DIR/requirements.md` を書く: ユーザーの依頼を原文のまま + 自分が確認した前提。要件に明らかな穴（何を作るか判らない）があればここで人間に聞く。それ以外は聞かずに進める。
5. `$DIR/state.md` を作る: slug / DIR / 現在の step / round 数 / 決めたモデル。tab と agent は `spawn.sh` が追記する。
6. git を確認して `state.md` に記録する:
   - `git rev-parse --is-inside-work-tree` が通らなければ「git なし」。Step 8 は報告だけになる。
   - git なら現在ブランチ、`git status --porcelain` の結果を `$DIR/git-before.txt` に保存。
   - `git remote -v` に origin があり `gh auth status` が通れば「PR 可」、それ以外は「commit のみ」。
7. 全ての Bash 呼び出しはプロジェクトルートで行う（`spawn.sh` は `$PWD` を tab の cwd にする）。

## agent 一覧（モデル・引数）

`<役割文>` は `prompts.md` の役割文。`<DIR>` は絶対パス。`--add-dir` と `--disallowedTools` は可変長引数なので末尾に置く。

| 役割 | agent 名 | kind | `--` の後ろの引数 |
|---|---|---|---|
| planner（tab1） | `plan-<slug>` | claude | `--model claude-opus-5-5 --effort max --permission-mode auto --append-system-prompt "<planner>" --add-dir <DIR>` |
| cto（tab2） | `cto-<slug>` | claude | `--model claude-opus-5-5 --effort max --permission-mode auto --append-system-prompt "<cto>" --add-dir <DIR> --disallowedTools Edit Write NotebookEdit` |
| lead（tab3） | `lead-<slug>` | codex | `-m gpt-6.1-sol -c 'model_reasoning_effort="max"' -s read-only -a never` |
| lead 代替（Codex 不可時） | `lead-opus-<slug>` | claude | cto と同じ引数で役割文だけ `<lead-opus>` |
| impl（分割なし） | `impl-<slug>` | claude | `--model <impl-model> --effort xhigh --permission-mode auto --append-system-prompt "<impl>" --add-dir <DIR>` |
| impl（分割あり、part ごと） | `impl-<part>-<slug>` | claude | 同上。`<part>` は `fe` / `be` など短く |
| sec | `sec-<slug>` | claude | `--model <sec-model> --effort <sec-effort> --permission-mode auto --append-system-prompt "<sec>" --add-dir <DIR> --disallowedTools Edit Write NotebookEdit` |

モデルの決め方（plan.md の「難易度」「セキュリティ懸念」から機械的に決める。迷ったら高い方）:

- `<impl-model>`: part の難易度 low → `claude-sonnet-5-5`、high → `claude-opus-5-5`。
- `<sec-model>` / `<sec-effort>`: セキュリティ懸念「あり」→ `claude-fable-5-1` / `xhigh`、「なし」→ `claude-opus-5-5` / `max`。

agent 名は Herdr サーバー全体で一意。`spawn.sh` が衝突を検出して失敗したら slug を変える。

## ヘルパー

```bash
S=~/.claude/skills/dev-flow-v2/scripts
export DEVFLOW_DIR=<DIR>

# tab を作って agent を起動する。stdout に {"tab_id","pane_id","name","kind"}。state.md に 1 行追記。
$S/spawn.sh <tab-label> <agent-name> <kind> -- <引数...>

# プロンプトを送り、ターン開始を確認し、idle/done/blocked まで待ち、画面を読む。
$S/ask.sh <agent-name> "<text>" [--timeout MS] [--lines N] [--out FILE]
$S/ask.sh <agent-name> @<prompt-file> ...
```

`ask.sh` の exit code: 0 完了 / 3 blocked / 4 timeout（まだ working の可能性。再送しない）/ 5 送れなかった。

待ち方:

- `ask.sh` を呼ぶ Bash は必ず `timeout: 600000`。`--timeout` の既定は 540000（9 分）。
- 9 分を超えそうな依頼（実装、大きなレビュー）は Bash を `run_in_background: true` にし、`--timeout 3600000 --out <DIR>/<agent>-<step>.md` を付ける。終了通知が来たら `--out` のファイルを読む。
- 並列依頼（レビュー 2 本、実装 2 本）は同じ応答内で複数の background `ask.sh` を同時に投げる。
- exit 3（blocked）: 出力を読む。agent からの仕様質問で、答えが requirements / plan にあれば自分で `herdr agent prompt <name> "<答え>"` を送って `herdr agent wait <name> --timeout 540000` で待つ。答えがなければ人間に聞く。承認ダイアログは必ず人間に聞く。
- exit 4（timeout）: 再送しない。`herdr agent get <name>` が working なら `herdr agent wait <name> --timeout 540000` で待ち直す。
- exit 5: `herdr agent read <name> --source recent-unwrapped --lines 60` で状況を見てから判断する。
- 出力が途中で切れている時だけ、書き込みできる agent（planner・impl）には「結果を Markdown で `<DIR>/<name>-<step>.md` に書いてパスだけ返して」と頼み直す。ファイルを書けない agent（Edit / Write を禁止した cto・lead-opus・sec と、read-only の Codex）は `--lines` を増やして再読する。

Codex の usage 上限: `lead` の起動直後と各ターン後の出力で、レビュー本文ではなく Codex 自身のメッセージに `usage limit` / `rate limit` / `quota` / `try again` のどれかがあれば上限とみなす。レビュー本文にこれらの語が出てくるだけなら上限ではない。上限なら待たずに `lead-opus-<slug>` を新 tab で起動し、以降のレビューはそちらに投げる。ユーザーに一言伝える。

レビューの統合（Step 3 / 6 / 7 共通）:

1. 両レビューを読み、重複を 1 つにまとめ、出典を `[CTO]` `[Lead]` で付ける。cto・lead の返事で、最後の「以上 N 件」より見えている項目が少なければ先頭が切れているので、`herdr agent read <name> --source recent-unwrapped --lines <より大きい数>` で読み直す。
2. 捨てる: Nice to have、スタイル・命名、起きないエッジケース、要件にない抽象化・拡張性、「将来のため」の提案。cto・lead の指摘で確信度が「低」のものは、挙げられた箇所を自分で読んで確かめ、問題が確かめられたものだけ残す。
3. 残りを Must fix / Should fix の順で `<DIR>/review-<plan|code|sec>-r<n>.md` に書く。
4. 両者が矛盾していたら requirements / plan で決められる時は自分で決め、決められなければ人間に短く聞く。
5. 両方「問題なし」、または捨てた後に何も残らなければ、その round で終了。

round の打ち切り: 次の round は前の round に Must fix があった時だけ。最大 3 round。3 round 後も Must fix が残れば人間に報告して判断を仰ぐ。

## Step 1: プラン作成（tab1）

1. `planner` `cto` `lead` の 3 つを同じ応答内で `spawn.sh` で起動する（レビュアーを先に起動しておくと Step 2 の待ちが減る）。
2. `planner` に prompts.md「Step 1」を送る。`ask.sh ... --timeout 1800000` を background で。
3. 返事を読む。advisor を呼べなかったと言っていたら、`cat $DIR/plan.md` で内容を会話に出してから自分で `advisor` を呼び、意見を `<DIR>/advisor-plan.md` に書いて planner に反映させる。
4. `plan.md` を読み、構成（1〜9）が揃っていることを確認する。足りなければ planner に追記させる。

## Step 2: プランレビュー（tab2 + tab3、並列）

1. `cto` と `lead` に prompts.md「Step 2」を同時に送る（lead は先頭に役割文を付ける）。両方 background。
2. 両方読む。lead は usage 上限チェック。
3. 統合して `<DIR>/review-plan-r1.md` を書く。

## Step 3: プラン修正（最大 3 round）

1. `review-plan-r<n>.md` のパスを `planner` に送り（prompts.md「Step 3」）、返事の要約を `<DIR>/plan-changes-r<n>.md` に書く。
2. Must fix があった round の後だけ、`cto` `lead` に再レビュー（prompts.md「Step 3 再レビュー」）を送る。
3. 「問題なし」か、3 round 到達で終了。残った Must fix は Step 4 の判断事項に入れる。

直接 reviewer → planner にやり取りさせるのではなく自分が中継する。理由: 2 人が同時に 1 人へ prompt すると working 中の送信で崩れる、過剰設計の指摘を自分がふるいにかける必要がある。

## Step 4: 人間の判断と tab1 の片付け

1. 判断が必要な「肝」を集める: `plan.md` 9 の要判断事項、レビューで割れて自分で決められなかった点、3 round 後に残った Must fix。肝の定義は「不可逆な選択（スキーマ変更・公開 API の契約・データ削除）、外部サービスやコスト、要件の解釈が割れる点」。
2. 肝があれば `AskUserQuestion` で 1 問ずつ、判断に必要な背景だけを添え、選択肢付きで聞く。決まった内容を `requirements.md` の「決定事項」に追記し、planner に反映させる（prompts.md「Step 4」）。肝がなければ何も聞かず進める。
3. `plan.md` 5〜7 から実装の分割・各 part のモデル・sec のモデルを決め、`state.md` に書く。
4. `herdr agent get plan-<slug>` が idle/done であることを確認して `herdr tab close <tab1_id>`。`cto` `lead` は Step 6 で使うので開けたまま。

## Step 5: 実装（1 tab か part ごとに並列）

1. git なら: `main` / `master` 上にいる時だけ `git switch -c feat/<slug>`。既にブランチ上ならそのまま。
2. 同じ応答内で、`impl`（分割なしなら 1 つ、分割ありなら part ごと）と `sec` を `spawn.sh` で起動する。
3. 各 `impl` に prompts.md「Step 5」を送る。全て background、`--timeout 3600000`。
4. 完了したら返事を読む。質問で止まっていたら「待ち方」の blocked 手順。変更ファイル一覧を `<DIR>/changed-files.md` に書く（git なら `git status --porcelain` と `git-before.txt` の差分を正とする）。
5. 自分で動作確認する: `plan.md` 8 のコマンド（テスト・lint・ビルド）を Bash で実行する。失敗したら出力を `<DIR>/verify-r<n>.md` に書き、担当 `impl` に直させて再確認（最大 3 回）。並列実装中のテスト失敗は競合のことがあるので、全 part 完了後に自分で再実行してから判断する。

## Step 6: コードレビュー（tab2 + tab3、最大 3 round）

1. `cto` `lead` に prompts.md「Step 6」を同時に送る。
2. 統合して `<DIR>/review-code-r<n>.md` を書く。指摘が残っていれば担当 `impl`（分割時はファイルの所有 part。不明なら全 impl に該当箇所だけ）に修正依頼を送る。
3. 修正後: `changed-files.md` を更新し、Step 5-5 の動作確認を再実行し、修正要約を `<DIR>/fix-code-r<n>.md` に書く。
4. Must fix があった round の後だけ再レビュー。「問題なし」か 3 round で終了。
5. 終了したら `cto` `lead` の tab を閉じる（Step 7 の再レビューは `sec` が行うので不要）。

## Step 7: セキュリティレビュー（新 tab、最大 3 round）

1. `sec` に prompts.md「Step 7」を送る。要件・プラン・変更ファイル一覧の 3 つのパスを必ず渡す。
2. Step 6 と同じ手順で統合（Critical / High は Must fix、Medium は Should fix 扱い）→ `impl` に修正 → 動作確認 → 再レビュー。ファイル名は `review-sec-r<n>.md` / `fix-sec-r<n>.md`。
3. Critical が 3 round 後も残っていたら PR / commit に進まず人間に報告する。
4. 終了したら `sec` と全 `impl` の tab を閉じる（Step 8 の確認で修正が必要になったら、新しい tab で impl を起動する）。

## Step 8: PR or commit、次のタスクへ

1. `advisor` を一度呼び、抜け（未対応の Must fix、動作確認漏れ、要件とのずれ）がないか確認する。
2. 動作確認コマンドを最後にもう一度実行する。
3. git なし → 変更ファイル一覧と確認結果を報告して終了。
4. git あり:
   - 秘密情報チェック: `changed-files.md` のファイルを `grep -nEi 'api[_-]?key|secret|token|password|BEGIN (RSA|EC|OPENSSH) PRIVATE' ` で見る。実値らしきものがあれば commit せず人間に聞く。
   - `git add <changed-files.md のファイルだけ>`。`git add -A` は使わない。
   - `git commit` のメッセージ: 1 行目 `<type>: <要約>`、本文に plan.md の目的と動作確認。会話の system-reminder に attribution 行の指定があればそれを末尾に付ける。
   - PR 可: `git push -u origin <branch>` → `<DIR>/pr-body.md`（目的 / 変更点 / 動作確認 / レビューで直した主な点 / 残った指摘）を書き `gh pr create --title "<要約>" --body-file <DIR>/pr-body.md`。URL を控える。
   - PR 不可: commit まで。
   - force push、`--no-verify`、既存コミットの書き換えはしない。
5. ユーザーに報告: 何を作ったか / PR URL か commit hash / 残った指摘 / 人間に判断してもらった点。
6. この run で作った tab のうち、まだ開いているもの（cto / lead / impl* / sec）を閉じる。ユーザーが「残して」と言った時だけ残す。閉じる前に各 agent が idle/done であることを `herdr agent get` で確認する。
7. 依頼に次のタスクがあれば、新しい slug で Step 0 から始める。無ければ終了。
