# ---------------------------------------------------------------------
# 把 emu8086 批量扫描结果（report.tsv + .lst + shots）合成一张 Markdown 表
#
# 用法：
#   pwsh scripts/emu8086/make_report.ps1 -Report out/emu8086/report.tsv `
#        -LstDir build/lst -ShotDir out/emu8086/shots -Out docs/xxx.md
# ---------------------------------------------------------------------
param(
    [Parameter(Mandatory = $true)][string]$Report,
    [Parameter(Mandatory = $true)][string]$LstDir,
    [string]$ShotDir = '',
    [Parameter(Mandatory = $true)][string]$Out
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

# 注意：机器码列是大写十六进制、字节成对（偶长度），而源码助记词一律小写。
# 用"大写+偶长度"判别机器码，可以避开 add/adc/dec 这类纯十六进制字母的 3 字母助记词
# （'d' 落在 a-f 区间，之前只判 hex 会把 add 当成机器码吃掉）。
function Parse-ListingLine([string]$raw) {
    $line = $raw -replace "`t", '        '
    if ($line -notmatch '^(?<off>[0-9A-Fa-f]{4,8})(\s|$)') { return $null }
    $off = [Convert]::ToInt32($Matches['off'], 16)
    $tokens = @($line.Substring($Matches['off'].Length) -split '\s+' | Where-Object { $_ -ne '' })
    $i = 0
    while ($i -lt $tokens.Count) {
        $probe = $tokens[$i] -replace '[sSrR]$', ''
        if ($probe -cmatch '^[0-9A-F]{2,}$' -and ($probe.Length % 2 -eq 0)) { $i++; continue }
        break
    }
    if ($i -lt $tokens.Count -and $tokens[$i] -match '^[\w@$?]+:$') { $i++ }
    if ($i -ge $tokens.Count) { return $null }
    $src = ($tokens[$i..($tokens.Count - 1)] -join ' ')
    $src = ($src -split ';')[0].Trim()
    if (-not $src) { return $null }
    return [pscustomobject]@{ Offset = $off; Src = $src }
}

# 解析一个 .lst，返回 code 段的 偏移→语句 有序表
function Get-LstMap([string]$path) {
    $sections = @{}
    $cur = $null
    foreach ($raw in Get-Content -LiteralPath $path) {
        $p = Parse-ListingLine $raw
        if ($null -eq $p) { continue }
        if ($p.Src -match '^(?<n>[\w@$?]+)\s+segment$') {
            $cur = $Matches['n']
            if (-not $sections.ContainsKey($cur)) { $sections[$cur] = @() }
            continue
        }
        if ($p.Src -match '^[\w@$?]+\s+ends$') { $cur = $null; continue }
        if ($null -eq $cur) { continue }
        if ($p.Src -match '^(assume|public|extrn|include|\.\w+)\b') { continue }
        $sections[$cur] += $p
    }
    $pick = if ($sections.ContainsKey('code')) { 'code' }
            else { ($sections.GetEnumerator() | Sort-Object { $_.Value.Count } -Descending | Select-Object -First 1).Key }
    if (-not $pick) { return $null }
    return @{ Name = $pick; Items = @($sections[$pick] | Sort-Object Offset) }
}

function Lookup-Stmt($map, [int]$off) {
    if ($null -eq $map) { return $null }
    $hit = $null
    foreach ($it in $map.Items) {
        if ($it.Offset -le $off) { $hit = $it } else { break }
    }
    return $hit
}

# 模拟屏窗口（663x374）里真正的 80x25 内容区是 x 13..649、y 36..333，
# 外面那一圈 0x808080 的立体边框与底部按钮行必须排除，否则空屏也会被算成"有内容"。
function Get-ScreenTextPixels([string]$png) {
    if (-not $png -or -not (Test-Path -LiteralPath $png)) { return -1 }
    try { $bmp = [System.Drawing.Bitmap]::FromFile((Resolve-Path -LiteralPath $png).Path) } catch { return -1 }
    $w = $bmp.Width; $h = $bmp.Height
    $x0 = 13; $x1 = [Math]::Min($w - 14, 649)
    $y0 = 36; $y1 = [Math]::Min($h - 41, 333)
    $count = 0
    for ($y = $y0; $y -le $y1; $y++) {
        for ($x = $x0; $x -le $x1; $x++) {
            $c = $bmp.GetPixel($x, $y)
            if (($c.R + $c.G + $c.B) -gt 120) { $count++ }
        }
    }
    $bmp.Dispose()
    return $count
}

# 把扫描器的原始 state 翻成人话
function Convert-State([string]$state, [string]$stmt, [int]$steps) {
    switch ($state) {
        'terminated'     { return '跑完并退出' }
        'system-handler' {
            if ($stmt -match '(?i)^int\s+16h') { return '停在 int 16h（等键盘）' }
            if ($stmt -match '(?i)^int\s+21h') { return '停在 int 21h（DOS 调用）' }
            if ($stmt -match '(?i)^int\s+10h') { return '停在 int 10h（显示调用）' }
            if ($stmt -match '(?i)^int\s+13h') { return '停在 int 13h（磁盘调用）' }
            if ($stmt -match '(?i)^int\s+9')   { return '停在 int 9（键盘中断）' }
            return '进入系统中断'
        }
        'step-limit'     { return "未跑完（步数到 $steps）" }
        'load-fail'      { return '加载失败' }
        'no-window'      { return '窗口未出现' }
        default          { return $state }
    }
}

$rows = Import-Csv -LiteralPath $Report -Delimiter "`t"
$maps = @{}
foreach ($f in Get-ChildItem -LiteralPath $LstDir -Filter *.lst) {
    $maps[$f.BaseName] = Get-LstMap $f.FullName
}

$results = foreach ($r in $rows) {
    $key = ($r.exe -replace '\\', '_') -replace '\.exe$', ''
    $map = $maps[$key]
    $stopAddr = if ($r.stalled -eq 'terminated' -or $r.stalled -eq 'system-handler') { $r.last_user } else { $r.final_csip }
    $stopOff = if ($stopAddr -match '^[0-9A-Fa-f]{4}:(?<o>[0-9A-Fa-f]{4})$') { [Convert]::ToInt32($Matches['o'], 16) } else { -1 }
    $stmt = if ($stopOff -ge 0) { Lookup-Stmt $map $stopOff } else { $null }
    $stmtSrc = if ($stmt) { $stmt.Src } else { '' }
    $shotName = if ($r.shot) { Split-Path $r.shot -Leaf } else { '' }
    $screenPng = if ($ShotDir -and $shotName) { Join-Path $ShotDir (($shotName -replace '\.png$', '') + '_screen.png') } else { '' }
    [pscustomobject]@{
        Exe    = $r.exe
        Load   = $r.load
        State  = Convert-State $r.stalled $stmtSrc $r.steps
        Stop   = $stopAddr
        Stmt   = $stmtSrc
        Pixels = Get-ScreenTextPixels $screenPng
    }
}

$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('<!-- generated by scripts/emu8086/make_report.ps1 -->')
[void]$sb.AppendLine('')
[void]$sb.AppendLine('| # | 程序 | 加载 | 结果 | 停在 | 对应源码语句 | 屏幕 |')
[void]$sb.AppendLine('| --- | --- | --- | --- | --- | --- | --- |')
$i = 0
foreach ($x in $results) {
    $i++
    $screen = if ($x.Pixels -lt 0) { '无截图' } elseif ($x.Pixels -lt 200) { '空白' } else { "有内容($($x.Pixels))" }
    $stmtCell = if ($x.Stmt) { '`' + $x.Stmt + '`' } else { '' }
    [void]$sb.AppendLine("| $i | $($x.Exe) | $($x.Load) | $($x.State) | $($x.Stop) | $stmtCell | $screen |")
}

$dir = Split-Path $Out -Parent
if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Force $dir | Out-Null }
Set-Content -LiteralPath $Out -Value $sb.ToString() -Encoding utf8
Write-Output "wrote $Out ($($results.Count) rows)"
