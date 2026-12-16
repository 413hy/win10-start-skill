#Requires -RunAsAdministrator
param([Parameter(Mandatory)][string]$Backup,[switch]$Disable,[switch]$Restore,[int]$Days=50000)
$ErrorActionPreference='Stop'
if($Disable -eq $Restore){throw 'Choose one action'}
$service='HKLM:\SYSTEM\CurrentControlSet\Services\wuauserv'
$policy='HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
$ux='HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'
$tasks='\Microsoft\Windows\WindowsUpdate\'
if($Disable){New-Item -ItemType Directory $Backup|Out-Null}
Start-Transcript "$Backup\actions.log" -Append
. "$PSScriptRoot\Policy.ps1"
$entries=@(@($policy,'SetDisableUXWUAccess',1),@("$policy\AU",'NoAutoUpdate',1),@($ux,'FlightSettingsMaxPauseDays',$Days))
if($Disable){
 $list=@(Get-ScheduledTask -TaskPath $tasks -ErrorAction SilentlyContinue|Where-Object {$_.Settings.Enabled}|Select-Object -ExpandProperty TaskName)
 $vals=foreach($e in $entries){[pscustomobject]@{Path=$e[0];Name=$e[1];Old=(Get-ItemProperty $e[0] -ErrorAction SilentlyContinue).($e[1]);Value=$e[2]}}
 [pscustomobject]@{Service=Get-ItemProperty $service|Select-Object Start,FailureActions;Tasks=$list;Values=$vals;Running=(Get-Service wuauserv).Status -eq 'Running'}|Export-Clixml "$Backup\state.xml"
}
$state=Import-Clixml "$Backup\state.xml"
try{[LocalUpdatePolicy]::Set("$Backup\local.txt",$Restore.IsPresent)}catch{Write-Warning $_}
foreach($e in $state.Values){
 if($Restore -and $null -eq $e.Old){Remove-ItemProperty $e.Path $e.Name -ErrorAction SilentlyContinue;continue}
 if(!(Test-Path $e.Path)){New-Item $e.Path -Force|Out-Null}
 $x=if($Restore){$e.Old}else{$e.Value}
 New-ItemProperty $e.Path $e.Name -Value $x -PropertyType DWord -Force|Out-Null
}
if($Disable){
 sc.exe failure wuauserv reset= 86400 actions= '""'
 sc.exe config wuauserv start= disabled
 Stop-Service wuauserv -Force
 Start-Sleep 3
 sc.exe config wuauserv start= disabled
}else{
 $mode=@{2='auto';3='demand';4='disabled'}[[int]$state.Service.Start]
 sc.exe config wuauserv start= $mode
 if($state.Service.FailureActions){Set-ItemProperty $service FailureActions ([byte[]]$state.Service.FailureActions)}else{Remove-ItemProperty $service FailureActions -ErrorAction SilentlyContinue}
 if($state.Running -and $mode -ne 'disabled'){Start-Service wuauserv}
 'Reboot to reload recovery settings'
}
foreach($t in $state.Tasks){
 try{if($Disable){Disable-ScheduledTask -TaskPath $tasks -TaskName $t|Out-Null}else{Enable-ScheduledTask -TaskPath $tasks -TaskName $t|Out-Null}}catch{
 Write-Warning $_
 Write-Warning "Task unchanged: $t. Check the task permissions."
 }
}
sc.exe qfailure wuauserv
Get-Service wuauserv|Format-Table Status,StartType
Get-ScheduledTask -TaskPath $tasks -ErrorAction SilentlyContinue|Format-Table TaskName,State,@{n="Enabled";e={$_.Settings.Enabled}}
foreach($e in $state.Values){$e.Name;(Get-ItemProperty $e.Path -ErrorAction SilentlyContinue).($e.Name)}
Stop-Transcript
