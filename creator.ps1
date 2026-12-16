param([ValidateSet("web-desktop","wechatgame")][string]$Target="web-desktop",[string]$Editor="F:\AI\CocosCreator\3.8.8\CocosCreator.exe")
$ErrorActionPreference="Stop"
Set-Location $PSScriptRoot
New-Item -ItemType Directory -Path temp -Force | Out-Null
node pack.mjs
if($LASTEXITCODE -ne 0){ throw "Packing failed" }
node atlas.mjs
if($LASTEXITCODE -ne 0){ throw "Atlas failed" }
$scene='dc6744e6-74ea-47a5-a05a-471844a59a3c'
$log="$pwd/temp/$Target.log"
$errlog="$pwd/temp/$Target.err"
$proc=Start-Process -FilePath $Editor -ArgumentList "--project `"$pwd`" --build `"platform=$Target;startScene=$scene`"" -WindowStyle Hidden -PassThru -Wait -RedirectStandardOutput $log -RedirectStandardError $errlog
if($proc.ExitCode -notin @(0,36) -or !(Select-String -Path $log -SimpleMatch "build Task ($Target) Finished" -Quiet)){ throw "Creator exit $($proc.ExitCode). Inspect $log and $errlog" }
$to="build/$Target/ink"
New-Item -ItemType Directory -Path $to -Force | Out-Null
if($Target -eq 'wechatgame'){Copy-Item 'temp/mobile/*.webp' $to -Force; node wx-shell.mjs}
else{Copy-Item 'public/ink/*' $to -Force; node web-shell.mjs}
if ($LASTEXITCODE -ne 0) {throw 'Post-build failed'}
Write-Output "Built $Target"
