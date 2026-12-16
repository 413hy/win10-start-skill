# Only direct children of a dedicated download directory. Never enumerate or uninstall software.
[CmdletBinding(SupportsShouldProcess=$true,ConfirmImpact='Medium')]
param(
    [Parameter(Mandatory)][string]$Directory,
    [Parameter(Mandatory)][string]$Manifest,
    [switch]$Apply
)
$ErrorActionPreference='Stop'
$dir=Get-Item -LiteralPath $Directory -Force
if($dir -isnot [IO.DirectoryInfo] -or !$dir.Parent -or $dir.FullName -notmatch '^[A-Za-z]:\\'){throw 'Choose a local staging directory'}
for($p=$dir;$null -ne $p;$p=$p.Parent){
    if($p.Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Linked directory: $p"}
}
$rows=@(Import-Csv -LiteralPath $Manifest -Encoding UTF8)
if(!$rows.Count){throw 'Empty manifest'}
$allowed=@('.exe','.msi','.msix','.appx','.cab','.zip','.7z','.partial','.end')
$plan=foreach($row in $rows){
    $name=[string]$row.Name
    if($name -match '[\\/:*?"<>|]' -or $name -match '^[. ]|[. ]$' -or
        [IO.Path]::GetExtension($name) -notin $allowed -or $row.SHA256 -notmatch '^[a-f0-9]{64}$'){
        throw "Invalid manifest entry: $name"
    }
    $path=Join-Path $dir.FullName $name
    if(!(Test-Path -LiteralPath $path)){Write-Warning "Missing: $name";continue}
    $file=Get-Item -LiteralPath $path -Force
    if($file -isnot [IO.FileInfo] -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
        (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $row.SHA256){throw "Changed or linked file: $name"}
    [pscustomobject]@{Path=$file.FullName;Bytes=$file.Length;Hash=$row.SHA256}
}
foreach($entry in ($plan|Sort-Object Path -Unique)){
    $entry
    if($Apply -and $PSCmdlet.ShouldProcess($entry.Path,'Remove verified installer')){
        $item=Get-Item -LiteralPath $entry.Path -Force
        if(($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
            (Get-FileHash -LiteralPath $item.FullName).Hash -ne $entry.Hash){throw 'File changed'}
        Remove-Item -LiteralPath $item.FullName -ErrorAction Stop
    }
}
