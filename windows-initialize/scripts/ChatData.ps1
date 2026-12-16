param([Parameter(Mandatory)][ValidatePattern('^[a-zA-Z]$')][string]$Drive,[switch]$WaitForExit,[switch]$Apply)
$ErrorActionPreference='Stop'
$root=$Drive+":\$env:USERNAME\AI\ChatGPT"
$v=Get-Volume -DriveLetter $Drive
if($v.FileSystem -ne 'NTFS' -or $v.DriveType -ne 'Fixed' -or $v.SizeRemaining -lt 5GB -or ($Drive+':') -eq $env:SystemDrive){throw 'Destination'}
$map=[ordered]@{Runtime="$HOME\.cache\codex-runtimes";Web="$env:APPDATA\Codex";Logs="$env:LOCALAPPDATA\Codex";Tools="$env:LOCALAPPDATA\OpenAI\Codex";UserData="$HOME\.codex"}
if(!$Apply){$map;return}
$mutex=New-Object System.Threading.Mutex($false,"Local\ChatDataMove-$env:USERNAME")
if(!$mutex.WaitOne(0)){return}
function FileDigest($path){
 $stream=[IO.File]::OpenRead($path)
 $h=[Security.Cryptography.SHA256]::Create()
 try{[BitConverter]::ToString($h.ComputeHash($stream))}finally{$stream.Dispose();$h.Dispose()}
}
New-Item -ItemType Directory $root -Force|Out-Null
if((Get-Item $root).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Link'}
$sid=[Security.Principal.WindowsIdentity]::GetCurrent().User.Value
icacls.exe $root /inheritance:r /grant:r "*$($sid):(OI)(CI)F" '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-544:(OI)(CI)F'
if($LASTEXITCODE){throw 'ACL'}
function Test-AppBusy {Get-Process -Name ChatGPT,Codex -ErrorAction SilentlyContinue}
"$(Get-Date) Checking processes"|Add-Content "$root\migration.log"
if($WaitForExit){while(Test-AppBusy){Start-Sleep 5}}
if(Test-AppBusy){throw 'App running'}
foreach($name in $map.Keys){
 $src=$map[$name];$dst="$root\$name";$bak="$src.before-data-move"
 if(!(Test-Path $src) -or (Get-Item -Force $src).LinkType){continue}
 try{
 if((Test-Path $dst) -or (Test-Path $bak) -or (Get-ChildItem $src -Force -Recurse -Attributes ReparsePoint|Select-Object -First 1)){throw 'Conflict or nested link'}
 robocopy.exe $src $dst /E /XJ /R:1 /W:1 /NFL /NDL /NJH /NJS
 if($LASTEXITCODE -ge 8){throw 'Copy'}
 foreach($f in Get-ChildItem $src -Force -Recurse -File){
 $copy=$dst+$f.FullName.Substring($src.Length)
 if((FileDigest $f.FullName) -ne (FileDigest $copy)){throw 'Mismatch'}
 }
 if(Test-AppBusy){throw 'Relaunched'}
 robocopy.exe $src $dst /L /E /XJ /R:0 /W:0 /NFL /NDL /NJH /NJS
 if($LASTEXITCODE){throw 'Data changed'}
 [IO.Directory]::Move($src,$bak)
 try{New-Item -ItemType Junction -Path $src -Target $dst|Out-Null}
 catch{[IO.Directory]::Move($bak,$src);throw}
 "$(Get-Date) OK $src -> $dst (backup $bak)"|Add-Content "$root\migration.log"
 }catch{"$(Get-Date) $name $_"|Add-Content "$root\migration.log"}
}
