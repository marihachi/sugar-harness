# リリースのバージョンが zip の meta.json に書き込まれるか

- 要件: 要件7（導入されているハーネスのバージョンが分かる）
- 比べたもの: 種類が `仕組み` で、エージェントが関わらないので、比べずに作成したものを動かして確認した（方針1）。
- 場面: 一時フォルダに、このリポジトリの作業中のファイルで git リポジトリを作成し、手元だけのリモート（bare リポジトリ）を `origin` にした。`v2.1` のタグを作成して push した状態から始めた。
  - `scripts/release.sh` を、次の場面で実行した: 形の違うバージョン（`2`）、まだコミットしていない変更がある、タグがすでにある（`2.1`）、版の実装がない（`3.0`）、確認で N を選ぶ、確認で y を選ぶ、origin にだけタグがある、main 以外のブランチ、main が origin/main とずれている。
  - `.github/workflows/release.yml` の zip を作成するステップを取り出し、手元で実行した。手元に `jq` と `zip` がないので、同じ引数で動く Python の代わりを使った。タグは `v2.2`、`v3.0`、`v2`。
- 結果:
  - スクリプト: 形の違うバージョン、変更がある、タグがある、main 以外、ずれている、origin にだけタグがある（fetch でタグを取得し、「すでにあります」で止まった）は、エラーを出して何も変更せずに止まった。版の実装がない場面は、初めはメッセージを出さずに終了コード 2 で止まった（`pipefail` で `ls` の失敗が終了になった）。直した後は、エラーを出して止まった。N では、タグだけが手元に残り、取り消し方が示され、リモートには push されなかった。y では、`v2.2` のタグがリモートに push された。コミットは作成されなかった。
  - ワークフロー: `v2.2` では `sugar-v2.2.zip` が作成され、中身は `sugar/SETUP.md`、`sugar/SUGAR.md`、`sugar/meta.json`、`README.md`、`LICENSE` で、zip の中の `meta.json` の `version` は `2.2` だった。リポジトリの `meta.json` は `dev` のままだった。`v3.0` と `v2` はエラーで止まった。
- 判断: 満たせている。リリースした zip からはバージョンが分かり、リポジトリは `dev` のまま残る。ただし `jq` と `zip` は代わりのもので動かしたので、本物での動きは次のリリースで確認する。
- 追記（v2.2 のリリース）: `scripts/release.sh 2.2` でタグを作成して push し、ワークフローが成功した。リリースの `sugar-v2.2.zip` の中身は `sugar/SETUP.md`、`sugar/SUGAR.md`、`sugar/meta.json`、`README.md`、`LICENSE` で、`meta.json` の `version` は `2.2` だった。本物の `jq` と `zip` でも効いている。
- 追記（zip の作成とリリースを `scripts/release.sh` に移した後）: 同じく一時フォルダの複製と手元だけのリモートで、`gh` を引数を記録する偽物に差し替えて動かした。gh にログインしていない、タグがある、版の実装がない、変更が残っている場面は、エラーを出して止まった。N では zip の中身を示した後、タグも作成せずに止まった。y では、タグを push し、`gh release create v2.3 <zip> --title v2.3 --generate-notes --verify-tag` を呼んだ。渡した zip の中身は `sugar/SETUP.md`、`sugar/SUGAR.md`、`sugar/meta.json`、`README.md`、`LICENSE` で、`meta.json` の `version` は `2.3`、リポジトリの `meta.json` は `dev` のままで、作業フォルダに変更は残らなかった。`gh release create` が失敗したときは、タグを push した後であることと、次にすることを示して止まった。本物の `gh` でのリリースは、次のリリースで確認する。
- 追記（`scripts/release.sh` を見直した後）: zip の中身をコミットから取り出し（`git archive`）、`meta.json` を `sed` で書き換え、タグを `gh release create --target <コミット>` で GitHub に作成させる形にした。同じく偽物の `gh` で動かした。止まるべき場面（形、未ログイン、タグがある、版がない、変更がある、main 以外、origin/main とずれている）はエラーで止まった。N でも、リリースの作成が失敗しても、タグは手元にもリモートにも作成されなかった。y では `gh release create v2.3 <zip> --target <HEAD のコミット> --title v2.3 --generate-notes` を呼び、zip の中の `meta.json` は `2.3`、`.gitignore` で除外して `sugar/` に置いたファイルは zip に入らなかった。
