# ---------------------------------------------------------------------
# emu8086 批量扫描
#
# 把 build/bin 下的 exe 逐个丢给 emu8086 4.08 的模拟器：加载 → 单步 →
# 记录起始 CS:IP、停住时的 CS:IP、步数、是否推进、屏幕截图。
#
# 控件依据（来自 probe）：
#   模拟器窗口 class=ThunderRT6FormDC，标题 "emulator: <文件名>"
#   id=4     当前地址，文本形如 "0710:0000"
#   id=42    single step 按钮
#   id=46    stop 按钮
#   id=25..40 寄存器区
#
# 用法：
#   pwsh scripts/emu8086/sweep.ps1 -ExeDir build/bin -OutDir out/emu8086 -Steps 400
# ---------------------------------------------------------------------
param(
    [string]$ExeList = '',
    [string]$ExeDir = '',
    [Parameter(Mandatory = $true)][string]$OutDir,
    [int]$Steps = 400,
    [string]$Emu = 'C:\emu8086\emu8086.exe',
    [int]$PerProgramTimeoutSec = 60
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

if (-not (Test-Path $OutDir)) { New-Item -ItemType Directory -Force -Path $OutDir | Out-Null }
$shotDir = Join-Path $OutDir 'shots'
if (-not (Test-Path $shotDir)) { New-Item -ItemType Directory -Force -Path $shotDir | Out-Null }
$logPath = Join-Path $OutDir 'sweep.log'
$tsvPath = Join-Path $OutDir 'report.tsv'
Set-Content -LiteralPath $logPath -Value "=== emu8086 sweep ===" -Encoding utf8
Set-Content -LiteralPath $tsvPath -Value "exe`tload`tinit_csip`tfinal_csip`tlast_user`tsteps`tstalled`tshot" -Encoding utf8

function L([string]$s) {
    Add-Content -LiteralPath $logPath -Value $s -Encoding utf8
    Write-Host $s
}

if (-not (Test-Path $Emu)) { throw "emu8086 not found: $Emu" }

Add-Type -TypeDefinition @'
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public class W32B
{
    public delegate bool EnumProc(IntPtr hWnd, IntPtr lParam);
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }

    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr hWnd, EnumProc cb, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr hWnd);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int max);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int max);
    [DllImport("user32.dll")] public static extern int GetDlgCtrlID(IntPtr h);
    [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags);
    [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h, int msg, IntPtr w, IntPtr l);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr SendMessage(IntPtr h, int msg, IntPtr w, StringBuilder l);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr SendMessageTimeout(IntPtr h, uint msg, IntPtr w, StringBuilder l, uint flags, uint timeout, out IntPtr result);
    [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, int msg, IntPtr w, IntPtr l);

    // 读控件文本：用 SendMessageTimeout，窗口挂死时不会把脚本一起拖住
    public static string Text(IntPtr h)
    {
        StringBuilder sb = new StringBuilder(8192);
        IntPtr res;
        IntPtr r = SendMessageTimeout(h, 0x000D, (IntPtr)8192, sb, 0x0002 /*SMTO_ABORTIFHUNG*/, 2000, out res);
        if (r == IntPtr.Zero) return "";
        return sb.ToString();
    }
    public static string Class(IntPtr h) { StringBuilder sb = new StringBuilder(512); GetClassName(h, sb, 512); return sb.ToString(); }
    public static string Title(IntPtr h) { StringBuilder sb = new StringBuilder(1024); GetWindowText(h, sb, 1024); return sb.ToString(); }
    public static List<IntPtr> Tops() { List<IntPtr> l = new List<IntPtr>(); EnumWindows((h, p) => { l.Add(h); return true; }, IntPtr.Zero); return l; }
    public static List<IntPtr> Kids(IntPtr parent) { List<IntPtr> l = new List<IntPtr>(); EnumChildWindows(parent, (h, p) => { l.Add(h); return true; }, IntPtr.Zero); return l; }
    public static IntPtr ById(IntPtr parent, int id) { foreach (IntPtr k in Kids(parent)) { if (GetDlgCtrlID(k) == id) return k; } return IntPtr.Zero; }

    public static bool Click(IntPtr ctl)
    {
        RECT r; if (!GetClientRect(ctl, out r)) return false;
        int x = (r.Right - r.Left) / 2, y = (r.Bottom - r.Top) / 2;
        IntPtr lp = (IntPtr)((y << 16) | (x & 0xFFFF));
        // PostMessage：目标窗口若在模态框里挂住，也不会把脚本一起阻塞
        PostMessage(ctl, 0x0201, (IntPtr)1, lp);   // WM_LBUTTONDOWN
        PostMessage(ctl, 0x0202, (IntPtr)0, lp);   // WM_LBUTTONUP
        return true;
    }
}
'@

function Get-ExeList {
    if ($ExeList) { return @($ExeList -split "`n" | Where-Object { $_.Trim() } | ForEach-Object { $_.Trim() }) }
    if ($ExeDir) { return @(Get-ChildItem $ExeDir -Recurse -Filter *.exe | Sort-Object FullName | ForEach-Object { $_.FullName }) }
    throw 'need -ExeList or -ExeDir'
}

function FindEmuWindow([string]$name, [int]$timeoutMs = 20000) {
    $sw = [Diagnostics.Stopwatch]::StartNew()
    while ($sw.ElapsedMilliseconds -lt $timeoutMs) {
        foreach ($h in [W32B]::Tops()) {
            if (-not [W32B]::IsWindowVisible($h)) { continue }
            $c = [W32B]::Class($h)
            $t = [W32B]::Title($h)
            if ($c -eq 'ThunderRT6FormDC' -and $t -match 'emulator' -and $t -match [regex]::Escape($name)) { return $h }
        }
        Start-Sleep -Milliseconds 200
    }
    return [IntPtr]::Zero
}

function Get-Dialogs {
    $list = @()
    foreach ($h in [W32B]::Tops()) {
        if (-not [W32B]::IsWindowVisible($h)) { continue }
        if ([W32B]::Class($h) -ne '#32770') { continue }
        $t = [W32B]::Title($h)
        if ($t -notmatch 'emu|8086|Error|error|错误|Warning') { continue }
        $texts = @()
        foreach ($k in [W32B]::Kids($h)) {
            $kt = [W32B]::Title($k)
            if ($kt.Trim()) { $texts += $kt.Trim() }
        }
        $list += ($t + ' | ' + ($texts -join ' / '))
    }
    return $list
}

# 找出 emu8086 的模态框；返回 @{hwnd=..; text=..} 或 $null
function Find-TermDialog {
    foreach ($h in [W32B]::Tops()) {
        if (-not [W32B]::IsWindowVisible($h)) { continue }
        if ([W32B]::Class($h) -ne '#32770') { continue }
        if ([W32B]::Title($h) -notmatch 'emu8086') { continue }
        $texts = @()
        foreach ($k in [W32B]::Kids($h)) {
            $kt = [W32B]::Title($k)
            if ($kt.Trim()) { $texts += $kt.Trim() }
        }
        return @{ hwnd = $h; text = ($texts -join ' / ') }
    }
    return $null
}

# 关闭模态框：点 "No"（不 reload），点不到就发 ESC
function Dismiss-Dialog([IntPtr]$dlg) {
    foreach ($k in [W32B]::Kids($dlg)) {
        if ([W32B]::Class($k) -eq 'Button') {
            $bt = [W32B]::Title($k)
            if ($bt -match 'No|否') { [void][W32B]::Click($k); return 'clicked-no' }
        }
    }
    $ok = foreach ($k in [W32B]::Kids($dlg)) { if ([W32B]::Title($k) -match 'OK') { [void][W32B]::Click($k); return 'clicked-ok' } }
    [void][W32B]::PostMessage($dlg, 0x0010, [IntPtr]::Zero, [IntPtr]::Zero)  # WM_CLOSE
    return 'wm-close'
}

function Capture([IntPtr]$h, [string]$path) {
    $r = New-Object W32B+RECT
    if (-not [W32B]::GetWindowRect($h, [ref]$r)) { return $false }
    $w = $r.Right - $r.Left; $hh = $r.Bottom - $r.Top
    if ($w -le 0 -or $hh -le 0) { return $false }
    $bmp = New-Object System.Drawing.Bitmap $w, $hh
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $hdc = $g.GetHdc()
    $ok = [W32B]::PrintWindow($h, $hdc, 2)
    $g.ReleaseHdc($hdc)
    $g.Dispose()
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    return $ok
}

# 点主窗口 id=23 的 screen 按钮，等 "emulator screen (80x25 chars)" 独立窗口出现
function Open-ScreenWindow([IntPtr]$win) {
    $screenBtn = [W32B]::ById($win, 23)
    if ($screenBtn -eq [IntPtr]::Zero) { return [IntPtr]::Zero }
    for ($try = 1; $try -le 3; $try++) {
        $exist = foreach ($h in [W32B]::Tops()) {
            if (-not [W32B]::IsWindowVisible($h)) { continue }
            if ([W32B]::Title($h) -match 'emulator screen') { $h; break }
        }
        if ($exist) { return $exist }
        [void][W32B]::Click($screenBtn)
        $sw = [Diagnostics.Stopwatch]::StartNew()
        while ($sw.ElapsedMilliseconds -lt 3000) {
            $found = foreach ($h in [W32B]::Tops()) {
                if (-not [W32B]::IsWindowVisible($h)) { continue }
                if ([W32B]::Title($h) -match 'emulator screen') { $h; break }
            }
            if ($found) { return $found }
            Start-Sleep -Milliseconds 200
        }
        $d = Find-TermDialog
        if ($d) { [void](Dismiss-Dialog $d.hwnd) }
    }
    return [IntPtr]::Zero
}

$exes = Get-ExeList
L "programs: $($exes.Count)"

$idx = 0
foreach ($exe in $exes) {
    $idx++
    $name = [IO.Path]::GetFileNameWithoutExtension($exe)
    $rel = $exe
    if ($exe -match 'build[\\/]bin[\\/](?<p>.+)$') { $rel = $Matches['p'] }
    $tag = $rel -replace '[\\/]', '_' -replace '\.exe$', ''
    L "[$idx/$($exes.Count)] $rel"

    Get-Process emu8086 -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 400

    $load = 'fail'
    $initAddr = ''
    $finalAddr = ''
    $lastUser = ''
    $ax = ''
    $stepCount = 0
    $stalled = ''
    $dialogs = @()
    $shot = ''
    $screenWin = [IntPtr]::Zero

    try {
        $p = Start-Process -FilePath $Emu -ArgumentList @($exe) -PassThru
        $win = FindEmuWindow $name 25000
        if ($win -eq [IntPtr]::Zero) {
            $dialogs = Get-Dialogs
            L "  no emulator window; dialogs=$($dialogs -join ' || ')"
        }
        else {
            $load = 'ok'
            Start-Sleep -Milliseconds 300
            $addrCtl = [W32B]::ById($win, 4)
            $initAddr = if ($addrCtl -ne [IntPtr]::Zero) { ([W32B]::Text($addrCtl)).Trim() } else { '' }
            $stepBtn = [W32B]::ById($win, 42)
            L "  window=0x$($win.ToInt64().ToString('X')) init=$initAddr stepBtn=$(if($stepBtn -ne [IntPtr]::Zero){'found'}else{'MISSING'})"

            $last = $initAddr
            $same = 0
            # 一开始就把模拟屏窗口打开：程序跑完太快时，结尾再点 screen 会撞上"program terminated"模态框
            $screenWin = Open-ScreenWindow $win
            L "  screen window=$(if($screenWin -ne [IntPtr]::Zero){'open'}else{'not-open (will retry at end)'})"
            $sw = [Diagnostics.Stopwatch]::StartNew()
            while ($stepCount -lt $Steps -and $sw.Elapsed.TotalSeconds -lt $PerProgramTimeoutSec) {
                if (-not [W32B]::IsWindow($win)) { $stalled = 'window-closed'; break }
                if ($stepBtn -eq [IntPtr]::Zero) { break }
                [void][W32B]::Click($stepBtn)
                $stepCount++
                $now = if ($addrCtl -ne [IntPtr]::Zero) { ([W32B]::Text($addrCtl)).Trim() } else { '' }
                if ($now -eq $last) { $same++ } else { $same = 0; $last = $now }
                if ($now -match '^(?<cs>[0-9A-Fa-f]{4}):') { if ([Convert]::ToInt32($Matches['cs'], 16) -lt 0xF000) { $lastUser = $now } }
                # 每 4 步查一次模态框：emu8086 在程序终止时会弹 "program terminated. reload:"
                if ($stepCount % 4 -eq 0) {
                    $dlg = Find-TermDialog
                    if ($dlg) {
                        $termText = $dlg.text
                        $how = Dismiss-Dialog $dlg.hwnd
                        $stalled = 'terminated'
                        L "  program-terminated at step $stepCount; dialog='$termText'; dismiss=$how"
                        break
                    }
                }
                if ($same -ge 6) { $stalled = 'addr-stuck'; break }
                # 进入 F000 段以后 = 跑进 BIOS/DOS 的处理程序，用户代码已经执行完
                if ($now -match '^(?<cs>[0-9A-Fa-f]{4}):') {
                    $csv = [Convert]::ToInt32($Matches['cs'], 16)
                    if ($csv -ge 0xF000) { $stalled = 'system-handler'; break }
                }
            }
            $finalAddr = if ($addrCtl -ne [IntPtr]::Zero) { ([W32B]::Text($addrCtl)).Trim() } else { '' }
            if (($stalled -eq '') -and $stepCount -ge $Steps) { $stalled = 'step-limit' }

            # 步进停下后再等一会：emu8086 在"程序终止"时会异步弹框
            for ($k = 0; $k -lt 8; $k++) {
                $dlg = Find-TermDialog
                if ($dlg) {
                    $termText = $dlg.text
                    $how = Dismiss-Dialog $dlg.hwnd
                    if ($stalled -in @('system-handler', 'addr-stuck', '')) { $stalled = 'terminated' }
                    L "  termination dialog: '$termText' dismiss=$how"
                    break
                }
                Start-Sleep -Milliseconds 300
            }

            # 结束时的寄存器诊断（id 25/26 未必是 AX，仅作记录）
            $ax = ''
            $hi = [W32B]::ById($win, 25); $lo = [W32B]::ById($win, 26)
            if ($hi -ne [IntPtr]::Zero -and $lo -ne [IntPtr]::Zero) {
                $h = ([W32B]::Text($hi)).Trim(); $l = ([W32B]::Text($lo)).Trim()
                if ($h -match '^[0-9A-Fa-f]{1,2}$' -and $l -match '^[0-9A-Fa-f]{1,2}$') {
                    $ax = ('{0:X2}{1:X2}' -f [Convert]::ToInt32($h, 16), [Convert]::ToInt32($l, 16))
                }
            }

            $extra = Get-Dialogs
            if ($extra) { $dialogs = $extra }
            $shot = Join-Path $shotDir ($tag + '.png')
            [void](Capture $win $shot)

            # 模拟屏窗口：优先复用一开始就打开的那个，还活着就直接截；否则再点一次 screen
            $screenShot = ''
            if (-not ($screenWin -ne [IntPtr]::Zero -and [W32B]::IsWindow($screenWin))) {
                $screenWin = Open-ScreenWindow $win
            }
            if ($screenWin -ne [IntPtr]::Zero -and [W32B]::IsWindow($screenWin)) {
                Start-Sleep -Milliseconds 300
                $screenShot = Join-Path $shotDir ($tag + '_screen.png')
                [void](Capture $screenWin $screenShot)
            }
            else {
                L "    screen window not found"
            }
            # 寄存器区 16 个文本框，记原始值（诊断用）
            $regs = @()
            for ($rid = 25; $rid -le 40; $rid++) {
                $c = [W32B]::ById($win, $rid)
                if ($c -ne [IntPtr]::Zero) { $regs += ([W32B]::Text($c)).Trim() } else { $regs += '?' }
            }
            L "  regs25-40=$($regs -join ',')"
            L "  final=$finalAddr ax=$ax steps=$stepCount stalled=$stalled dialogs=$($dialogs -join ' || ') shot=$screenShot"
        }
    }
    catch {
        L "  exception: $($_.Exception.Message)"
        $stalled = 'exception'
    }
    finally {
        Get-Process emu8086 -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        $line = @($rel, $load, $initAddr, $finalAddr, $lastUser, $stepCount, $stalled, $shot) -join "`t"
        Add-Content -LiteralPath $tsvPath -Value $line -Encoding utf8
    }
}

L '=== done ==='


