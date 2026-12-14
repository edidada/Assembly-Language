# ---------------------------------------------------------------------
# emu8086 探测 / 扫描脚本（PowerShell + Win32 P/Invoke）
#
# 参数：
#   -Exe      要打开的 exe 路径
#   -Log      日志文件
#   -Shot     截图文件（可选）
#   -Steps    单步次数（可选，0 = 只加载不步进）
#   -Emu      emu8086.exe 路径
#
# 输出：日志里逐行记录 顶层窗口 / 子控件（class + id + 文本），
#       用来确定 emu8086 模拟器把 CS:IP、屏幕内容放在哪个控件里。
# ---------------------------------------------------------------------
param(
    [Parameter(Mandatory = $true)][string]$Exe,
    [Parameter(Mandatory = $true)][string]$Log,
    [string]$Shot,
    [int]$Steps = 0,
    [string]$Emu = 'C:\emu8086\emu8086.exe'
)

$ErrorActionPreference = 'Stop'

Add-Type -TypeDefinition @'
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public class W32
{
    public delegate bool EnumProc(IntPtr hWnd, IntPtr lParam);

    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr hWnd, EnumProc cb, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool IsWindowEnabled(IntPtr hWnd);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr hWnd, StringBuilder sb, int max);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetClassName(IntPtr hWnd, StringBuilder sb, int max);
    [DllImport("user32.dll")] public static extern int GetDlgCtrlID(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int cmd);
    [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr hWnd, int msg, IntPtr wParam, IntPtr lParam);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr SendMessage(IntPtr hWnd, int msg, IntPtr wParam, StringBuilder lParam);
    [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr hWnd, int msg, IntPtr wParam, IntPtr lParam);

    public static string Text(IntPtr h)
    {
        StringBuilder sb = new StringBuilder(4096);
        SendMessage(h, 0x000D, (IntPtr)4096, sb);   // WM_GETTEXT
        return sb.ToString();
    }

    public static string Class(IntPtr h)
    {
        StringBuilder sb = new StringBuilder(512);
        GetClassName(h, sb, 512);
        return sb.ToString();
    }

    public static string Title(IntPtr h)
    {
        StringBuilder sb = new StringBuilder(1024);
        GetWindowText(h, sb, 1024);
        return sb.ToString();
    }

    public static List<IntPtr> TopWindows()
    {
        List<IntPtr> list = new List<IntPtr>();
        EnumWindows((h, l) => { list.Add(h); return true; }, IntPtr.Zero);
        return list;
    }

    public static List<IntPtr> Children(IntPtr parent)
    {
        List<IntPtr> list = new List<IntPtr>();
        EnumChildWindows(parent, (h, l) => { list.Add(h); return true; }, IntPtr.Zero);
        return list;
    }
}
'@

function Write-Log([string]$line) {
    Add-Content -LiteralPath $Log -Value $line -Encoding utf8
    Write-Host $line
}

Set-Content -LiteralPath $Log -Value "=== emu probe ===" -Encoding utf8
Write-Log "target=$Exe"
Write-Log "emu=$Emu (exists=$(Test-Path $Emu))"

# 打开指定 exe：emu8086 支持把文件路径当参数（等价于拖到图标上）
$argList = @($Exe)
$p = Start-Process -FilePath $Emu -ArgumentList $argList -PassThru
Write-Log "started pid=$($p.Id)"

Start-Sleep -Seconds 8

$procNames = (Get-Process | Where-Object { $_.ProcessName -match 'emu' } | Select-Object -ExpandProperty ProcessName) -join ','
Write-Log "emu-ish processes: $procNames"

# 枚举所有可见顶层窗口，标题里带 emu / 目标文件名的重点标记
$tops = [W32]::TopWindows()
Write-Log "top windows: $($tops.Count)"
$candidates = @()
foreach ($h in $tops) {
    if (-not [W32]::IsWindowVisible($h)) { continue }
    $title = [W32]::Title($h)
    if ([string]::IsNullOrWhiteSpace($title)) { continue }
    $cls = [W32]::Class($h)
    $isCand = ($title -match 'emu|EMU|8086|lab4_3|mulator')
    $mark = if ($isCand) { '>>> ' } else { '    ' }
    Write-Log ("{0}hwnd=0x{1:X} class={2} title={3}" -f $mark, $h.ToInt64(), $cls, $title)
    if ($isCand) { $candidates += $h }
}

# 逐个候选窗口 dump 控件
foreach ($h in $candidates) {
    $title = [W32]::Title($h)
    Write-Log "--- controls of 0x$($h.ToInt64().ToString('X')) : $title ---"
    $kids = [W32]::Children($h)
    Write-Log "    child count: $($kids.Count)"
    $i = 0
    foreach ($k in $kids) {
        $i++
        if ($i -gt 150) { Write-Log '    (truncated at 150)'; break }
        $kcls = [W32]::Class($k)
        $kid = [W32]::GetDlgCtrlID($k)
        $ktext = [W32]::Text($k)
        $ktext = $ktext -replace "`r`n", '\n' -replace "`r", '' -replace "`n", '\n'
        if ($ktext.Length -gt 300) { $ktext = $ktext.Substring(0, 300) + '...' }
        Write-Log ("    [{0}] class={1} id={2} text={3}" -f $i, $kcls, $kid, $ktext)
    }
}

# 置前 + 截图 + 单步
$target = if ($candidates.Count -gt 0) { $candidates[0] } else { [IntPtr]::Zero }
if ($target -ne [IntPtr]::Zero) {
    [void][W32]::ShowWindow($target, 3)      # SW_MAXIMIZE
    [void][W32]::SetForegroundWindow($target)
    Start-Sleep -Milliseconds 800
    if ($Steps -gt 0) {
        Write-Log "single-step x$Steps"
        Add-Type -AssemblyName System.Windows.Forms
        for ($s = 1; $s -le $Steps; $s++) {
            [System.Windows.Forms.SendKeys]::SendWait('{F8}')
            Start-Sleep -Milliseconds 40
            if ($s % 25 -eq 0) {
                Write-Log "  step $s"
            }
        }
        Start-Sleep -Milliseconds 500
        foreach ($h in $candidates) {
            Write-Log "--- controls after stepping : $(($h.ToInt64()).ToString('X')) ---"
            foreach ($k in [W32]::Children($h)) {
                $ktext = ([W32]::Text($k)) -replace "`r`n", '\n' -replace "`r", '' -replace "`n", '\n'
                if ($ktext.Length -gt 300) { $ktext = $ktext.Substring(0, 300) + '...' }
                Write-Log ("    class={0} id={1} text={2}" -f [W32]::Class($k), [W32]::GetDlgCtrlID($k), $ktext)
            }
        }
    }
}

if ($Shot) {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $b = [System.Windows.Forms.SystemInformation]::VirtualScreen
    $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($b.Left, $b.Top, 0, 0, $bmp.Size)
    $bmp.Save($Shot, [System.Drawing.Imaging.ImageFormat]::Png)
    Write-Log "shot: $Shot ($((Get-Item $Shot).Length) bytes)"
}

Write-Log '=== done ==='
