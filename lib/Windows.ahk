; Windows 热键控件和 RegisterHotKey 的修饰键位序不同。
class Shortcut {
    static defaultKey := 0x02C0  ; HOTKEYF_CONTROL + VK_OEM_3
    __New(folder, callback) {
        this.file := folder "\快捷键.txt"
        this.id := 0
        this.key := Shortcut.defaultKey
        if FileExist(this.file) {
            value := Trim(FileRead(this.file, "UTF-8"), " `t`r`n")
            if IsInteger(value) && value > 0 && value <= 0xFFF
                this.key := Integer(value)
        }
        this.callback := callback
        this.handler := ObjBindMethod(this, "Receive")
        OnMessage(0x312, this.handler)
        OnExit(ObjBindMethod(this, "Dispose"))
    }
    static Label(key) {
        vk := key & 255
        name := vk = 0xC0 ? Chr(96) : GetKeyName(Format("vk{:02X}", vk))
        if StrLen(name) = 1
            name := StrUpper(name)
        return (key & 512 ? "Ctrl + " : "") (key & 1024 ? "Alt + " : "")
            . (key & 256 ? "Shift + " : "") name
    }
    Bind(key, persist := true) {
        if this.id && this.key = key
            return
        vk := key & 255
        flags := (key >> 8) & 7
        if !vk || (!flags && !(vk >= 112 && vk <= 134))
            throw Error("请按下组合键，例如 Ctrl + Q，或单独使用功能键。")
        if (flags = 2 && vk = 0x56) || vk = 123
            throw Error("Ctrl + V 用于粘贴，F12 为系统保留键，请选择其他组合。")
        mods := ((flags & 4) >> 2) | (flags & 2) | ((flags & 1) << 2) | 0x4000
        newId := this.id = 0x4D11 ? 0x4D12 : 0x4D11
        ; 先注册新键，注册或保存失败时旧键仍然可用。
        if !DllCall("RegisterHotKey", "Ptr", A_ScriptHwnd, "Int", newId, "UInt", mods, "UInt", vk)
            throw Error(Shortcut.Label(key) " 已被占用或无法注册，请换一个组合。")
        try {
            if persist
                WriteLocal(this.file, String(key))
        } catch as err {
            DllCall("UnregisterHotKey", "Ptr", A_ScriptHwnd, "Int", newId)
            throw err
        }
        this.Dispose()
        this.id := newId
        this.key := key
    }
    Dispose(*) {
        if this.id
            DllCall("UnregisterHotKey", "Ptr", A_ScriptHwnd, "Int", this.id)
        this.id := 0
    }
    Receive(id, lParam, msg, hwnd) {
        if hwnd = A_ScriptHwnd && id = this.id {
            this.callback.Call()
            return 0
        }
    }
}

class StartupLink {
    __New(directory) {
        this.path := directory "\常用语助手.lnk"
    }
    Enabled() {
        if !FileExist(this.path)
            return false
        FileGetShortcut(this.path, &target, , &args)
        return target = A_AhkPath && args = '"' A_ScriptFullPath '"'
    }
    Set(enable) {
        if FileExist(this.path) && !this.Enabled() {
            if !enable
                return
            throw Error("启动文件夹中已有其他同名快捷方式，请先检查。")
        }
        if enable {
            FileCreateShortcut(A_AhkPath, this.path, A_ScriptDir, '"' A_ScriptFullPath '"',
                "常用语助手", A_ScriptDir "\lib\phrase.ico")
        } else if this.Enabled()
            FileDelete(this.path)
    }
}

class InputTarget {
    __New() {
        this.hwnd := WinExist("A")
        this.pid := this.hwnd ? WinGetPID(this.hwnd) : 0
        this.focus := this.hwnd ? this.FocusedControl() : 0
    }
    FocusedControl() {
        thread := DllCall("GetWindowThreadProcessId", "Ptr", this.hwnd, "Ptr", 0, "UInt")
        info := Buffer(24 + 6 * A_PtrSize, 0)
        NumPut("UInt", info.Size, info)
        if thread && DllCall("GetGUIThreadInfo", "UInt", thread, "Ptr", info)
            return NumGet(info, 8 + A_PtrSize, "Ptr")
        return 0
    }
    IsActive() {
        return this.hwnd && WinActive("ahk_id " this.hwnd " ahk_pid " this.pid)
            && (!this.focus || this.FocusedControl() = this.focus)
    }
    Paste(content) {
        if !this.hwnd || !WinExist("ahk_id " this.hwnd " ahk_pid " this.pid)
            throw Error("原窗口已关闭，已取消填入。")
        ; 隐藏弹窗后通常会自动回到原窗口。若用户已切走，绝不抢回前台。
        if !WinWaitActive("ahk_id " this.hwnd, , 0.45) || !this.IsActive()
            throw Error("输入位置已改变，请在目标输入框重新打开常用语。")
        for key in ["Ctrl", "Alt", "Shift", "LWin", "RWin", "Enter"]
            if !KeyWait(key, "T0.7")
                throw Error("请松开按键后重试。")
        saved := ClipboardAll()
        if !this.IsActive()
            throw Error("输入位置已改变，已取消填入。")
        seq := 0
        try {
            A_Clipboard := StrReplace(content, "`n", "`r`n")
            seq := DllCall("GetClipboardSequenceNumber", "UInt")
            if !ClipWait(0.4) || !this.IsActive() || seq != DllCall("GetClipboardSequenceNumber", "UInt")
                throw Error("剪贴板或输入位置发生变化，已取消填入。")
            ; Ctrl+V 一次粘贴整段，多行文本也不模拟 Enter。
            SendInput("^v")
            Sleep(260)
        } finally {
            if seq && seq = DllCall("GetClipboardSequenceNumber", "UInt")
                A_Clipboard := saved
        }
    }
}

PopupPosition(x, y, w, h) {
    preferred := MonitorGetPrimary()
    loop MonitorGetCount() {
        MonitorGet(A_Index, &l, &t, &r, &b)
        if x >= l && x < r && y >= t && y < b {
            preferred := A_Index
            break
        }
    }
    MonitorGetWorkArea(preferred, &l, &t, &r, &b)
    offset := Round(12 * A_ScreenDPI / 96)
    px := x + offset + w <= r ? x + offset : x - w - offset
    py := y + offset + h <= b ? y + offset : y - h - offset
    return {x: Max(l, Min(px, r - w)), y: Max(t, Min(py, b - h))}
}
