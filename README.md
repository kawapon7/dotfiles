# dotfiles

Mac mini と MacBook Air で共有する設定ファイル。

## claude/ — Claude Code のグローバル設定

| ファイル | 同期方式 | 備考 |
|---|---|---|
| `CLAUDE.md` | シンボリックリンク | `~/.claude/CLAUDE.md` から参照。Claude Code だけの決まり。1行目で `AGENTS.md` を取り込む。編集は即座に両方へ反映される（要 push/pull） |
| `AGENTS.md` | シンボリックリンク | 共通ルールの原本。`~/.codex/AGENTS.md` から参照（Claude Code は上の取り込みで読む） |
| `settings.json` | コピー | Claude Code 自身が書き換えるため、`sync.sh` で明示的にやり取りする |

### 新しいマシンでの初回セットアップ

```bash
git clone <このリポジトリ> ~/dotfiles
cd ~/dotfiles/claude
./sync.sh link
```

### 日常の運用

このマシンで設定を変えたとき（`/model` での変更を含む）:

```bash
cd ~/dotfiles/claude && ./sync.sh push && git add -A && git commit -m "chore: settings 更新" && git push
```

他のマシンの変更を取り込むとき:

```bash
cd ~/dotfiles && git pull && ./claude/sync.sh pull
```

## 同期しないもの

`~/.claude/` 配下には次のものが含まれるが、いずれも**同期対象外**とする。

- `.credentials.json` — 認証トークン。リポジトリに入れてはならない
- `sessions/`、`history.jsonl`、`projects/` — 会話履歴。マシン固有
- `plugins/` — 各マシンで `claude plugin install` により再構築する

## プロジェクト固有の設定について

各リポジトリの `.claude/`（スキル、`settings.local.json`、プロジェクトの `CLAUDE.md`）は
そのリポジトリ自身で Git 管理されているため、ここでは扱わない。
`git pull` すれば自動的に両マシンで揃う。

## Codex のグローバル指示

共通ルールは `claude/AGENTS.md`。Codex は `~/.codex/AGENTS.md` からシンボリックリンクで参照し、
Claude Code は `claude/CLAUDE.md` の1行目 `@~/dotfiles/claude/AGENTS.md` で取り込む。
`claude/CLAUDE.md` には Claude Code だけの決まりを置く。
ホーム直下（`~/AGENTS.md`）には置かない（Claude Code が全フォルダで CLAUDE.md と二重に読むため）。

```bash
ln -sfn ~/dotfiles/claude/AGENTS.md ~/.codex/AGENTS.md
```

（`./claude/sync.sh skills` でも張られる）

## スキルの共有（Claude と Codex）

`claude/skills/` のスキルは `~/.claude/skills/` と `~/.codex/skills/` の両方にリンクする（`codex` スキルは Claude 専用なので Codex には張らない）。
スキルを足した時・新しいマシンでは:

```bash
cd ~/dotfiles/claude && ./sync.sh skills
```

`./sync.sh link` は settings.json も上書きするので、スキルを足しただけの時は使わない。
