@echo off
cd /d "%~dp0"
if exist "default.project.json" (
    rojo build -o code-duel.rbxl
    if errorlevel 1 (
        echo Install Rojo or use the prebuilt Studio preview ZIP.
        pause
        exit /b 1
    )
)
if not exist "code-duel.rbxl" (
    echo Extract the full Studio preview ZIP before running this launcher.
    pause
    exit /b 1
)
where node.exe >nul 2>nul
if errorlevel 1 (
    echo Starting Studio without the judge. Quick Spar is available.
    start "" "%CD%\code-duel.rbxl"
    exit /b
)
if not exist "judge\node_modules\pyodide\package.json" (
    pushd judge
    call npm.cmd ci
    if errorlevel 1 echo Judge setup failed. Quick Spar is still available.
    popd
)
node launch-studio.mjs
if errorlevel 1 pause
