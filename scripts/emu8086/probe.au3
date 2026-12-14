; ---------------------------------------------------------------------
; emu8086 探测脚本
; 用法：AutoIt3.exe probe.au3 <exe路径> <日志路径> [单步次数]
; 作用：用 emu8086 打开指定 exe，把当前所有窗口、以及程序窗口里
;       每个控件（classNN / 文本 / 位置）dump 到日志，供后续脚本
;       决定"从哪里读 CS:IP、从哪里读屏幕"。
; ---------------------------------------------------------------------
#NoTrayIcon
Opt("WinTitleMatchMode", 2)
Opt("SendKeyDelay", 20)
Opt("WinSearchChildren", 1)

Global $EMU = "C:\emu8086\emu8086.exe"

If $CmdLine[0] < 2 Then
    ConsoleWrite("usage: probe.au3 <exe> <log> [steps]" & @CRLF)
    Exit 2
EndIf

Global $targetExe = $CmdLine[1]
Global $logPath   = $CmdLine[2]
Global $steps      = 0
If $CmdLine[0] >= 3 Then $steps = Int($CmdLine[3])

Global $log = FileOpen($logPath, 2 + 8)
If $log = -1 Then
    ConsoleWrite("cannot open log" & @CRLF)
    Exit 3
EndIf

_Log("=== probe ===")
_Log("target=" & $targetExe)
_Log("emu=" & $EMU)

If Not FileExists($EMU) Then
    _Log("ERROR: emu8086.exe not found")
    FileClose($log)
    Exit 4
EndIf

_DumpWindows("before")

; emu8086 支持把文件路径作为参数打开（等价于把文件拖到图标上）
Local $cmd = '"' & $EMU & '" "' & $targetExe & '"'
_Log("run: " & $cmd)
Run($cmd)
Sleep(12000)

_DumpWindows("after-launch")

; 尝试找模拟器窗口：标题里带 emulator，或带目标文件名
Local $hEmu = WinWait("emulator", "", 8)
If $hEmu = 0 Then $hEmu = WinWait(StringTrimRight(StringTrimLeft($targetExe, StringInStr($targetExe, "\", 0, -1)), 4), "", 8)
_Log("emulator hwnd=" & $hEmu)

If $hEmu <> 0 Then
    WinActivate($hEmu)
    WinWaitActive($hEmu, "", 5)
    If $steps > 0 Then
        _Log("single-step x" & $steps)
        For $i = 1 To $steps
            Send("{F8}")
            Sleep(60)
        Next
        Sleep(500)
        _DumpWindows("after-step")
    EndIf
EndIf

_Log("=== done, leave app running for screenshot ===")
FileClose($log)
Exit 0

; ---------------------------------------------------------------------
Func _DumpWindows($tag)
    Local $wl = WinList()
    _Log("--- " & $tag & " : visible windows=" & $wl[0][0] & " ---")
    For $i = 1 To $wl[0][0]
        Local $h = $wl[$i][1]
        Local $t = $wl[$i][0]
        If $t = "" Then ContinueLoop
        Local $cls = WinGetClass($h)
        Local $st  = WinGetState($h)
        If BitAND($st, 2) = 0 Then ContinueLoop   ; 不可见就跳过
        Local $pos = WinGetPos($h)
        Local $posStr = "?"
        If IsArray($pos) Then $posStr = $pos[0] & "," & $pos[1] & "," & $pos[2] & "x" & $pos[3]
        _Log(StringFormat("[0x%08X] title=%s class=%s pos=%s", $h, $t, $cls, $posStr))

        Local $names = WinGetClassList($h)
        If $names = "" Then Continue
        Local $arr = StringSplit($names, @CRLF, 1)
        If $arr[0] > 160 Then $arr[0] = 160
        Local $seen = ""
        For $k = 1 To $arr[0]
            Local $cn = $arr[$k]
            If $cn = "" Then ContinueLoop
            Local $txt = ControlGetText($h, "", $cn)
            Local $cpos = ControlGetPos($h, "", $cn)
            Local $cposStr = "?"
            If IsArray($cpos) Then $cposStr = $cpos[0] & "," & $cpos[1] & " " & $cpos[2] & "x" & $cpos[3]
            _Log("    " & $cn & " | " & $cposStr & " | " & StringReplace($txt, @CRLF, "\n") & StringReplace(@CR, "\r", ""))
        Next
    Next
EndFunc

Func _Log($s)
    FileWriteLine($log, $s)
    ConsoleWrite($s & @CRLF)
EndFunc
