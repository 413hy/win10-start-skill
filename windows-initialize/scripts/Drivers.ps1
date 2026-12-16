param([string]$Log,[switch]$Install,[switch]$AcceptLicense,[string]$InfRoot)
$ErrorActionPreference='Stop'
if($Log){Start-Transcript -Path $Log -Append}
Get-CimInstance Win32_PnPEntity | Where-Object ConfigManagerErrorCode -ne 0 | Format-Table DeviceID,ConfigManagerErrorCode
if($Install -and $InfRoot){pnputil.exe /add-driver "$InfRoot\*.inf" /subdirs /install;pnputil.exe /scan-devices}
$s=New-Object -ComObject Microsoft.Update.Session
$c=New-Object -ComObject Microsoft.Update.UpdateColl
$r=$s.CreateUpdateSearcher().Search("IsInstalled=0 and IsHidden=0 and Type='Driver'")
foreach($u in $r.Updates){
 Write-Output "$($u.Title) $($u.DriverHardwareID)"
 if($Install -and "$($u.DriverClass) $($u.Title)" -notmatch 'firmware|BIOS|UEFI'){
 if(!$u.EulaAccepted){
    if(!$AcceptLicense){Write-Warning "Skipped pending license review: $($u.Title)";continue}
    $u.AcceptEula()
 }
 [void]$c.Add($u)
 }}
if($Install -and $c.Count){
 $d=$s.CreateUpdateDownloader();$d.Updates=$c;$d.Download() | Format-List
 $a=New-Object -ComObject Microsoft.Update.UpdateColl
 foreach($u in $c){if($u.IsDownloaded){[void]$a.Add($u)}}
 if($a.Count){
 $i=$s.CreateUpdateInstaller();$i.AllowSourcePrompts=$false;$i.Updates=$a;$result=$i.Install()
 for($j=0;$j -lt $a.Count;$j++){Write-Output $a.Item($j).Title;$result.GetUpdateResult($j)|Format-List}
 }}
'Finished'
if($Log){Stop-Transcript}
