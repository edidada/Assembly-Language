; ---------------------------------------------------------------------
; emu8086 探测脚本（v2：只查候选窗口，避免 WinGetClassList 在大窗口上崩）
; 用法：AutoIt3.exe probe.au3 <exe路径> <日志路径> [单步次数]
; ---------------------------------------------------------------------
#NoTrayIcon
Opt("WinTitleMatchMode", 2)
Opt("SendKeyDelay", 10)

Global $EMU = "C:\emu8086\emu8086.exe"

If $CmdLine[0] < 2 Then Exit 2
Global $targetExe = $CmdLine[1]
Global $logPath   = $CmdLine[2]
Global $steps      = 0
If $CmdLine[0] >= 3 Then $steps = Int($CmdLine[3])

Global $log = FileOpen($logPath, 2 + 8)
Global $base = _BaseName($targetExe)

_Log("=== probe v2 ===")
_Log("target=" & $targetExe)
_Log("basename=" & $base)

If Not FileExists($EMU) Then
    _Log("FATAL: emu8086.exe missing")
    _Close(4)
EndIf

_ListAllWindows("before")

Local $cmd = '"' & $EMU & '" "' & $targetExe & '"'
_Log("run: " & $cmd)
Local $pid = Run($cmd)
_Log("pid=" & $pid & " err=" & @error)
Sleep(6000)
_Log("process running: " & (ProcessExists($pid) <> 0))

_ListAllWindows("after-6s")
Sleep(6000)
_ListAllWindows("after-12s")

_DumpCandidates("after-12s")

Local $hEmu = _FindEmuWindow()
_Log("candidate emulator hwnd=" & $hEmu)
If $hEmu <> 0 Then
    WinActivate($hEmu)
    WinWaitActive($hEmu, "", 5)
    _DumpControls($hEmu, "activated")
    If $steps > 0 Then
        _Log("single-step x" & $steps)
        For $i = 1 To $steps
            Send("{F8}")
            Sleep(40)
            If Mod($i, 20) = 0 Then _DumpControls($hEmu, "step-" & $i)
        Next
    EndIf
EndIf

_Log("=== done ===")
_Close(0)

; ---------------------------------------------------------------------
Func _BaseName($p)
    Local $i = StringInStr($p, "\", 0, -1)
    If $i > 0 Then Return StringTrimRight(StringTrimLeft($p, $i), 4)
    Return StringTrimRight($p, 4)
EndFunc

Func _ListAllWindows($tag)
    Local $wl = WinList()
    _Log("--- " & $tag & " windows=" & $wl[0][0] & " ---")
    For $i = 1 To $wl[0][0]
        Local $t = $wl[$i][0]
        If $t = "" Then ContinueLoop
        Local $h = $wl[$i][1]
        Local $st = WinGetState($h)
        If @error <> 0 Then ContinueLoop
        If BitAND($st, 2) = 0 Then ContinueLoop
        _Log(StringFormat("  hwnd=0x%X class=%s title=%s", $h, WinGetClass($h), $t))
    Next
EndFunc

Func _IsCandidate($title)
    If StringInStr($title, "emu8086") > 0 Then Return True
    If StringInStr($title, "EMU8086") > 0 Then Return True
    If StringInStr($title, $base) > 0 Then Return True
    If StringInStr($title, "mulator") > 0 Then Return True
    Return False
EndFunc

Func _DumpCandidates($tag)
    Local $wl = WinList()
    For $i = 1 To $wl[0][0]
        Local $t = $wl[$i][0]
        If $t = "" Then ContinueLoop
        If Not _IsCandidate($t) Then ContinueLoop
        Local $h = $wl[$i][1]
        Local $st = WinGetState($h)
        If @error <> 0 Then ContinueLoop
        If BitAND($st, 2) = 0 Then ContinueLoop
        _DumpControls($h, $tag)
    Next
EndFunc

Func _FindEmuWindow()
    Local $wl = WinList()
    For $i = 1 To $wl[0][0]
        Local $t = $wl[$i][0]
        If $t = "" Then ContinueLoop
        If Not _IsCandidate($t) Then ContinueLoop
        Local $st = WinGetState($wl[$i][1])
        If @error = 0 And BitAND($st, 2) <> 0 Then Return $wl[$i][1]
    Next
    Return 0
EndFunc

Func _DumpControls($h, $tag)
    Local $title = WinGetTitle($h)
    Local $cls = WinGetClass($h)
    Local $pos = WinGetPos($h)
    Local $posStr = "?"
    If IsArray($pos) Then $posStr = $pos[0] & "," & $pos[1] & " " & $pos[2] & "x" & $pos[3]
    _Log(StringFormat("WINDOW hwnd=0x%X class=%s pos=%s", $h, $cls, $posStr))
    _Log("       title=" & $title)

    Local $t0 = TimerInit()
    Local $names = WinGetClassList($h)
    If @error <> 0 Then
        _Log("       WinGetClassList error=" & @error)
        Return
    EndIf
    Local $arr = StringSplit($names, @CRLF, 1)
    _Log("       controls=" & $arr[0] & " elapsed=" & Round(TimerDiff($t0)) & "ms")
    Local $n = $arr[0]
    If $n > 120 Then $n = 120
    For $k = 1 To $n
        Local $cn = $arr[$k]
        If $cn = "" Then ContinueLoop
        Local $txt = ControlGetText($h, "", $cn)
        Local $cerr = @error
        Local $cpos = ControlGetPos($h, "", $cn)
        Local $cposStr = "-"
        If IsArray($cpos) Then $cposStr = $cpos[0] & "," & $cpos[1] & " " & $cpos[2] & "x" & $cpos[3]
        Local $one = StringReplace($txt, @CRLF, "\n")
        $one = StringReplace($one, @CR, "")
        _Log("       " & $cn & " @" & $cposStr & " err=" & $cerr & " | " & $one)
        If TimerDiff($t0) > 8000 Then
            _Log("       (timeout, stop enumerating)")
            ExitLoop
        EndIf
    Next
EndFunc

Func _Log($s)
    FileWriteLine($log, $s)
    ConsoleWrite($s & @CRLF)
EndFunc

Func _Close($code)
    FileClose($log)
    Exit $code
EndFunc
