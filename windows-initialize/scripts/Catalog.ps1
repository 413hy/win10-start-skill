param([Parameter(Mandatory)][guid]$UpdateId,[Parameter(Mandatory)][string]$Folder)
$ErrorActionPreference='Stop'
[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
$target=Join-Path $Folder $UpdateId.ToString()
if(Test-Path $target){throw 'Use new destination'}
New-Item -ItemType Directory $target -Force|Out-Null
$data='[{"size":0,"updateID":"'+$UpdateId+'","uidInfo":"'+$UpdateId+'"}]'
$page=Invoke-WebRequest -UseBasicParsing -Method Post -Uri 'https://www.catalog.update.microsoft.com/DownloadDialog.aspx' -Body @{updateIDs=$data}
$urls=@([regex]::Matches($page.Content,"https://[\w.-]+\.download\.windowsupdate\.com/[^' ]+?\.cab")|ForEach-Object Value|Sort-Object -Unique)
if(!$urls.Count){throw 'No catalog URL'}
foreach($url in $urls){
 $leaf=[IO.Path]::GetFileName(([uri]$url).AbsolutePath)
 if($leaf -notmatch '_([a-fA-F0-9]{40})\.cab$'){throw 'Unexpected CAB filename'}
 $digest=$Matches[1]
 $cab=Join-Path $target $leaf
 $dir=Join-Path $target $digest
 New-Item -ItemType Directory $dir|Out-Null
 curl.exe -fsSL --retry 2 $url -o $cab
 if($LASTEXITCODE -or (Get-FileHash $cab -Algorithm SHA1).Hash -ne $digest){throw 'CAB mismatch'}
 expand.exe $cab '-F:*' $dir|Out-Null
 if($LASTEXITCODE){throw 'Expand'}
 $cats=@(Get-ChildItem $dir -Filter *.cat -Recurse|Get-AuthenticodeSignature)
 if(!$cats.Count -or ($cats|Where-Object Status -ne 'Valid')){throw 'Catalog signature'}
 Get-ChildItem $dir -Recurse -Filter *.inf|Select-Object FullName
}
