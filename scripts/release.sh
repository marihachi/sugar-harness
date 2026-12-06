#!/usr/bin/env bash
# リリースする。使い方: scripts/release.sh <バージョン>（例: scripts/release.sh 2.2）
# main の今のコミットに v<バージョン> のタグを作成して push する。
# push すると、ワークフロー（.github/workflows/release.yml）が zip を作成し、zip の中の sugar/meta.json にバージョンを書き込んでリリースする。
set -euo pipefail

fail() { echo "エラー: $*" >&2; exit 1; }

[ $# -eq 1 ] || fail "バージョンを 1 つ指定してください（例: scripts/release.sh 2.2）"
version="$1"
printf '%s\n' "$version" | grep -Eq '^[0-9]+\.[0-9]+$' || fail "バージョンの形が違います: $version（例: 2.2）"
tag="v$version"
edition="v${version%%.*}"

cd "$(git rev-parse --show-toplevel)"

# 確認する。満たさなければ、何も変更せずに止まる。
[ "$(git branch --show-current)" = main ] || fail "main ブランチで実行してください"
[ -z "$(git status --porcelain)" ] || fail "コミットしていない変更があります"
git fetch -q origin main --tags
[ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || fail "main が origin/main と一致していません"
if git rev-parse -q --verify "refs/tags/$tag" >/dev/null; then fail "タグ $tag はすでにあります"; fi
if [ -n "$(git ls-remote --tags origin "refs/tags/$tag")" ]; then fail "タグ $tag は origin にすでにあります"; fi

impl=$(ls -d "src/$edition"/implement-*/ 2>/dev/null | sort -V | tail -n 1 || true)
[ -n "$impl" ] && [ -d "${impl}sugar" ] || fail "src/$edition/ に implement-<番号>/sugar/ がありません"

# タグを作成する。
git tag "$tag"
echo "タグ $tag を作成しました（$(git rev-parse --short HEAD)）。"

# push する前に確認する。
printf '%s を push してリリースします。よいですか？ [y/N] ' "$tag"
read -r answer
if [ "$answer" != y ] && [ "$answer" != Y ]; then
  echo "push しませんでした。取り消すときは、次を実行してください。"
  echo "  git tag -d $tag"
  exit 0
fi
git push origin "$tag"
echo "push しました。ワークフローがリリースを作成します。"
