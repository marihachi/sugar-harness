#!/bin/sh
# sugar の導入スクリプト。
# 詳細設計: design/sugar/detail-design/installer.md
#
# 使い方:
#   sh install.sh install   <作業フォルダ>   導入する（もう一度動かすと更新）
#   sh install.sh uninstall <作業フォルダ>   外す

set -eu

die() {
  echo "エラー: $*" >&2
  exit 1
}

usage() {
  sed -n '5,7p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 1
}

script_dir=$(cd "$(dirname "$0")" && pwd)

[ $# -eq 2 ] || usage
cmd=$1
target=$2

case "$cmd" in
  install | uninstall) ;;
  *) usage ;;
esac

[ -d "$target" ] || die "フォルダがありません: $target"
top=$(git -C "$target" rev-parse --show-toplevel 2>/dev/null) ||
  die "git の作業フォルダではありません: $target"

# sugar が置く場所に、git で管理されているファイルがあれば止める。
tracked=$(git -C "$top" ls-files -- .sugar .sugar.local '.claude/skills/sugar-*' '.agents/skills/sugar-*')
if [ -n "$tracked" ]; then
  echo "$tracked" >&2
  die "sugar が使う場所に、git で管理されているファイルがあります。何もせずに止めます。"
fi

# 前に置いたものを消す。.sugar.local/ は開発者のものなので消さない。
remove_placed() {
  rm -rf "$top/.sugar"
  for d in "$top"/.claude/skills/sugar-* "$top"/.agents/skills/sugar-*; do
    [ -e "$d" ] && rm -rf "$d"
  done
  # 導入スクリプトが作って空になったフォルダは片づける。中身があれば残る。
  for d in "$top/.claude/skills" "$top/.claude" "$top/.agents/skills" "$top/.agents"; do
    [ -d "$d" ] && rmdir "$d" 2>/dev/null || true
  done
}

place() {
  mkdir -p "$top/.sugar"
  cp "$script_dir/direction.md" "$top/.sugar/direction.md"

  if [ -d "$script_dir/skills" ]; then
    for s in "$script_dir"/skills/sugar-*; do
      [ -d "$s" ] || continue
      for dest in .claude/skills .agents/skills; do
        mkdir -p "$top/$dest"
        cp -R "$s" "$top/$dest/"
      done
    done
  fi

  harness=$(git -C "$script_dir" rev-parse --show-toplevel 2>/dev/null) || harness=
  commit=不明
  uncommitted=不明
  if [ -n "$harness" ]; then
    commit=$(git -C "$harness" rev-parse HEAD 2>/dev/null) || commit=不明
    if [ -n "$(git -C "$harness" status --porcelain -- "$script_dir")" ]; then
      uncommitted=あり
    else
      uncommitted=なし
    fi
  fi
  cat >"$top/.sugar/source" <<EOF
コミット: $commit
コミットしていない変更: $uncommitted
置いた日時: $(date '+%Y-%m-%d %H:%M:%S')
EOF
}

# ソースのリポジトリに、案内と除外が書かれているかを確かめて知らせる。書き換えはしない。
check_project_rules() {
  missing=
  if ! { [ -f "$top/AGENTS.md" ] && grep -q '\.sugar/direction\.md' "$top/AGENTS.md"; }; then
    missing="AGENTS.md のハーネスの案内"
  fi
  for p in .sugar/x .sugar.local/x .claude/skills/sugar-x/SKILL.md .agents/skills/sugar-x/SKILL.md; do
    if ! git -C "$top" check-ignore -q --no-index "$p"; then
      missing="${missing:+$missing、}.gitignore の sugar の除外"
      break
    fi
  done
  if [ -n "$missing" ]; then
    echo "注意: 次がありません: $missing"
    echo "      $script_dir/project-rules.md のひな形を見て書き、ソースのリポジトリにコミットしてください。"
  fi
}

case "$cmd" in
  install)
    remove_placed
    place
    echo "sugar を置きました: $top"
    check_project_rules
    echo "作業中の会話があれば、エージェントは $top/AGENTS.md を読み直してください（開発者は、エージェントに読み直させるか、新しい会話を始めてください）。"
    ;;
  uninstall)
    remove_placed
    echo "sugar を外しました: $top"
    if [ -d "$top/.sugar.local" ]; then
      echo "注意: 開発者ごとのルール .sugar.local/ は残しました。"
    fi
    ;;
esac
