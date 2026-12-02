# Godot helper for Lucid. Uses the portable Godot 4.7.2 in D:\claude\tools.
#   .\godot.ps1 editor        open the project in the Godot editor
#   .\godot.ps1 run           run the game
#   .\godot.ps1 import        import assets / rebuild the class cache (headless)
#   .\godot.ps1 test          run all GUT tests headless (exit code 0 = all passed)
#   .\godot.ps1 export-web    single-threaded web build into build\web
#   .\godot.ps1 serve         serve build\web on the local network (for a phone on the same Wi-Fi)
param(
  [Parameter(Position = 0)][string]$Command = 'editor',
  [Parameter(ValueFromRemainingArguments = $true)][string[]]$Rest
)
# Godot logs to stderr; don't let Windows PowerShell treat that as a terminating error.
$ErrorActionPreference = 'Continue'
$GodotDir = 'D:\claude\tools\godot-4.7.2'
$Gui = Join-Path $GodotDir 'Godot_v4.7.2-stable_win64.exe'
$Con = Join-Path $GodotDir 'Godot_v4.7.2-stable_win64_console.exe'
$Root = $PSScriptRoot
if (-not $Rest) { $Rest = @() }

function Invoke-Import {
  & $Con --headless --path $Root --import
}

switch ($Command) {
  'editor' { & $Gui --path $Root -e @Rest }
  'run' { & $Gui --path $Root @Rest }
  'import' { Invoke-Import; exit $LASTEXITCODE }
  'test' {
    Invoke-Import | Out-Null
    $log = & $Con --headless --path $Root -s addons/gut/gut_cmdln.gd -gconfig=res://.gutconfig.json @Rest 2>&1 | ForEach-Object { "$_" }
    $code = $LASTEXITCODE
    $log
    # GUT only warns when a test script fails to parse, and skips it. Treat that as a failure.
    $broken = $log | Select-String -Pattern 'SCRIPT ERROR|Parse Error|Ignoring script'
    if ($broken) { Write-Host "`nFAILED: script errors (a test file may have been skipped):" -ForegroundColor Red; $broken | ForEach-Object { Write-Host "  $_" -ForegroundColor Red }; exit 1 }
    exit $code
  }
  'export-web' {
    $out = Join-Path $Root 'build\web'
    New-Item -ItemType Directory -Force $out | Out-Null
    New-Item -ItemType File -Force (Join-Path $Root 'build\.gdignore') | Out-Null
    Invoke-Import | Out-Null
    & $Con --headless --path $Root --export-release 'Web' (Join-Path $out 'index.html')
    exit $LASTEXITCODE
  }
  'serve' {
    if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
      $env:PATH = "D:\claude\tools\node-v26.14.0-win-x64;$env:PATH"
    }
    Set-Location $Root
    npx vite serve build/web --host --port 8060
  }
  default { Write-Error "Unknown command '$Command'. Use editor, run, import, test, export-web or serve." }
}
