# Starts the dev server on the local network so the game opens on a phone.
# Uses the portable Node.js and git in D:\claude\tools when they aren't installed system-wide.
$tools = 'D:\claude\tools'
if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
  $env:PATH = "$tools\node-v26.14.0-win-x64;$tools\mingit\cmd;$env:PATH"
}
Set-Location $PSScriptRoot
npm run dev -- --host
