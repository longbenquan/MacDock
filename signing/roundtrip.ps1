# A private test folder only. Never start the extracted files.
param([string]$Zip,[string]$SHA,[string]$Version,[string]$Source,[string]$Destination)
$ErrorActionPreference='Stop'
if (Test-Path -LiteralPath $Destination) { throw 'Expected an empty workspace' }
# Read the exact, pinned source of each historical reader from this clone,
# independently of the current checkout. Never import code from the ZIP.
function HistoricalReader($id,$sha256) {
    $cmd=[Diagnostics.ProcessStartInfo]::new('git.exe',"cat-file blob $id")
    $cmd.UseShellExecute=$false
    $cmd.WorkingDirectory=$PSScriptRoot
    $cmd.RedirectStandardOutput=$true
    $proc=[Diagnostics.Process]::Start($cmd)
    $content=[IO.MemoryStream]::new()
    $hash=[Security.Cryptography.SHA256]::Create()
    try {
        $proc.StandardOutput.BaseStream.CopyTo($content)
        $proc.WaitForExit()
        if ($proc.ExitCode -ne 0) {throw 'Full repository history required'}
        $raw=$content.ToArray()
        if ([BitConverter]::ToString($hash.ComputeHash($raw)).Replace('-','') -ne $sha256) {throw 'Wrong package reader'}
        [Text.Encoding]::UTF8.GetString($raw)
    } finally {$hash.Dispose();$content.Dispose();$proc.Dispose()}
}
function VerifyReader($text,$from,$out,$expectSelection,$owner) {
    if (Test-Path -LiteralPath $out) {throw 'Expected a fresh inspection folder'}
    . ([scriptblock]::Create($text))
    $asset=@{name=$name;size=$bytes.Length;digest="sha256:$SHA";browser_download_url="https://github.com/$owner/MacDock/releases/download/v$Version/$name"}
    $release=@{tag_name="v$Version";draft=$false;prerelease=$false;assets=@($asset)}
    $pkg=SelectPackage $release $from
    if ([bool]$pkg -ne $expectSelection) {throw "Unexpected selection from $from to v$Version"}
    if (!$pkg) {return}
    $files=@(StageZip $bytes $pkg $out @{})
    if ($files.Count -ne 16 -or $files[-1] -cne 'macdock.exe') {throw 'Unexpected installation order'}
    foreach ($file in $files) {
        if ((Get-FileHash -LiteralPath "$Source/$file").Hash -ne (Get-FileHash -LiteralPath "$out/$file").Hash) {throw "Byte mismatch for $file"}
    }
    $changed=$bytes.Clone()
    $changed[0]=$changed[0] -bxor 1
    $rejected=$false
    try {CheckHash $changed $pkg} catch {$rejected=$true}
    if (!$rejected) {throw 'Tampered package was accepted'}
}
$name="MacDock-V$Version-Windows-x64.zip"
$bytes=[IO.File]::ReadAllBytes($Zip)
$v497=HistoricalReader '8b9f1c4677d12f90d73e2765f0340d163e7a531f' '4ccd235759b0c3410856d2cedf5191f370d2f3cb28257bc03c1e65f704484f1b'
$v498=HistoricalReader 'd4218baed3bd1d0d3f86608de590825927025dc9' 'd320a0830e5202f394b30bf30d8ff166b9300d86c5c4c8f3a6a7f524cbfcf1fa'
$current=[IO.File]::ReadAllText((Join-Path $PSScriptRoot '../src/update/package.ps1'))
# v49.7 cannot select v1.x. Verify that rejection and require the bridge.
$bridge=$Version -like '1.*'
$from=if ($bridge) {'v49.8'} else {'v49.7'}
VerifyReader $v497 'v49.7' "$Destination-v49.7" (!$bridge) 'Yuniuy'
VerifyReader $v498 $from "$Destination-v49.8" $true 'Yuniuy'
VerifyReader $current $from $Destination $true 'longbenquan'
'PASS historical v49.7 and v49.8 and current selection, SHA-256, 16 exact files, corruption rejection'
