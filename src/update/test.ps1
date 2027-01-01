# Offline checks for the embedded helper. No live network, install or app launch.
$env:MD_ZH='1'
$env:MD_VERSION='v49.5'
$asset=@{name='MacDock-V49.6-Windows-x64.zip';size=3;digest='sha256:ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad';browser_download_url='https://github.com/longbenquan/MacDock/releases/download/v49.6/MacDock-V49.6-Windows-x64.zip'}
$release=@{tag_name='v49.6';assets=@($asset);draft=$false;prerelease=$false;body='更新测试'}
$pkg=SelectPackage $release $env:MD_VERSION
if (!$pkg -or (SelectPackage $release 'v49.6.0') -or (SelectPackage $release 'v49.10')) {throw 'Ordering'}
function Reject([scriptblock]$case) {try {& $case} catch {return};throw 'Expected rejection'}
Reject {VersionOf 'v49.8-beta'}
function CheckPath($from,$tag,$expected) {
    $name='MacDock-V'+$tag.Substring(1)+'-Windows-x64.zip'
    $file=$asset.Clone()
    $file.name=$name
    $file.browser_download_url='https://github.com/longbenquan/MacDock/releases/download/'+$tag+'/'+$name
    $candidate=@{tag_name=$tag;assets=@($file);draft=$false;prerelease=$false}
    $chosen=SelectPackage $candidate $from
    if ([bool]$chosen -ne $expected) {throw "Ordering $from to $tag"}
    if ($expected) {
        $file.digest='invalid'
        Reject {SelectPackage $candidate $from}
    }
}
CheckPath 'v49.7.1' 'v49.8' $true
CheckPath 'v49.7.1' 'v1.0.0' $false
CheckPath 'v49.8' 'v1.0.0' $true
CheckPath 'v49.8.1' 'v1.2.3' $true
CheckPath 'v49.8' 'v1.0' $false
CheckPath 'v49.8' 'v0.9.9' $false
CheckPath 'v49.8' 'v49.7.1' $false
CheckPath 'v49.8' 'v49.8.1' $true
CheckPath 'v1.0.0' 'v49.8' $false
CheckPath 'v1.0.0' 'v1.0.0' $false
CheckPath 'v1.0.1' 'v1.0.0' $false
CheckPath 'v1.0.0' 'v1.0.1' $true
CheckPath 'v1.0.1' 'v2.0.0' $true
$release.prerelease=$true
Reject {SelectPackage $release $env:MD_VERSION}
$release.prerelease=$false
$asset.browser_download_url='https://example.com'
Reject {SelectPackage $release $env:MD_VERSION}
CheckHash ([byte[]](97,98,99)) $pkg
Reject {CheckHash ([byte[]](97,98,98)) $pkg}
BuildUI
ShowRelease $release $pkg
$card=NewNotice
if ($card.FindName('View').Content -ne '查看更新') {throw 'Notice'}
$timer=[Windows.Threading.DispatcherTimer]::new()
$mode='download'
$buffer=[byte[]]::new(65536)
function Feed($raw) {
    $script:data=[IO.MemoryStream]::new()
    $script:limit=3
    $script:lastData=[DateTime]::UtcNow
    $script:stream=[IO.MemoryStream]::new([byte[]]$raw)
    $script:phase='body'
    $script:task=$stream.ReadAsync($buffer,0,$buffer.Length)
    ReadTransfer
}
Reject {Feed @(97,98)}
Reject {Feed @(97,98,99,100)}
Feed @(97,98,99)
if ($mode -ne 'ready') {throw 'Transfer'}
if ($data -or $task -or $stream -or $http -or $response) {throw 'Transfer buffers retained'}
$lastData=[DateTime]::UtcNow.AddSeconds(-50)
Reject {ReadTransfer}
ShowRelease $release $pkg
if ($ui.Go.Content -ne '下载更新') {throw 'UI'}
$root=[IO.Path]::Combine([IO.Path]::GetTempPath(),[guid]::NewGuid().ToString('N'))
$stage=$root+'/stage'
try {
    foreach ($d in 'fonts','scripts','stage') {[void][IO.Directory]::CreateDirectory($root+'/'+$d)}
    [IO.File]::WriteAllText($root+'/old','old')
    [IO.File]::WriteAllText($stage+'/old','changed')
    [IO.File]::WriteAllText($stage+'/new','new')
    Reject {ReplaceFiles $root $stage @('old','new') {throw 'Simulated failure'}}
    if ([IO.File]::ReadAllText($root+'/old') -ne 'old' -or [IO.File]::Exists($root+'/new')) {throw 'Rollback'}
    [IO.File]::WriteAllText($stage+'/old','changed')
    $lock=[IO.File]::Open($root+'/old','Open','Read','None')
    try {Reject {ReplaceFiles $root $stage @('old') {}}} finally {$lock.Dispose()}
    ReplaceFiles $root $stage @('old') {}
    if ([IO.File]::ReadAllText($root+'/old') -ne 'changed') {throw 'Replace'}
    $stage=$root+'/next'
    [void][IO.Directory]::CreateDirectory($stage)
    [IO.File]::WriteAllText($stage+'/old','updated')
    $restored=$false
    try {
        ReplaceFiles $root $stage @('old') {
            [IO.File]::Move($stage+'/old.previous',$stage+'/held')
            throw 'Missing backup'
        }
    } catch {$restored=$_.Exception.Message -eq 'RESTORE'}
    if (!$restored -or ![IO.File]::Exists($root+'/old')) {throw 'Lost destination'}
    [IO.File]::WriteAllText($root+'/macdock.exe','stub')
    $script:started=$false
    Reject {WithCheckedBundle $root @{'macdock.exe'='different'} {$script:started=$true}}
    if ($script:started) {throw 'Unverified launch'}
    [IO.File]::WriteAllText($root+'/config.json','settings')
    [IO.File]::WriteAllText($root+'/notes.txt','notes')
    $existing=@('old','optional','macdock.exe')
    $previous=CurrentBundle $root $existing
    if ($previous.Count -ne 2) {throw 'Wrong previous bundle'}
    [IO.File]::WriteAllText($stage+'/macdock.exe','replacement')
    Reject {ReplaceFiles $root $stage @('macdock.exe') {throw 'Startup failed'}}
    WithCheckedBundle $root $previous {
        Reject {[IO.File]::WriteAllText($root+'/macdock.exe','locked')}
        $script:started=$true
    }
    if (!$script:started) {throw 'Recovery failed'}
    if ([IO.File]::ReadAllText($root+'/config.json') -ne 'settings' -or [IO.File]::ReadAllText($root+'/notes.txt') -ne 'notes') {throw 'User data changed'}
    $script:restarts=0
    if ((RecoveryFailure 'RESTORE' {$script:restarts++}) -ne 'RESTORE' -or $script:restarts) {throw 'Started an incomplete rollback'}
    $failed=RecoveryFailure 'Update failed' {WithCheckedBundle $root $previous {throw 'Restart failed'}}
    if ($failed -ne 'Restart failed') {throw 'Lost recovery failure'}
    $success=RecoveryFailure 'Update failed' {WithCheckedBundle $root $previous {$script:restarts++}}
    if ($null -ne $success -or $script:restarts -ne 1) {throw 'Wrong restart count'}
    $script:started=$false
    [IO.File]::WriteAllText($root+'/old','changed after rollback')
    Reject {WithCheckedBundle $root $previous {$script:started=$true}}
    if ($script:started) {throw 'Changed previous bundle was launched'}
    [IO.File]::SetAttributes($root+'/old','ReadOnly')
    try {Reject {CurrentBundle $root $existing}}
    finally {[IO.File]::SetAttributes($root+'/old','Normal')}
    Reject {CurrentBundle $root @('old')}
    Reject {CurrentBundle $root @('scripts','macdock.exe')}
    function TestZip($names,$empty=$false) {
        $mem=[IO.MemoryStream]::new()
        $zip=[IO.Compression.ZipArchive]::new($mem,'Create',$true)
        try {
            foreach ($name in $names) {
                $s=$zip.CreateEntry($name).Open()
                try {if (!$empty) {$s.WriteByte(1)}} finally {$s.Dispose()}
            }
        } finally {$zip.Dispose()}
        $bytes=$mem.ToArray()
        $mem.Dispose()
        $sha=[Security.Cryptography.SHA256]::Create()
        try {$hash=[BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-','')}
        finally {$sha.Dispose()}
        StageZip $bytes @{size=$bytes.Length;hash=$hash} $dest @{}
    }
    $dest=$root+'/zip'
    $names=PackageFiles
    $bad=$names.Clone()
    foreach ($name in 'MACDOCK.EXE','config.json',$names[1],'scripts\IconRules.cs') {
        $bad[0]=$name
        Reject {TestZip $bad}
    }
    Reject {TestZip $names[1..15]}
    Reject {TestZip $names $true}
    if ([IO.Directory]::Exists($dest)) {throw 'Invalid layout left staged files'}
    $valid=@(TestZip $names)
    if ($valid.Count -ne 16 -or $valid[-1] -cne 'macdock.exe') {throw 'Wrong install order'}
} finally {if ([IO.Directory]::Exists($root)) {[IO.Directory]::Delete($root,$true)}}
'TEST_OK'
