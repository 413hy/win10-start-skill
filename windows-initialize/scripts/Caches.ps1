#Requires -RunAsAdministrator
param([Parameter(Mandatory)][ValidatePattern('^[A-Za-z]$')][string]$Drive,[Parameter(Mandatory)][string]$Backup,[switch]$Restore)
$ErrorActionPreference='Stop'
$vol=Get-Volume -DriveLetter $Drive
if($vol.DriveType -ne 'Fixed' -or $vol.FileSystem -ne 'NTFS' -or $vol.HealthStatus -ne 'Healthy'){throw 'Volume'}
if($Restore){
 foreach($v in Import-Clixml $Backup){
 if((Get-ItemProperty $v.Path -ErrorAction SilentlyContinue).($v.Name) -eq $v.Value){Remove-ItemProperty $v.Path $v.Name}
 }
 return
}
if(Test-Path $Backup){throw 'Backup exists'}
$items=@([pscustomobject]@{Path='HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization';Name='DOModifyCacheDrive';Value=($Drive+':')})
foreach($app in 'Edge','Chrome'){
 $vendor=if($app -eq 'Edge'){'Microsoft'}else{'Google'}
 if(Test-Path "$env:LOCALAPPDATA\$vendor\$app"){
 $dir=$Drive+":\$env:USERNAME\Cache\$app"
 New-Item -ItemType Directory $dir -Force|Out-Null
 $items+=[pscustomobject]@{Path="HKCU:\Software\Policies\$vendor\$app";Name='DiskCacheDir';Value=$dir}
 }}
$changes=@($items|Where-Object {$null -eq (Get-ItemProperty $_.Path -ErrorAction SilentlyContinue).($_.Name)})
$changes|Export-Clixml $Backup
foreach($v in $changes){
 if(!(Test-Path $v.Path)){New-Item $v.Path -Force|Out-Null}
 New-ItemProperty $v.Path -Name $v.Name -PropertyType String -Value $v.Value
}
