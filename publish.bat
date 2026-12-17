@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

cd /d "%~dp0"

echo ==================================================
echo   PP-Recipes: публикация рецептов на сайт
echo ==================================================
echo.

set "FOUND_JSON=0"
set "ADDED_NAMES="

for %%F in (*.json) do (
    if /I not "%%F"=="package.json" if /I not "%%F"=="package-lock.json" (
        set "FOUND_JSON=1"
        echo [1/4] Добавляю рецепт из файла: %%F
        node scripts/add-recipe.mjs "%%F"
        if errorlevel 1 (
            echo.
            echo [ОШИБКА] Скрипт add-recipe.mjs завершился с ошибкой на файле %%F!
            pause
            exit /b 1
        )
        del /f /q "%%F"
        if "!ADDED_NAMES!"=="" (
            set "ADDED_NAMES=%%~nF"
        ) else (
            set "ADDED_NAMES=!ADDED_NAMES!, %%~nF"
        )
    )
)

if "!FOUND_JSON!"=="0" (
    echo [1/4] Новых JSON-файлов рецептов в корне нет — обновляю картинки и сборку.
)

echo.
echo [2/4] Оптимизирую изображения (WebP)...
python scripts/optimize-images.py
if errorlevel 1 (
    echo.
    echo [ОШИБКА] Ошибка при выполнении optimize-images.py!
    pause
    exit /b 1
)

echo.
echo [3/4] Синхронизирую HTML-страницы...
node scripts/build.mjs --sync-html
if errorlevel 1 (
    echo.
    echo [ОШИБКА] Ошибка при выполнении build.mjs!
    pause
    exit /b 1
)

echo.
echo [4/4] Отправляю изменения на GitHub...
git add .

set "HAS_CHANGES="
for /f "delims=" %%S in ('git status --porcelain') do set "HAS_CHANGES=1"

if defined HAS_CHANGES (
    if "!ADDED_NAMES!"=="" (
        set "COMMIT_MSG=Обновление рецептов и изображений сайта"
    ) else (
        set "COMMIT_MSG=Добавлен/обновлён рецепт: !ADDED_NAMES!"
    )
    git commit -m "!COMMIT_MSG!"
    if errorlevel 1 (
        echo.
        echo [ОШИБКА] Не удалось создать коммит!
        pause
        exit /b 1
    )
) else (
    echo Новых локальных изменений для коммита нет, проверяю отправку на GitHub...
)

git push
if errorlevel 1 (
    echo.
    echo [ОШИБКА] Не удалось выполнить git push! Проверьте авторизацию GitHub.
    pause
    exit /b 1
)

echo.
echo ==================================================
echo   ГОТОВО! Сайт обновится через 40-60 секунд.
echo ==================================================
pause
