#requires -Version 7.2
param([Parameter(Mandatory)][ValidatePattern('^[\w .-]+$')][string]$App,[string]$Scheme,[string]$Before,[string]$Compare)
$ErrorActionPreference='Stop'
if([bool]$Before -eq [bool]$Compare){throw '指定 Before 或 Compare'}
if($Scheme -and $Scheme -notmatch '^[a-zA-Z][a-zA-Z0-9+.-]*$'){throw '协议名不合法'}
function Digest($v){[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes((ConvertTo-Json -InputObject $v -Compress -Depth 6))))}
function Reg($p){if(Test-Path -LiteralPath $p){$k=Get-Item -LiteralPath $p;foreach($n in $k.GetValueNames()){"$n $(Digest $k.GetValue($n))"}}}
$checks=[ordered]@{
 Classes={Get-ChildItem HKCU:\Software\Classes -Name}
 Run={foreach($h in 'HKCU','HKLM'){Reg "${h}:\Software\Microsoft\Windows\CurrentVersion\Run"}}
 Uninstall={foreach($p in 'HKCU:\Software','HKLM:\Software','HKLM:\Software\WOW6432Node'){Get-ChildItem "$p\Microsoft\Windows\CurrentVersion\Uninstall" | ForEach-Object {"$($_.Name) $(Digest (Reg $_.PSPath))"}}}
 AppPaths={foreach($h in 'HKCU','HKLM'){Get-ChildItem "${h}:\Software\Microsoft\Windows\CurrentVersion\App Paths" | ForEach-Object {"$($_.Name) $(Digest (Reg $_.PSPath))"}}}
 Services={Get-CimInstance Win32_Service | ForEach-Object {"$($_.Name) $($_.StartMode) $(Digest $_.PathName)"}}
 Tasks={Get-ScheduledTask | ForEach-Object {"$($_.TaskPath)$($_.TaskName) $(Digest ($_.Actions|Select-Object Execute,Arguments))"}}
 Firewall={Get-NetFirewallRule|ForEach-Object {"$($_.Name) $($_.Enabled) $($_.Action)"}}
 Shortcuts={foreach($d in 'DesktopDirectory','CommonDesktopDirectory','StartMenu','CommonStartMenu'){Get-ChildItem -LiteralPath ([Environment]::GetFolderPath($d)) -File -Recurse -Force | Where-Object Extension -in '.lnk','.url' | ForEach-Object {"$($_.FullName) $((Get-FileHash -LiteralPath $_.FullName).Hash)"}}}
 Path={foreach($h in 'User','Machine'){"$h $(Digest ([Environment]::GetEnvironmentVariable('Path',$h)))"}}
 Data={foreach($d in $env:APPDATA,$env:LOCALAPPDATA){Get-ChildItem -LiteralPath $d -Directory -Force|Where-Object {$_.Name.Contains($App,[StringComparison]::OrdinalIgnoreCase)}|ForEach-Object FullName}}
}
if($Scheme){$checks.Protocol={$p="HKCU:\Software\Classes\$Scheme";if(Test-Path -LiteralPath $p){Reg $p;Get-ChildItem -LiteralPath $p -Recurse|ForEach-Object {"$($_.Name) $(Digest (Reg $_.PSPath))"}}}}
$state=@{App=$App;Scheme=$Scheme;Machine=$env:COMPUTERNAME;User=$env:USERNAME;Items=@{}}
if($Compare){$old=Get-Content -LiteralPath $Compare -Raw|ConvertFrom-Json -AsHashtable;foreach($k in 'App','Scheme','Machine','User'){if($old[$k] -ne $state[$k]){throw '基线不匹配'}}}
foreach($k in $checks.Keys){
 try{$state.Items[$k]=Digest @(& $checks[$k]|Sort-Object)}catch{Write-Warning "$k 未能完整检查";$state.Items[$k]=$null}
 if($Compare){$status=if(!$state.Items[$k] -or !$old.Items[$k]){'未知'}elseif($old.Items[$k] -eq $state.Items[$k]){'采样一致'}else{'有变化'};[pscustomobject]@{Check=$k;Status=$status}}
}
if($Before){if(Test-Path -LiteralPath $Before){throw '禁止覆盖基线'};$state|ConvertTo-Json|Set-Content -LiteralPath $Before}
