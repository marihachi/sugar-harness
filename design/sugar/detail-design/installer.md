# 詳細設計書: 導入スクリプト（sugar）

- 部品: 導入スクリプト（基本設計書「部品と関係」）
- 満たす要件: R8、R11
- 実装: `implement/sugar/install.sh`

## 役割

指定したプロジェクトの作業フォルダに共通部分を置く。もう一度動かすと更新になり、`uninstall` で外す。git の管理外にするのはソースのリポジトリの `.gitignore` の役目で、導入スクリプトは除外があるかを確かめて知らせるだけにする。

## 使い方

```sh
sh <ハーネスのリポジトリ>/implement/sugar/install.sh install <作業フォルダ>
sh <ハーネスのリポジトリ>/implement/sugar/install.sh uninstall <作業フォルダ>
```

- 導入と更新は同じ `install` にする。何度動かしても同じ結果になるようにして、開発者が覚えることを減らす。
- `<作業フォルダ>` は、作業フォルダの中のどのフォルダを指定してもよい。git の作業フォルダのルートに置く。
- sh で書く。mac・Linux ではそのまま、Windows では Git for Windows に付いてくる Git Bash で動く。git を使う開発者なら、どの OS でも追加で入れるものがない。POSIX sh の範囲で書き、bash にしかない書き方は使わない。
- Windows のパスは `C:/...` か `/c/...` の形で渡す。

## 作業フォルダに置くもの

| 置く場所 | 中身 | もと |
| -------- | ---- | ---- |
| `.sugar/direction.md` | 方向性 | `implement/sugar/direction.md` |
| `.sugar/source` | 置いたハーネスの状態（ハーネスのリポジトリのコミット、まだコミットしていない変更があったか、置いた日時） | 導入スクリプトが書く |
| `.claude/skills/sugar-<名前>/`、`.agents/skills/sugar-<名前>/` | 共通のワークフローの Skill（`sugar-plan`、`sugar-do`、`sugar-improve`）。同じものを両方に置く | `implement/sugar/skills/sugar-<名前>/` |

- コピーで置く。リンクは Windows で権限が要り、エージェントがリンク先の Skill を見つけるかも分からないため。ハーネスを更新したら、導入スクリプトを動かし直す。
- `.sugar/source` は、開発者どうしで同じハーネスが入っているかを確かめるために置く（R11）。ハーネスのリポジトリを更新しても動かし直していなければ、ここで分かる。
- `.sugar.local/` は、開発者とエージェントが作る（開発者ごとのルール、計画の文書、ハーネスへの提案）。導入スクリプトは作らず、中を書き換えず、外すときも消さない。

## 手順

### install

1. 指定したフォルダが git の作業フォルダかを確かめ、ルートを求める。違えば止める。
2. sugar が置く場所（上の表と `.sugar.local/`）に、git で管理されているファイルがないかを確かめる。あれば止める。ソースのリポジトリのファイルを消さないため（基本設計書 判断 6）。
3. 前に置いた `.sugar/`、`.claude/skills/sugar-*/`、`.agents/skills/sugar-*/` を消し、置き直す。ハーネスから消えた Skill が残らないようにするため。
4. `.sugar/source` を書く。
5. 次がなければ、知らせる。ソースのリポジトリのファイルなので、導入スクリプトは書き換えない。書く内容は共有ルールのひな形（`implement/sugar/project-rules.md`）にある。
   - `AGENTS.md` のハーネスの案内（`.sugar/direction.md` を含む行）
   - sugar のファイルの除外。`git check-ignore` で、sugar が使う場所が git の管理外になっているかを確かめる
6. 作業中の会話のエージェントに `AGENTS.md` を読み直させるよう知らせる（基本設計書「開発者がすること」）。開発者が読んでも、導入を動かしたエージェントが読んでも分かる文にする。

### uninstall

1. install の 1、2 と同じことを確かめる。
2. `.sugar/`、`.claude/skills/sugar-*/`、`.agents/skills/sugar-*/` を消す。導入スクリプトが作って空になった `.claude/skills/` などのフォルダも片づける。

`.sugar.local/` は残す。ソースのリポジトリの案内や `.gitignore` の行は、プロジェクトのものなので触れない。

## 名前を予約する

`.sugar/`、`.sugar.local/`、`sugar-` で始まる Skill は sugar のものとして扱う。`.sugar/` と `sugar-` で始まる Skill は、install のたびに消して置き直す。プロジェクトや開発者は、この名前を使わない（基本設計書の規約「名前」）。

## 試行分に入れないもの

- 導入したプロジェクトを覚えておき、まとめて更新する機能。使っていて要ると分かったら足す（R7）。
