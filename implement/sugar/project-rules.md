# プロジェクトの共有ルールのひな形

sugar を使うプロジェクトで、ソースのリポジトリに書くもののひな形。詳細設計: `design/sugar/detail-design/project-rules.md`

プロジェクトで sugar を使い始めるときに、AGENTS.md・CLAUDE.md・.gitignore を書いてコミットする（一度だけ）。

## AGENTS.md

共有ルールの中身はここに書く。「sugar」の節（ハーネスの案内）はそのまま写す。ほかの節は例なので、プロジェクトに合わせて書く。

```markdown
# <プロジェクト名>

## sugar

`.sugar/direction.md` があれば、作業を始める前に読み、それに沿って判断する。

## 決まり

- （例）コミットのメッセージは日本語で書く。

## 構成

- （例）`src/` — アプリのソース。
```

## CLAUDE.md

`AGENTS.md` を取り込む 1 行だけを書く。Claude Code にしかない決まりがあれば、その下に書く。

```markdown
@AGENTS.md
```

## .gitignore

sugar のファイルを git の管理外にする。次の行をそのまま写す。

```gitignore
# sugar（ハーネス）のファイル
/.sugar/
/.sugar.local/
/.claude/skills/sugar-*/
/.agents/skills/sugar-*/
```

## 開発者ごとのルール

作業フォルダの `.sugar.local/AGENTS.md` に、共有ルールと同じ形で書く（「sugar」の節は要らない）。長いものはフォルダの中の別のファイルに分け、`AGENTS.md` から案内する。`.gitignore` で git の管理外になるので、ほかの開発者には見えない。

全員に要ると分かったら、節を共有ルールの `AGENTS.md` に、別のファイルはソースのリポジトリに移す。
