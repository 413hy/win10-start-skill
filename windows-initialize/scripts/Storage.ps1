param([Parameter(Mandatory)][ValidatePattern('^[A-Za-z]$')][string]$Drive,[switch]$Apply)
$ErrorActionPreference='Stop'
$v=Get-Volume -DriveLetter $Drive
if($v.FileSystem -ne 'NTFS' -or $v.DriveType -ne 'Fixed' -or $v.HealthStatus -ne 'Healthy' -or ($Drive+':') -eq $env:SystemDrive){throw 'Check destination'}
$root=$Drive+":\$env:USERNAME"
$key='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders'
$m=@{Desktop='Desktop';Personal='Documents';'My Pictures'='Pictures';'My Video'='Videos';'My Music'='Music';Favorites='Favorites';'{374DE290-123F-4565-9164-39C4925E467B}'='Downloads';'{4C5C32FF-BB9D-43B0-BF7D-25AED7F1B8C8}'='Saved Games'}
if(!$Apply){$v;Get-ItemProperty $key;return}
$b="$root\Maintenance\$(Get-Date -Format yyyyMMdd-HHmmss)"
New-Item -ItemType Directory $b -Force|Out-Null
@{Folders=Get-ItemProperty $key;Env=Get-ItemProperty HKCU:\Environment;Root=$root}|Export-Clixml "$b\user.xml"
reg.exe export ($key.Replace('HKCU:','HKCU')) "$b\folders.reg"
if($LASTEXITCODE){throw 'Backup'}
reg.exe export HKCU\Environment "$b\environment.reg"
if($LASTEXITCODE){throw 'Backup'}
foreach($n in $m.Keys){
 $from="$HOME\$($m[$n])";$to="$root\$($m[$n])"
 $old=(Get-ItemProperty $key).$n
 if(($old -and $old -ne $from) -or !(Test-Path -LiteralPath $from) -or (Get-Item -LiteralPath $from -Force).LinkType){continue}
 if((Test-Path $to) -and (Get-Item -Force $to).LinkType){throw $to}
 robocopy.exe $from $to /E /XJ /R:1 /W:1 /XC /XN /XO /NFL /NDL /NJH /NJS
 if($LASTEXITCODE -ge 8){throw $from}
 foreach($file in Get-ChildItem $from -File -Recurse -Force){
 if($file.Name -eq 'desktop.ini'){continue}
 $copy=$to+$file.FullName.Substring($from.Length)
 if((Get-FileHash -LiteralPath $file.FullName).Hash -ne (Get-FileHash -LiteralPath $copy).Hash){throw $copy}
 }
 New-ItemProperty $key -Name $n -Value $to -PropertyType ExpandString -Force|Out-Null
 "$from -> $to"
}
$vars=@{TEMP='Temp';TMP='Temp';PIP_CACHE_DIR='Cache\pip';NPM_CONFIG_CACHE='Cache\npm';UV_CACHE_DIR='Cache\uv';NUGET_PACKAGES='Cache\NuGet';HF_HOME='AI\HuggingFace';TORCH_HOME='AI\Torch';GRADLE_USER_HOME='Development\Gradle'}
foreach($n in $vars.Keys){
 if($n -notin 'TEMP','TMP' -and [Environment]::GetEnvironmentVariable($n,'User')){continue}
 $path="$root\$($vars[$n])"
 New-Item -ItemType Directory -Force $path|Out-Null
 [Environment]::SetEnvironmentVariable($n,$path,'User')
}
$b
