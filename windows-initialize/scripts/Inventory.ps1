# Read-only local inventory. No network search or installation.
[CmdletBinding()]
param()
$computer=Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
$os=Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
$keys=@('HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*')
$apps=Get-ItemProperty $keys -ErrorAction SilentlyContinue |
    Where-Object DisplayName | Select-Object DisplayName,DisplayVersion,Publisher
$store=@()
if(Get-Command Get-AppxPackage -ErrorAction SilentlyContinue){
    try{$store=@(Get-AppxPackage -ErrorAction Stop | Where-Object {!$_.IsFramework} |
        Select-Object Name,Version,PublisherId)}catch{Write-Warning $_}
}
[pscustomobject]@{
    Manufacturer=$computer.Manufacturer
    Model=$computer.Model
    OS=$os.Caption
    Build=$os.BuildNumber
    Architecture=$os.OSArchitecture
    Graphics=@(Get-CimInstance Win32_VideoController | Select-Object Name,DriverVersion)
    DeviceIssues=@(Get-CimInstance Win32_PnPEntity | Where-Object {$_.ConfigManagerErrorCode -gt 0} |
        Select-Object Name,ConfigManagerErrorCode,@{n='HardwareID';e={$_.HardwareID|Select-Object -First 1}})
    Disks=@(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | Select-Object DeviceID,FileSystem,Size,FreeSpace)
    PowerPlans=@(powercfg.exe /list)
    InstalledApps=@($apps|Sort-Object DisplayName -Unique)
    StoreApps=$store
    UpdateService=Get-Service wuauserv | Select-Object Status,StartType
}
