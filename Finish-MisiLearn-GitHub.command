#!/bin/bash
set -euo pipefail
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
cd "$(dirname "$0")"
ARCHIVE="$PWD/MisiLearn-Teacher-Trainchinese.zip"
OWNER=isslassm9-star
REPO=misilearn-trainchinese
URL="https://$OWNER.github.io/$REPO/"
[[ -f "$ARCHIVE" ]] || { echo 'Положи ZIP Teacher Edition рядом с этим файлом.'; exit 1; }
command -v gh >/dev/null || { echo 'Нужен GitHub CLI: https://cli.github.com/ (или brew install gh)'; exit 1; }
command -v git >/dev/null || { echo 'Установи Git: xcode-select --install'; exit 1; }
gh auth status --hostname github.com >/dev/null 2>&1 || gh auth login --hostname github.com --git-protocol https --web
[[ "$(gh api user --jq .login)" == "$OWNER" ]] || { echo 'Открыт другой GitHub аккаунт. Остановлено.'; exit 1; }
read -r -p 'Репозиторий публичный. Есть разрешение на публикацию учебников и аудио? (yes/no): ' ANSWER
[[ "$ANSWER" == yes ]] || { echo 'Публикация отменена.'; exit 0; }
gh auth setup-git --hostname github.com
WORK=$(mktemp -d "${TMPDIR:-/tmp}/misilearn-github.XXXXXX")
trap 'echo "Рабочая папка: $WORK"' EXIT
mkdir "$WORK/source"
unzip -q "$ARCHIVE" -d "$WORK/source"
for f in index.html css/style.css kondrashevsky/index.html kondrashevsky/dictionary.js; do [[ -f "$WORK/source/$f" ]] || { echo "В архиве отсутствует $f"; exit 1; }; done
[[ ! -d "$WORK/source/kondrashevsky/dict-data" ]] || { echo 'Обнаружена база БКРС. Остановлено.'; exit 1; }
git clone --branch main --single-branch "https://github.com/$OWNER/$REPO.git" "$WORK/repo"
cd "$WORK/repo"
# Overlay files without deleting existing repository files or history.
rsync -a --exclude=.git "$WORK/source/" ./
touch .nojekyll
git add --all
if ! git diff --cached --quiet; then
 git -c user.name="$OWNER" -c user.email="339747001+$OWNER@users.noreply.github.com" commit -m 'Upload complete MisiLearn Trainchinese teacher edition'
 git push origin main
fi
for f in index.html css/style.css kondrashevsky/index.html kondrashevsky/dictionary.js; do gh api "repos/$OWNER/$REPO/contents/$f?ref=main" --jq .path; done
echo 'Все ключевые файлы найдены на GitHub.'
if gh api "repos/$OWNER/$REPO/pages" --jq '{status,html_url,source}' ; then
 echo "Адрес: $URL"
else
 echo "Проверь Settings → Pages: https://github.com/$OWNER/$REPO/settings/pages"
fi
echo "Проверь публикацию в Actions: https://github.com/$OWNER/$REPO/actions"
echo 'Отправляй ссылку только после успешного открытия уроков и словаря.'
