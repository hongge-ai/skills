#requires -Version 7.2
[CmdletBinding(SupportsShouldProcess)]
param([Parameter(Mandatory)][string]$Exe,[ValidateSet('None','StartMenu','Desktop','Both')][string]$Choice='None')
$ErrorActionPreference='Stop'
if($Choice -eq 'None'){return}
$file=Get-Item -LiteralPath $Exe
if($file.PSIsContainer -or $file.Extension -ne '.exe' -or $file.LinkType){throw '请选择最终安装目录中的主程序'}
$shell=New-Object -ComObject WScript.Shell
$folders=switch($Choice){'StartMenu'{'Programs'} 'Desktop'{'DesktopDirectory'} 'Both'{'Programs';'DesktopDirectory'}}
foreach($folder in $folders){
 $dir=[Environment]::GetFolderPath($folder)
 if(!$dir -or !(Test-Path -LiteralPath $dir -PathType Container)){throw "找不到目录：$folder"}
 $path=Join-Path $dir ($file.BaseName+'.lnk')
 if(Test-Path -LiteralPath $path){
  $item=Get-Item -LiteralPath $path -Force
  if($item.LinkType -or $item.PSIsContainer){throw "路径冲突：$path"}
  $existing=$shell.CreateShortcut($path)
  if($existing.TargetPath -ne $file.FullName -or $existing.Arguments){Write-Warning "同名快捷方式冲突，未覆盖：$path"}else{Write-Output "已存在：$path"}
  continue
 }
 if(!$PSCmdlet.ShouldProcess($path,'创建当前用户快捷方式')){continue}
 $link=$shell.CreateShortcut($path)
 $link.TargetPath=$file.FullName
 $link.WorkingDirectory=$file.DirectoryName
 $link.IconLocation=$file.FullName+',0'
 $link.Save()
 if(!(Test-Path -LiteralPath $path) -or $shell.CreateShortcut($path).TargetPath -ne $file.FullName){throw "验证失败：$path"}
 Write-Output "已创建：$path"
}
