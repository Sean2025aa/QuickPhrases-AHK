#Requires AutoHotkey v2.0
#SingleInstance Force
#Include lib\Book.ahk
#Include lib\Windows.ahk
#Include lib\Panel.ahk
#Include lib\Dialogs.ahk

SetWorkingDir(A_ScriptDir)
CoordMode("Mouse", "Screen")
Persistent()
try {
    app := PhraseApp(A_ScriptDir, A_Startup)
} catch as err {
    MsgBox("无法启动常用语助手。`n" err.Message "`n`n请检查程序目录是否可写，以及 data 目录中的词库和备份。",
        "常用语助手", "Iconx")
    ExitApp(1)
}
