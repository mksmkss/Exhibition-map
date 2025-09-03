#!/bin/bash

# ブランチタイプのマッピング
declare -A branch_types=(
    [1]="feat"
    [2]="fix"
    [3]="docs"
    [4]="style"
    [5]="refactor"
    [6]="test"
    [7]="chore"
)

# アプリケーション名のマッピング
declare -A app_names=(
    [1]="db"
    [2]="ui"
    [3]="admin"
    [4]="coach"
    [5]="user"
    [6]="comp"
    [7]="other"
)

# ブランチタイプの説明を表示する関数
show_branch_types() {
    echo "ブランチの種類を選択してください..."
    echo "--------------------------------------------------"
    echo "1: feat       : 新機能の開発・追加"
    echo "2: fix        : バグ修正"
    echo "3: docs       : ドキュメントの変更"
    echo "4: style      : フォーマットやセミコロンの欠落など；コード変更なし"
    echo "5: refactor   : コードのリファクタリング"
    echo "6: test       : テストの追加や既存テストの修正"
    echo "7: chore      : 日常的なタスク、メンテナンス、依存関係"
    echo "--------------------------------------------------"
}

# アプリケーション名の説明を表示する関数
show_app_names() {
    echo "アプリケーション/パッケージ名を選択してください..."
    echo "--------------------------------------------------"
    echo "1: db        : データベース関連"
    echo "2: ui        : UI コンポーネント"
    echo "3: admin     : 管理者アプリ"
    echo "4: coach     : コーチアプリ"
    echo "5: user      : ユーザーアプリ"
    echo "6: comp      : 大会運営者アプリ"
    echo "7: other     : その他"
    echo "--------------------------------------------------"
}

# ブランチタイプの説明を表示
show_branch_types

# ユーザーにブランチタイプの数字を入力してもらう
read -p "番号: " branch_type_number

# 入力が有効かチェック
if [[ ! ${branch_types[$branch_type_number]} ]]; then
    echo "エラー: 無効な入力です。1から${#branch_types[@]}の数字を入力してください。"
    exit 1
fi

branch_type=${branch_types[$branch_type_number]}

# アプリケーション名の説明を表示
show_app_names

# ユーザーにアプリケーション名の数字を入力してもらう
read -p "番号: " app_name_number

# 入力が有効かチェック
if [[ ! ${app_names[$app_name_number]} ]]; then
    echo "エラー: 無効な入力です。1から${#app_names[@]}の数字を入力してください。"
    exit 1
fi

app_name=${app_names[$app_name_number]}

# ユニークなブランチ一覧を取得する関数
get_unique_branches() {
    # ローカルブランチを取得
    local_branches=$(git branch 2>/dev/null | sed 's/^[* ] //')

    # リモートブランチを取得し、'origin/' を削除
    remote_branches=$(git branch -r 2>/dev/null | sed 's/^[* ] //' | sed 's/^origin\///' | grep -v "HEAD")

    # ローカルとリモートのブランチを結合し、ソートしてユニークにする
    {
        echo "$local_branches"
        echo "$remote_branches"
    } | grep -v "^$" | sort -u
}

# ユニークなブランチ一覧を取得
all_branches=$(get_unique_branches)

# 最新のブランチ番号を見つける関数（選択したブランチタイプとアプリ名でフィルタリング）
find_last_index() {
    local base_number=$(($branch_type_number * 100))
    local max_number=$(($base_number + 99))
    local last_index=$(($base_number - 1))

    echo "デバッグ: ブランチタイプ='$branch_type', アプリ名='$app_name', 範囲=${base_number}-${max_number}" >&2

    # 選択されたブランチタイプとアプリ名に基づいて期待されるパターンを決定
    local expected_patterns=()

    if [ "$app_name" = "db" ] || [ "$app_name" = "ui" ]; then
        expected_patterns+=("^packages/$app_name/$branch_type-([0-9]+)-")
    elif [ "$app_name" = "admin" ] || [ "$app_name" = "coach" ] || [ "$app_name" = "user" ] || [ "$app_name" = "comp" ]; then
        expected_patterns+=("^apps/$app_name/$branch_type-([0-9]+)-")
    else
        # その他のケース
        expected_patterns+=("^other/$branch_type-([0-9]+)-")
        # 既存の古い形式も念のため対応
        expected_patterns+=("^$branch_type-([0-9]+)-")
    fi

    echo "デバッグ: 期待されるパターン: ${expected_patterns[*]}" >&2

    # 各ブランチをチェック
    while IFS= read -r branch; do
        [[ -z "$branch" ]] && continue

        local matched=false
        local branch_number=""

        # 各パターンでマッチングを試行
        for pattern in "${expected_patterns[@]}"; do
            if [[ $branch =~ $pattern ]]; then
                branch_number=${BASH_REMATCH[1]}
                echo "デバッグ: ブランチ='$branch' がパターン='$pattern' にマッチ - 番号=$branch_number" >&2
                matched=true
                break
            fi
        done

        # マッチしなかった場合はスキップ
        if [ "$matched" = false ]; then
            continue
        fi

        # 番号が範囲内で、現在の最大値より大きい場合更新
        if (( branch_number >= base_number && branch_number <= max_number && branch_number > last_index )); then
            last_index=$branch_number
            echo "デバッグ: 最大番号更新 - $last_index" >&2
        fi
    done <<< "$all_branches"

    echo $last_index
}

# 最新のブランチ番号を取得
last_index=$(find_last_index)
issue_id=$((last_index + 1))

# 選択されたタイプとアプリのブランチを表示
echo -e "\n${branch_type} (${app_name}) ブランチ一覧:"
found_branches=false

# 選択されたブランチタイプとアプリ名に基づいて期待されるパターンを決定
declare -a display_patterns=()

if [ "$app_name" = "db" ] || [ "$app_name" = "ui" ]; then
    display_patterns+=("^packages/$app_name/$branch_type-[0-9]+-")
elif [ "$app_name" = "admin" ] || [ "$app_name" = "coach" ] || [ "$app_name" = "user" ] || [ "$app_name" = "comp" ]; then
    display_patterns+=("^apps/$app_name/$branch_type-[0-9]+-")
else
    # その他のケース
    display_patterns+=("^other/$branch_type-[0-9]+-")
    # 既存の古い形式も念のため表示
    display_patterns+=("^$branch_type-[0-9]+-")
fi

while IFS= read -r branch; do
    [[ -z "$branch" ]] && continue

    # 各パターンでマッチング
    for pattern in "${display_patterns[@]}"; do
        if [[ $branch =~ $pattern ]]; then
            echo "  $branch"
            found_branches=true
            break
        fi
    done
done <<< "$all_branches"

if [ "$found_branches" = false ]; then
    echo "  該当するブランチが見つかりませんでした。"
fi

echo -e "\n新しいブランチ番号: $issue_id"
read -p "機能名 (ex; create-home-page): " feature_name

# 入力チェック
if [[ -z "$feature_name" ]]; then
    echo "エラー: 機能名を入力してください。"
    exit 1
fi

# 機能名のハイフンをスラッシュに変換する関数は削除し、そのまま使用

# ベースブランチのデフォルト値を設定
default_base="dev"

read -p "ベースブランチ名 [デフォルト: $default_base]: " base_branch
base_branch=${base_branch:-$default_base}

# 最終的なブランチ名を構築（旧形式のハイフン区切りを維持）
if [ "$app_name" = "db" ] || [ "$app_name" = "ui" ]; then
    # packages/db/feat-100-feature-name または packages/ui/feat-100-feature-name
    full_branch_name="packages/$app_name/$branch_type-$issue_id-$feature_name"
elif [ "$app_name" = "admin" ] || [ "$app_name" = "coach" ] || [ "$app_name" = "user" ] || [ "$app_name" = "comp" ]; then
    # apps/admin/feat-100-feature-name, apps/coach/feat-100-feature-name, apps/user/feat-100-feature-name
    full_branch_name="apps/$app_name/$branch_type-$issue_id-$feature_name"
else
    # その他のケース
    full_branch_name="other/$branch_type-$issue_id-$feature_name"
fi

echo ""
echo "------------------------------"
echo "ブランチ名: ${full_branch_name}"
echo "ベースブランチ: ${base_branch}"
echo "------------------------------"
echo ""

# ベースブランチの存在確認
git rev-parse --verify "$base_branch" &>/dev/null
if [ $? -ne 0 ]; then
    # リモートブランチも確認
    git rev-parse --verify "origin/$base_branch" &>/dev/null
    if [ $? -eq 0 ]; then
        echo "情報: リモートブランチ 'origin/$base_branch' からチェックアウトします。"
        base_branch="origin/$base_branch"
    else
        echo "警告: 指定されたベースブランチ '$base_branch' が存在しません。"
        read -p "続行しますか？ (y/n): " confirm
        if [ "$confirm" != "y" ] && [ "$confirm" != "Y" ]; then
            echo "ブランチ作成を中止しました。"
            exit 1
        fi
    fi
fi

# ブランチ作成の確認
read -p "このブランチを作成しますか？ (y/n) [デフォルト: y]: " create_confirm
create_confirm=${create_confirm:-y}
if [ "$create_confirm" != "y" ] && [ "$create_confirm" != "Y" ]; then
    echo "ブランチ作成を中止しました。"
    exit 0
fi

# ブランチを作成
echo "🔄 ブランチを作成中..."
git checkout -b ${full_branch_name} ${base_branch}

if [ $? -eq 0 ]; then
    echo "✅ ローカルブランチを作成しました!"

    # GitHubにプッシュするかを確認
    echo ""
    read -p "🚀 GitHubにブランチをプッシュしますか？ (y/n) [デフォルト: y]: " push_confirm
    push_confirm=${push_confirm:-y}

    if [ "$push_confirm" = "y" ] || [ "$push_confirm" = "Y" ]; then
        echo ""
        echo "🔄 GitHubにブランチをプッシュ中..."

        # リモートリポジトリの存在確認
        git remote get-url origin &>/dev/null
        if [ $? -ne 0 ]; then
            echo "⚠️ 警告: originリモートが設定されていません"
            echo "   リモートリポジトリを追加してから手動でプッシュしてください"
            echo "   例: git remote add origin https://github.com/username/repository.git"
        else
            # ブランチをプッシュ（上流ブランチとして設定）
            git push -u origin ${full_branch_name}

            if [ $? -eq 0 ]; then
                echo "✅ GitHubにブランチを正常にプッシュしました!"

                # GitHub URLを表示（可能であれば）
                remote_url=$(git remote get-url origin 2>/dev/null)
                if [[ $remote_url =~ github\.com[:/]([^/]+)/([^/]+)(\.git)?$ ]]; then
                    repo_owner=${BASH_REMATCH[1]}
                    repo_name=${BASH_REMATCH[2]%.git}

                    echo ""
                    echo "🔗 GitHub上のブランチ:"
                    echo "   https://github.com/${repo_owner}/${repo_name}/tree/${full_branch_name}"
                    echo ""
                    echo "📋 プルリクエスト作成:"
                    echo "   https://github.com/${repo_owner}/${repo_name}/compare/${base_branch}...${full_branch_name}"
                fi
            else
                echo "❌ GitHubへのプッシュに失敗しました"
                echo "   以下のコマンドで手動でプッシュできます:"
                echo "   git push -u origin ${full_branch_name}"
            fi
        fi
    else
        echo "⏭️ GitHubへのプッシュをスキップしました"
        echo ""
        echo "🚀 後でプッシュする場合:"
        echo "   git push -u origin ${full_branch_name}"
    fi

    echo ""
    echo "📝 コミット例:"
    if [ "$branch_type" = "feat" ]; then
        echo "   git commit -m \"feat: $feature_name の実装\""
    else
        echo "   git commit -m \"$branch_type: $feature_name の実装\""
    fi
    echo ""
    echo "🎉 ブランチ作成が完了しました!"
else
    echo "❌ ブランチの作成に失敗しました"
    exit 1
fi