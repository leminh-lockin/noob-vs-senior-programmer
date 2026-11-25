@echo off
cd /d "%~dp0"
where node.exe >nul 2>nul
if errorlevel 1 (
    echo Install Node.js 20 or newer to use the Python judge.
    pause
    exit /b 1
)
if not exist "judge\node_modules\pyodide\package.json" (
    pushd judge
    call npm.cmd ci
    if errorlevel 1 (
        popd
        pause
        exit /b 1
    )
    popd
)
if not exist "code-duel.rbxl" (
    rojo build -o code-duel.rbxl
    if errorlevel 1 (
        echo Install Rojo or use the prebuilt Studio preview ZIP.
        pause
        exit /b 1
    )
)
node launch-studio.mjs
if errorlevel 1 pause
