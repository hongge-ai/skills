#requires -Version 7.2
param([Parameter(Mandatory)][string]$Parent,[Parameter(Mandatory)][ValidatePattern('^[a-zA-Z0-9一-龥][a-zA-Z0-9一-龥_-]*$')][string]$Name,[string]$Stage,[string]$Entry,[switch]$Upgrade,[switch]$Verified,[string]$Rollback)
$ErrorActionPreference='Stop'
$base=(Get-Item -LiteralPath $Parent).FullName
$dest=Join-Path $base $Name
function CheckDir($p){$d=Get-Item -LiteralPath $p -Force;if(!$d.PSIsContainer -or ($d.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw "拒绝链接或非目录：$p"};$d}
function CheckTree($p){
 $null=CheckDir $p
 foreach($i in Get-ChildItem -LiteralPath $p -Force -Recurse){if($i.Attributes -band [IO.FileAttributes]::ReparsePoint){throw '拒绝链接'};if($i.Name -like 'code$*'){throw '存在未解析 Inno 名称'}}
}
function Manifest($dir){Get-Content -LiteralPath (Join-Path $dir '.green.json') -Raw | ConvertFrom-Json}
$null=CheckDir $base
$exists=Test-Path -LiteralPath $dest
if($exists){
 if(!$Upgrade -and !$Rollback){throw '目标已存在，拒绝覆盖'}
 $null=CheckDir $dest
 if((Manifest $dest).Name -ne $Name){throw '目标非本工具管理'}
}
if($Rollback){
 if($Rollback -notmatch '^\.backup-[a-f0-9]{32}$'){throw '只接受备份目录名'}
 $src=Join-Path $base $Rollback;CheckTree $src
 $m=Manifest $src;if($m.Name -ne $Name){throw '备份不匹配'};$Entry=$m.Entry
}else{
 if(!$Verified -or !$Entry){throw '先验证应用目录与入口，再显式指定 -Verified'}
 $d=CheckDir $Stage
 if($d.Parent.FullName -ne $base -or $d.Name -notmatch '^\.green-[a-f0-9]{32}$'){throw '暂存必须在目标父目录中'}
 $m=Get-Content -LiteralPath (Join-Path $d.FullName source.json) -Raw | ConvertFrom-Json
 $src=Join-Path $d.FullName tree
 if($src -ne $m.Tree){throw '普通 NSIS 需人工核对，禁止直接发布外壳'}
 CheckTree $src
}
if(!$Entry -or [IO.Path]::IsPathRooted($Entry) -or $Entry -match '[:]|(^|[\\/])\.\.([\\/]|$)' -or $Entry -notmatch '\.exe$'){throw '入口必须是包内相对 exe 路径'}
$exe=Get-Item -LiteralPath (Join-Path $src $Entry)
if($exe.PSIsContainer -or !$exe.Length){throw '无有效入口'}
if(!$Rollback){
 $record=@{Name=$Name;Entry=$Entry;Version=$exe.VersionInfo.FileVersion;Package=$m;Time=[datetime]::UtcNow;EntrySHA256=(Get-FileHash -LiteralPath $exe.FullName).Hash}
 $file=Join-Path $src '.green.json';if(Test-Path -LiteralPath $file){throw '清单冲突，重新暂存'}
 $record|ConvertTo-Json -Depth 5|Set-Content -LiteralPath $file
}
$backup=Join-Path $base ('.backup-'+[guid]::NewGuid().ToString('N'))
if($exists){Write-Host "备份：$backup";[IO.Directory]::Move($dest,$backup)}
try{[IO.Directory]::Move($src,$dest)}catch{if($exists -and !(Test-Path -LiteralPath $dest)){[IO.Directory]::Move($backup,$dest)};throw}
[pscustomobject]@{Destination=$dest;Backup=if($exists){Split-Path $backup -Leaf}}
