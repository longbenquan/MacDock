# This code is embedded in macdock.exe. Never execute script text from a release.
$ErrorActionPreference='Stop'
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.IO.Compression,System.Net.Http
function L($english,$chinese) { if ($env:MD_ZH -eq '1') { $chinese } else { $english } }
function VersionOf([string]$tag) {
    if ($tag -cnotmatch '\Av[0-9]{1,5}\.[0-9]{1,5}(\.[0-9]{1,5})?\z') { throw 'Invalid tag' }
    [version]($tag.Substring(1) + $(if (!$Matches[1]) {'.0'}))
}
function SelectPackage($release,$current) {
    $tag=$release.tag_name
    if ($release.draft -ne $false -or $release.prerelease -ne $false) {throw 'Not stable'}
    $next=VersionOf $tag
    $from=VersionOf $current
    # v49.8.x is the bridge. A user may miss v1.0.0 while offline.
    if ($from.Major -eq 49 -and $from.Minor -eq 8 -and $next.Major -eq 1) {
        if ($tag -cnotmatch '\Av1\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\z') {return}
    } elseif ($next -le $from -or ($from.Major -lt 49 -and $next.Major -eq 49)) {return}
    $name='MacDock-V'+$tag.Substring(1)+'-Windows-x64.zip'
    $url='https://github.com/longbenquan/MacDock/releases/download/'+$tag+'/'+$name
    $files=@($release.assets | Where-Object {$_.name -ceq $name})
    if ($files.Count -ne 1) {throw 'No unique x64 package'}
    $asset=$files[0]
    if ($asset.browser_download_url -cne $url -or $asset.digest -cnotmatch '\Asha256:[a-f0-9]{64}\z' -or
        [long]$asset.size -lt 1 -or [long]$asset.size -gt 64MB) {throw 'Invalid package metadata'}
    @{tag=$tag;url=$url;size=[long]$asset.size;hash=$asset.digest.Substring(7)}
}
function CheckHash($bytes,$pkg) {
    $sha=[Security.Cryptography.SHA256]::Create()
    try {
        $actual=[BitConverter]::ToString($sha.ComputeHash([byte[]]$bytes)).Replace('-','').ToLowerInvariant()
        if ($actual -cne ([string]$pkg.hash).ToLowerInvariant() -or $bytes.Length -ne $pkg.size) {throw 'SHA-256'}
    } finally {$sha.Dispose()}
}
function PackageFiles {
    @('macdock.exe','IconTool.exe','先读我 - 使用说明.txt','Quick Start - English.txt','Release Notes.md','LICENSE',
        'scripts/Build-IconTool.ps1','scripts/Set-DockIcon.ps1','scripts/IconTool.cs','scripts/IconRules.cs',
        'fonts/Inter-OFL.txt','fonts/Inter.ttf','fonts/PlateDisplay.ttf','fonts/PlateText.ttf','fonts/SourceHanSans-OFL.txt','fonts/SourceHanSansCN-Regular.otf')
}
function StageZip($bytes,$pkg,$stage,$digests) {
    CheckHash $bytes $pkg
    $required=[Collections.Generic.HashSet[string]]::new([string[]](PackageFiles),[StringComparer]::Ordinal)
    $archive=[IO.Compression.ZipArchive]::new([IO.MemoryStream]::new([byte[]]$bytes),[IO.Compression.ZipArchiveMode]::Read)
    try {
        # 先按精确文件名校验完整清单。缺项、重名和额外条目都必须在首个文件写出前失败。
        $total=0L
        foreach ($entry in $archive.Entries) {
            $total+=$entry.Length
            if (!$required.Remove($entry.FullName) -or $entry.Length -le 0 -or $total -gt 160MB) {throw 'Unexpected archive layout'}
        }
        if ($required.Count) {throw 'Incomplete archive'}
        $files=@()
        foreach ($entry in $archive.Entries) {
            $name=$entry.FullName
            $path=[IO.Path]::Combine($stage,$name)
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path))
            $inputFile=$entry.Open()
            try {
                $sha=$null
                $outputFile=[IO.File]::Open($path,'CreateNew','Write')
                try {
                    $sha=[Security.Cryptography.SHA256]::Create()
                    $buffer=[byte[]]::new(65536)
                    while (($n=$inputFile.Read($buffer,0,$buffer.Length)) -gt 0) {
                        if ($outputFile.Position+$n -gt $entry.Length) {throw 'Size limit'}
                        [void]$sha.TransformBlock($buffer,0,$n,$buffer,0)
                        $outputFile.Write($buffer,0,$n)
                    }
                    if ($outputFile.Length -ne $entry.Length) {throw 'Truncated entry'}
                    [void]$sha.TransformFinalBlock($buffer,0,0)
                    $digests[$name]=[BitConverter]::ToString($sha.Hash)
                } finally {$outputFile.Dispose();if ($sha) {$sha.Dispose()}}
            } finally {$inputFile.Dispose()}
            $files+=$name
        }
        # Swap the program last, after its dependencies.
        @($files | Where-Object {$_ -ne 'macdock.exe'}) + 'macdock.exe'
    } finally {$archive.Dispose()}
}
function CheckFolder($root) {
    foreach ($name in @('.','fonts','scripts')) {
        $p=[IO.Path]::Combine($root,$name)
        if (![IO.Directory]::Exists($p) -or ([IO.File]::GetAttributes($p) -band [IO.FileAttributes]::ReparsePoint)) {throw 'Invalid installation directory'}
    }
}
# 在通知主进程退出前记录本次会被替换的旧文件。只读取现有包文件，不遍历用户目录。
function CurrentBundle($root,$files) {
    CheckFolder $root
    $hashes=@{}
    $sha=[Security.Cryptography.SHA256]::Create()
    try {
        foreach ($name in $files) {
            $path=[IO.Path]::Combine($root,$name)
            if ([IO.Directory]::Exists($path)) {throw (L 'A directory is blocking a package file.' '待替换的文件名已被目录占用。')}
            if (![IO.File]::Exists($path)) {continue}
            $attributes=[IO.File]::GetAttributes($path)
            if ($attributes -band ([IO.FileAttributes]::ReparsePoint -bor [IO.FileAttributes]::ReadOnly)) {
                throw (L 'A package file is linked or read-only.' '待替换文件中存在链接或只读文件。')
            }
            $file=[IO.File]::Open($path,'Open','Read','Read')
            try {$hashes[$name]=[BitConverter]::ToString($sha.ComputeHash($file))}
            finally {$file.Dispose()}
        }
        if (!$hashes.ContainsKey('macdock.exe')) {throw 'Missing current application'}
        $hashes
    } finally {$sha.Dispose()}
}
# Verify the bytes that actually reached the installation. Hold read locks
# through the startup check, then release them before any rollback.
function WithCheckedBundle($root,$digests,[scriptblock]$launch) {
    CheckFolder $root
    if (!$digests.ContainsKey('macdock.exe')) {throw 'Incomplete bundle'}
    $held=[Collections.Stack]::new()
    $sha=[Security.Cryptography.SHA256]::Create()
    try {
        foreach ($item in $digests.GetEnumerator()) {
            $path=[IO.Path]::Combine($root,$item.Key)
            if ([IO.File]::GetAttributes($path) -band [IO.FileAttributes]::ReparsePoint) {throw 'Linked file'}
            $file=[IO.File]::Open($path,'Open','Read','Read')
            $held.Push($file)
            if ([BitConverter]::ToString($sha.ComputeHash($file)) -cne $item.Value) {throw 'SHA-256'}
        }
        & $launch
    } finally {
        foreach ($file in $held) {$file.Dispose()}
        $sha.Dispose()
    }
}
function ReplaceFiles($root,$stage,$files,[scriptblock]$launch) {
    CheckFolder $root
    $done=[Collections.Stack]::new()
    try {
        foreach ($name in $files) {
            $src=[IO.Path]::Combine($stage,$name)
            $dst=[IO.Path]::Combine($root,$name)
            $bak=$src+'.previous'
            $had=[IO.File]::Exists($dst)
            if ($had) {
                if ([IO.File]::GetAttributes($dst) -band [IO.FileAttributes]::ReparsePoint) {throw 'Linked file'}
                if ([IO.File]::Exists($bak)) {throw 'Unexpected backup'}
                try { [IO.File]::Replace($src,$dst,$bak) } catch {
                    # ReplaceFile may already have moved the original.
                    if ([IO.File]::Exists($bak) -or ![IO.File]::Exists($dst)) {
                        $done.Push(@{dst=$dst;bak=$bak;had=$true})
                    }
                    throw
                }
            } else { [IO.File]::Move($src,$dst) }
            $done.Push(@{dst=$dst;bak=$bak;had=$had})
        }
        & $launch
    } catch {
        $failed=$false
        foreach ($f in $done) {
            try {
                if (!$f.had) { [IO.File]::Delete($f.dst) }
                elseif ([IO.File]::Exists($f.dst)) { [IO.File]::Replace($f.bak,$f.dst,$f.bak+'.failed') }
                else { [IO.File]::Move($f.bak,$f.dst) }
            } catch {$failed=$true}
        }
        if ($failed) {throw 'RESTORE'}
        throw
    }
}
