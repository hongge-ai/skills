#requires -Version 7.2
param([Parameter(Mandatory)][string[]]$Path,[string]$StageParent,[string]$Tool,[string]$ToolSHA256,[string]$Payload)
$ErrorActionPreference='Stop'
if($StageParent -and $Path.Count -ne 1){throw '一次只暂存一个包'}
function RunTool([string[]]$argv){
 & $Tool @argv | Out-Null
 if($LASTEXITCODE -ne 0){throw "解包器退出码 $LASTEXITCODE；保留现场，不发布"}
}
foreach($p in $Path){
 $f=Get-Item -LiteralPath $p
 $stream=$f.OpenRead(); try{$buf=[byte[]]::new([int][math]::Min(4MB,$stream.Length));$n=$stream.Read($buf,0,$buf.Length)}finally{$stream.Dispose()}
 $text=[Text.Encoding]::Latin1.GetString($buf,0,$n)
 $kind=switch -Regex ($text.Substring(0,[math]::Min(6,$n))){
 '^PK' {if($f.Extension -match '^\.(appx|msix)(bundle)?$'){'MSIX'}else{'ZIP'};break}
 '^MZ' {if($text.Contains('NullsoftInst')){'NSIS'}elseif($text.Contains('Inno Setup')){'Inno'}elseif($text.Contains('wixburn')){'Burn'}elseif($text.Contains('Squirrel')){'Squirrel'}else{'UnknownPE'};break}
 '^7z¼¯' {'7z';break}
 '^ÐÏ' {if($f.Extension -eq '.msi'){'MSI'}else{'OLE'};break}
 default {'Unknown'}
 }
 $info=[ordered]@{Source=$f.FullName;SHA256=(Get-FileHash -LiteralPath $f.FullName).Hash;Hint=$kind;Bytes=$f.Length}
 if(!$StageParent){[pscustomobject]$info;continue}
 if($kind -notin 'ZIP','7z','MSI','NSIS','Inno'){throw "仅识别：$kind"}
 if($kind -ne 'ZIP'){
  $Tool=(Get-Item -LiteralPath $Tool).FullName
  if($Tool -eq $f.FullName -or !$ToolSHA256 -or (Get-FileHash -LiteralPath $Tool).Hash -ne $ToolSHA256){throw '工具校验失败'}
  $info.ToolSHA256=$ToolSHA256
 }
 $stage=Join-Path (Get-Item -LiteralPath $StageParent).FullName ('.green-'+[guid]::NewGuid().ToString('N'))
 New-Item -ItemType Directory -Path $stage | Out-Null
 Write-Host "暂存目录：$stage"
 $tree=Join-Path $stage tree
 switch($kind){
 'ZIP' {[IO.Compression.ZipFile]::ExtractToDirectory($f.FullName,$tree)}
 'MSI' {RunTool @('x',$f.FullName,"$tree\")}
 'Inno' {RunTool @('--extract','--output-dir',$tree,$f.FullName)}
 '7z' {RunTool @('x',"-o$tree",'-aos','--',$f.FullName)}
 'NSIS' {
  $outer=Join-Path $stage outer
  RunTool @('x','-tNsis',"-o$outer",'-aos','--',$f.FullName)
  $apps=@(Get-ChildItem -LiteralPath (Join-Path $outer '$PLUGINSDIR') -File -ErrorAction SilentlyContinue | Where-Object Name -Match '^app(-[\w-]+)?\.7z$')
  if($Payload){$apps=@($apps | Where-Object Name -eq $Payload);if(!$apps){throw '未匹配指定负载'}}
  if($apps.Count -gt 1){throw '多架构，请用 -Payload 指定准确文件名'}
  if($apps.Count -eq 1){$info.Payload=$apps[0].Name;RunTool @('x',"-o$tree",'-aos','--',$apps[0].FullName)}else{$tree=$outer}
 }
 }
 if((Get-FileHash -LiteralPath $f.FullName).Hash -ne $info.SHA256){throw '源包发生变化'}
 $info.Tree=$tree
 $info | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $stage source.json)
 [pscustomobject]$info
}
