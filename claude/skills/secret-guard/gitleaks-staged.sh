#!/bin/bash
# add 済みの中身を gitleaks で検査する。値は表示しない（ファイル名:行 ルール名だけ）。
# 包みの役目は素通り防止だけ: ①リポジトリ直下を検査 ②git の外・道具の故障は検査エラー ③バイナリ扱いは要確認で止める
# 終了コード: 0=OK / 1=要確認あり / 2=検査エラー
set -u
set -o pipefail
command -v gitleaks >/dev/null 2>&1 || { echo "検査エラー: gitleaks が入っていない"; exit 2; }
top=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "検査エラー: git の中ではない"; exit 2; }
work=$(mktemp -d) || { echo "検査エラー: 作業場所を作れない"; exit 2; }
# 途中で落ちた時は「要確認」ではなく「検査エラー」にする
trap 'st=$?; rm -rf "$work"; if [ -z "${DONE:-}" ]; then echo "検査エラー: 検査が途中で止まった（終了コード ${st}）"; exit 2; fi' EXIT
printf '{{range .}}要確認: {{.File}}:{{.StartLine}} {{.RuleID}}\n{{end}}' > "$work/t"
hit=0; err=0

# ① gitleaks 本体（漏れは終了コード 3、それ以外の非0は故障）
gitleaks git --staged --pre-commit --redact --no-banner --no-color --log-level error \
  --exit-code 3 -f template --report-template "$work/t" -r "$work/r" "$top" >/dev/null 2>&1
rc=$?
case $rc in
  0) ;;
  3) cat "$work/r"; hit=1 ;;
  *) echo "検査エラー: gitleaks が失敗した（終了コード ${rc}）"; err=1 ;;
esac

# ② バイナリ扱いのファイルは gitleaks の差分検査で中身が見えないので、要確認で止める（削除は除く）
git -C "$top" diff --cached --no-renames --diff-filter=d --numstat -z > "$work/n" || { DONE=1; echo "検査エラー: 差分の一覧を取れない"; exit 2; }
while IFS= read -r -d '' rec; do
  case "$rec" in -$'\t'-$'\t'*) echo "要確認: ${rec#-$'\t'-$'\t'}（バイナリ扱いで検査できない）"; hit=1 ;; esac
done < "$work/n"

[ "$err" = 1 ] && { DONE=1; echo "検査エラーあり。commit しない"; exit 2; }
[ "$hit" = 1 ] && { DONE=1; echo "要確認あり。commit せず、ファイル名と行をボスに伝える"; exit 1; }
DONE=1; echo "OK: 該当なし"; exit 0
