#!/bin/bash
# Claude Code のグローバル設定を2台のMac間で同期する。
#
#   ./sync.sh pull   リポジトリの settings.json を ~/.claude/ へ反映する（他マシンの変更を取り込む）
#   ./sync.sh push   ~/.claude/settings.json をリポジトリへ取り込む（このマシンの変更を保存する）
#   ./sync.sh link   新しいマシンで初回セットアップする（リンク＋settings.json の配置。既存の settings.json は上書きされる）
#   ./sync.sh skills スキルと Codex 用 AGENTS.md のリンクだけ張る（スキルを足した時はこちら）
#
# CLAUDE.md はシンボリックリンクのため、このスクリプトによる同期は不要。
# settings.json は Claude Code 自身が書き換える（/model 等）ため、
# リンクにすると書き換え時にリンクが実体ファイルへ置き換わる恐れがある。
# そのためコピー方式とし、明示的に push / pull する。

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="$HOME/.claude"

link_skills() {
  mkdir -p "$CLAUDE_DIR/skills"
  for s in "$REPO_DIR"/skills/*/; do
    ln -sfn "${s%/}" "$CLAUDE_DIR/skills/$(basename "$s")"
  done
  # Codex にも同じスキルを渡す（codex スキルは Claude から Codex に振る道具なので渡さない）
  mkdir -p "$HOME/.codex/skills"
  for s in "$REPO_DIR"/skills/*/; do
    name="$(basename "$s")"
    [ "$name" = "codex" ] && continue
    ln -sfn "${s%/}" "$HOME/.codex/skills/$name"
  done
  ln -sfn "$REPO_DIR/AGENTS.md" "$HOME/.codex/AGENTS.md"
}

case "${1:-}" in
  pull)
    cp "$REPO_DIR/settings.json" "$CLAUDE_DIR/settings.json"
    echo "反映しました: リポジトリ -> $CLAUDE_DIR/settings.json"
    ;;
  push)
    cp "$CLAUDE_DIR/settings.json" "$REPO_DIR/settings.json"
    echo "取り込みました: $CLAUDE_DIR/settings.json -> リポジトリ"
    echo "git commit と push を忘れずに。"
    ;;
  link)
    mkdir -p "$CLAUDE_DIR"
    if [ -e "$CLAUDE_DIR/CLAUDE.md" ] && [ ! -L "$CLAUDE_DIR/CLAUDE.md" ]; then
      mv "$CLAUDE_DIR/CLAUDE.md" "$CLAUDE_DIR/CLAUDE.md.backup"
      echo "既存ファイルを CLAUDE.md.backup として退避しました。"
    fi
    ln -sfn "$REPO_DIR/CLAUDE.md" "$CLAUDE_DIR/CLAUDE.md"
    mkdir -p "$CLAUDE_DIR/skills"
    link_skills
    cp "$REPO_DIR/settings.json" "$CLAUDE_DIR/settings.json"
    echo "セットアップ完了: CLAUDE.md をリンクし、settings.json を配置しました。"
    ;;
  skills)
    link_skills
    echo "スキルと AGENTS.md のリンクを張りました（Claude と Codex）。settings.json は触っていません。"
    ;;
  *)
    echo "使い方: ./sync.sh {pull|push|link|skills}" >&2
    exit 1
    ;;
esac
