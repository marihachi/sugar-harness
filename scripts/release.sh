#!/usr/bin/env bash
# リリースする。
#
# 使い方: scripts/release.sh <バージョン>（例: scripts/release.sh 2.3）
#
# 1. 確認する。満たさなければ、何も変更せずに止まる。
# 2. main の今のコミットから、その版の実装の sugar/ と README.md、LICENSE を取り出して zip を作成する。
#    zip の中の sugar/meta.json にだけバージョンを書き込む。リポジトリの meta.json は仮の値（dev）のまま。
# 3. 確認の後に、GitHub にリリースを作成して zip を付ける。タグ v<バージョン> も、このとき GitHub が作成する。
#
# 要るもの: git、gh（ログイン済み）、python（zip の作成に使う）
set -euo pipefail

fail() { echo "エラー: $*" >&2; exit 1; }

# ---- 引数 ----

[ $# -eq 1 ] || fail "バージョンを 1 つ指定してください（例: scripts/release.sh 2.3）"
version="$1"
printf '%s\n' "$version" | grep -Eq '^[0-9]+\.[0-9]+$' || fail "バージョンの形が違います: $version（例: 2.3）"
tag="v$version"                # 例: v2.3
edition="v${version%%.*}"      # 版。例: v2

cd "$(git rev-parse --show-toplevel)"

# ---- 1. 確認する ----

# python は、python3 があればそれを使う（Linux や mac では python3 しかないことが多い）。
if command -v python3 >/dev/null; then python=python3
elif command -v python >/dev/null; then python=python
else fail "python が見つかりません"
fi
command -v gh >/dev/null || fail "gh が見つかりません"
gh auth status >/dev/null 2>&1 || fail "gh にログインしていません（gh auth login）"

[ "$(git branch --show-current)" = main ] || fail "main ブランチで実行してください"
[ -z "$(git status --porcelain)" ] || fail "コミットしていない変更があります"
git fetch -q origin main --tags
[ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || fail "main が origin/main と一致していません"
commit="$(git rev-parse HEAD)"

if git rev-parse -q --verify "refs/tags/$tag" >/dev/null; then fail "タグ $tag はすでにあります"; fi
if [ -n "$(git ls-remote --tags origin "refs/tags/$tag")" ]; then fail "タグ $tag は origin にすでにあります"; fi

# 実装は、src/<版>/ の中で番号がいちばん大きい implement-<番号>/ を使う。
impl=$(ls -d "src/$edition"/implement-*/ 2>/dev/null | sort -V | tail -n 1 || true)
impl="${impl%/}"               # 例: src/v2/implement-1
[ -n "$impl" ] && [ -d "$impl/sugar" ] || fail "src/$edition/ に implement-<番号>/sugar/ がありません"

# ---- 2. zip を作成する ----

# 作業用のフォルダで組み立て、終わったら削除する。
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir "$work/pack"

# 作業フォルダのファイルではなく、コミットの中身を取り出す。
# .gitignore で除外したファイルなどが紛れ込まず、タグのコミットと zip の中身が一致する。
git archive "$commit:$impl" sugar | tar -x -C "$work/pack"
git archive "$commit" README.md LICENSE | tar -x -C "$work/pack"

# zip の中の meta.json にだけ、バージョンを書き込む。
meta="$work/pack/sugar/meta.json"
# （sed -i は mac と書き方が違うので、別のファイルに書いてから置き換える。）
sed "s/\"version\": \"dev\"/\"version\": \"$version\"/" "$meta" > "$meta.new"
mv "$meta.new" "$meta"
grep -q "\"version\": \"$version\"" "$meta" || fail "meta.json にバージョンを書き込めませんでした（\"version\": \"dev\" の行がありません）"

zip_name="sugar-$tag.zip"
(cd "$work/pack" && "$python" -m zipfile -c "../$zip_name" sugar README.md LICENSE)
zip_path="$work/$zip_name"

echo "コミット: $(git rev-parse --short "$commit")"
echo "実装: $impl"
echo "$zip_name の中身:"
"$python" -m zipfile -l "$zip_path"

# ---- 3. リリースを作成する ----

printf '%s のリリースを作成して公開します。よいですか？ [y/N] ' "$tag"
read -r answer
if [ "$answer" != y ] && [ "$answer" != Y ]; then
  echo "何も公開しませんでした。"
  exit 0
fi

# --target を付けると、GitHub がそのコミットにタグを作成してから、リリースを作成する。
# タグとリリースが 1 回の操作で作成されるので、タグだけが残る、といった半端な状態にならない。
gh release create "$tag" "$zip_path" --target "$commit" --title "$tag" --generate-notes \n  || fail "リリースの作成に失敗しました。GitHub の Releases とタグを確認してください"
git fetch -q origin tag "$tag"
echo "リリース $tag を作成しました。"
