#!/usr/bin/env bash
# リリースする。
#
# 使い方: scripts/release.sh <バージョン>（例: scripts/release.sh 2.3）
#
# 1. 確認する。満たさなければ、何も変更せずに止まる。
# 2. main の今のコミットから、その版の実装の sugar/ と、その版の README（docs/<版>/README.md）、LICENSE を
#    取り出して zip を作成する。zip の中の sugar/meta.json にだけバージョンを書き込む。
#    リポジトリの meta.json は仮の値（dev）のまま。
# 3. 確認の後に、GitHub にリリースを作成して zip を付ける。タグ v<バージョン> も、このとき GitHub が作成する。
#    現行の版（ルートの README.md の「現行の版」）のリリースにだけ「Latest」を付ける。
#    リリースノートは、同じ版の前のタグからの差分にする。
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

# 版の README は docs/<版>/README.md。zip には README.md として入れる。
readme="docs/$edition/README.md"
git cat-file -e "$commit:$readme" 2>/dev/null || fail "$readme がありません"

# 現行の版は、ルートの README.md の「現行の版」にある「- 版: `v2`」の行から読む。
current=$(git show "$commit:README.md" | sed -n 's/^- 版: `\(v[0-9][0-9]*\)`.*/\1/p' | head -n 1)
[ -n "$current" ] || fail "README.md の「現行の版」から版を読み取れません"
if [ "$edition" = "$current" ]; then
  latest_flag="--latest"          # 現行の版: Latest を付ける
else
  latest_flag="--latest=false"    # 古い版: Latest を付けない
fi

# リリースノートの起点は、同じ版の前のタグ（例: v2.4 なら v2.3）。なければ指定しない。
prev_tag=$(git tag -l "$edition.*" | grep -E "^$edition\.[0-9]+$" | sort -V | tail -n 1 || true)
notes_args=()
if [ -n "$prev_tag" ]; then notes_args=(--notes-start-tag "$prev_tag"); fi

# ---- 2. zip を作成する ----

# 作業用のフォルダで組み立て、終わったら削除する。
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir "$work/pack"

# 作業フォルダのファイルではなく、コミットの中身を取り出す。
# .gitignore で除外したファイルなどが紛れ込まず、タグのコミットと zip の中身が一致する。
git archive "$commit:$impl" sugar | tar -x -C "$work/pack"
git archive "$commit" "$readme" LICENSE | tar -x -C "$work/pack"
mv "$work/pack/$readme" "$work/pack/README.md"
rm -r "$work/pack/docs"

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
echo "README: $readme"
if [ "$edition" = "$current" ]; then
  echo "Latest: 付ける（現行の版 $current）"
else
  echo "Latest: 付けない（現行の版は $current）"
fi
echo "リリースノートの起点: ${prev_tag:-（同じ版の前のタグがないので指定しない）}"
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
gh release create "$tag" "$zip_path" --target "$commit" --title "$tag" --generate-notes \
  "$latest_flag" ${notes_args[@]+"${notes_args[@]}"} \
  || fail "リリースの作成に失敗しました。GitHub の Releases とタグを確認してください"
git fetch -q origin tag "$tag"
echo "リリース $tag を作成しました。"
