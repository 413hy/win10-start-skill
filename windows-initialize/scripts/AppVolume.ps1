#Requires -RunAsAdministrator
param([Parameter(Mandatory)][ValidatePattern('^[A-Za-z]$')][string]$Drive,[Parameter(Mandatory)][string]$Log)
$ErrorActionPreference='Stop'
Start-Transcript $Log -Append
Get-AppxDefaultVolume|Format-List PackageStorePath
$v=Get-AppxVolume|Where-Object {$_.PackageStorePath.StartsWith(($Drive+':'),[StringComparison]::OrdinalIgnoreCase) -and !$_.IsOffline}
if(!$v){throw 'Choose a registered online Appx volume in Windows Storage settings'}
Set-AppxDefaultVolume -Volume $v
Get-AppxDefaultVolume|Format-List PackageStorePath
Stop-Transcript
