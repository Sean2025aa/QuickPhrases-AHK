class PhrasePanel {
    __New(root, startupFolder) {
        this.root := root
        this.book := PhraseBook(root "\data")
        this.startup := StartupLink(startupFolder)
        this.shortcut := Shortcut(root "\data", ObjBindMethod(this, "Toggle"))
        this.visible := false
        this.dialog := 0
        this.busy := false
        this.target := 0
        this.category := 0
        this.buttons := Map()
        this.timer := ObjBindMethod(this, "CheckActive")
        this.Build()
        this.Tray()
        OnMessage(0x100, ObjBindMethod(this, "KeyDown"))
        OnMessage(0x20, ObjBindMethod(this, "Cursor"))
        try this.shortcut.Bind(this.shortcut.key, false)
        catch as err {
            this.UpdateKey()
            this.Settings()
            this.Warn(err.Message, this.dialog)
        }
        this.UpdateKey()
    }

    Tray() {
        TraySetIcon(this.root "\lib\phrase.ico")
        tray := A_TrayMenu
        tray.Delete()
        tray.Add("管理常用语", (*) => this.Manage())
        tray.Default := "管理常用语"
        tray.ClickCount := 1
        tray.Add("新增常用语", (*) => this.Edit())
        tray.Add("设置", (*) => this.Settings())
        tray.Add()
        tray.Add("退出", (*) => ExitApp())
    }
    UpdateKey() {
        label := this.shortcut.id ? Shortcut.Label(this.shortcut.key) : "快捷键未注册"
        this.keyText.Text := label
        A_IconTip := "常用语助手  ·  " label
    }
    Action(options, caption, callback) {
        btn := this.panel.AddText(options " +0x300 Center", caption)
        btn.OnEvent("Click", callback)
        this.buttons[btn.Hwnd] := true
        return btn
    }
    Cursor(wp, lp, *) {
        if this.buttons.Has(wp) {
            DllCall("SetCursor", "Ptr", DllCall("LoadCursorW", "Ptr", 0, "Ptr", 32649, "Ptr"))
            return 1
        }
    }
    static Table(g, options, headers) {
        lv := g.AddListView(options " -Multi -Hdr -E0x200 +ReadOnly NoSortHdr LV0x10000", headers)
        DllCall("uxtheme\SetWindowTheme", "Ptr", lv.Hwnd, "Str", "Explorer", "Ptr", 0)
        ; 小图标的高度决定原生列表的行高。
        il := DllCall("comctl32\ImageList_Create", "Int", 1, "Int", Round(32*A_ScreenDPI/96),
            "UInt", 0x20, "Int", 1, "Int", 1, "Ptr")
        lv.SetImageList(il, 1)
        return lv
    }
    Build() {
        g := this.panel := Gui("+AlwaysOnTop -Caption +Border", "常用语助手")
        g.BackColor := "FFFFFF"
        g.SetFont("s11 Bold c123E44", "Microsoft YaHei UI")
        g.AddPicture("x16 y13 w24 h24", this.root "\lib\phrase.ico")
        this.heading := g.AddText("x48 y10 w158 h30 +0x200", "常用语")
        g.SetFont("s10 Norm c46606A")
        this.keyText := g.AddText("x239 y10 w204 h30 Right +0x200", "")
        this.Action("x458 y10 w58 h30 c076C67", "设置", (*) => this.Settings())
        this.Action("x522 y10 w32 h30", "×", (*) => this.Hide()).SetFont("s15")
        g.SetFont("s11 c152F3D")
        this.search := g.AddEdit("x16 y51 w427 h31 -Multi -WantReturn")
        SendMessage(0x1501, 1, StrPtr("搜索标题、正文或分类"), this.search)
        this.search.OnEvent("Change", (*) => this.Refresh())
        this.Action("x453 y51 w99 h31 Background087C74 cFFFFFF", "＋ 新增", (*) => this.Edit())
        g.SetFont("s9 c5A7079")
        g.AddText("x17 y94 w60 h24 +0x200", "分类")
        this.Action("x85 y94 w50 h24 c076C67", "管理", (*) => this.Groups())
        g.AddText("x154 y94 w115 h24 +0x200", "标题")
        g.AddText("x271 y94 w270 h24 +0x200", "内容预览")
        g.AddText("x143 y98 w1 h248 BackgroundE5EBEF")
        g.SetFont("s10 c173745")
        this.cats := PhrasePanel.Table(g, "x12 y121 w127 h227 BackgroundF3F7F7", ["分类"])
        this.cats.ModifyCol(1, 106)
        this.cats.OnEvent("ItemSelect", ObjBindMethod(this, "SelectGroup"))
        this.list := PhrasePanel.Table(g, "x148 y121 w406 h227", ["标题", "正文"])
        this.list.ModifyCol(1, 117)
        this.list.ModifyCol(2, 267)
        this.list.OnEvent("Click", ObjBindMethod(this, "RowClicked"))
        this.list.OnEvent("ContextMenu", ObjBindMethod(this, "Context"))
        g.SetFont("s10 c627880")
        this.empty := g.AddText("x162 y178 w373 h44 Center +0x200 Hidden", "没有匹配的常用语")
        g.AddText("x16 y355 w536 h1 BackgroundE5EBEF")
        g.SetFont("s9 c597079")
        this.count := g.AddText("x17 y361 w109 h27 +0x200", "")
        this.hint := g.AddText("x127 y361 w425 h27 Right +0x200", "")
        g.OnEvent("Escape", (*) => this.Hide())
        g.OnEvent("Close", (*) => this.Hide())
        g.Show("Hide w568 h397")
    }

    Manage() {
        if this.dialog
            return WinActivate(this.dialog.Hwnd)
        this.Show(0)
    }
    Toggle(*) {
        if this.busy
            return
        if this.dialog {
            WinActivate(this.dialog.Hwnd)
            return
        }
        if this.visible
            this.Hide()
        else
            this.Show(InputTarget())
    }
    Show(target) {
        this.target := target
        this.heading.Text := target ? "常用语" : "管理常用语"
        this.hint.Text := target ? "单击填入  ·  右键编辑或删除  ·  Esc 关闭" : "单击编辑  ·  右键更多操作  ·  Esc 关闭"
        this.search.Value := ""
        this.ReloadGroups(0)
        MouseGetPos(&x, &y)
        this.panel.GetPos(, , &w, &h)
        pos := PopupPosition(x, y, w, h)
        this.panel.Show("x" pos.x " y" pos.y)
        this.search.Focus()
        this.visible := true
        this.openedAt := A_TickCount
        SetTimer(this.timer, 100)
    }
    Hide() {
        SetTimer(this.timer, 0)
        this.visible := false
        this.panel.Hide()
        this.target := 0
    }
    CheckActive(*) {
        if this.visible && !this.busy && !this.dialog && (A_TickCount - this.openedAt > 180)
            && !WinActive(this.panel.Hwnd)
            this.Hide()
    }
    ReloadGroups(category) {
        this.category := Min(category, this.book.groups.Length)
        this.cats.Opt("-Redraw")
        this.cats.Delete()
        this.cats.Add("", "全部")
        for group in this.book.groups
            this.cats.Add("", group.name)
        this.cats.Modify(this.category + 1, "Select Focus Vis")
        this.cats.Opt("+Redraw")
        this.Refresh()
    }
    SelectGroup(ctrl, row, selected) {
        if selected && row && this.category != row-1 && ctrl.GetNext() = row {
            this.category := row-1
            this.Refresh()
        }
    }
    Refresh() {
        this.rows := this.book.Search(this.category, this.search.Value)
        this.list.Opt("-Redraw")
        this.list.Delete()
        for ref in this.rows {
            text := RegExReplace(SubStr(ref.item.body, 1, 200), "\s+", " ")
            label := ref.item.title != "" ? ref.item.title : this.book.groups[ref.group].name
            this.list.Add("", label, text)
        }
        if this.rows.Length
            this.list.Modify(1, "Select Focus Vis")
        this.list.Opt("+Redraw")
        this.empty.Text := this.search.Value = "" ? "点击「新增」添加第一条常用语" : "未找到匹配的常用语"
        this.empty.Visible := !this.rows.Length
        this.list.Visible := !!this.rows.Length
        this.count.Text := "共 " this.rows.Length " 条"
    }
    KeyDown(vk, lp, msg, hwnd) {
        if !this.visible || this.dialog || this.busy || !WinActive(this.panel.Hwnd)
            return
        if hwnd != this.list.Hwnd && hwnd != this.search.Hwnd && hwnd != this.cats.Hwnd
            return
        row := this.list.GetNext()
        switch vk {
            case 13:
                if row && !(lp & 0x40000000)
                    SetTimer(ObjBindMethod(this, "RowClicked", this.list, row), -1)
                return 0
            case 38, 40:
                if hwnd = this.search.Hwnd && this.rows.Length {
                    row := Max(1, Min(this.rows.Length, row + (vk = 38 ? -1 : 1)))
                    this.list.Modify(row, "Focus Select Vis")
                    return 0
                }
            case 113:
                if row
                    this.Edit(this.rows[row])
                return 0
        }
    }
    RowClicked(ctrl, row) {
        if !row || !this.visible || this.busy || this.dialog || !this.rows.Has(row)
            return
        ref := this.rows[row]
        if !this.target
            return this.Edit(ref)
        if !WinActive(this.panel.Hwnd)
            return
        this.busy := true
        try {
            target := this.target
            this.Hide()
            target.Paste(ref.item.body)
        } catch as err {
            TrayTip(err.Message, "常用语助手", 2)
        } finally this.busy := false
    }
    Context(ctrl, row, isRightClick, x, y) {
        if !row || !this.rows.Has(row)
            return
        ref := this.rows[row]
        menuObj := Menu()
        menuObj.Add("编辑 / 移动分类", (*) => this.Edit(ref))
        menuObj.Add("删除", (*) => this.DeletePhrase(ref))
        this.busy := true
        try menuObj.Show()
        finally this.busy := false
    }
    DeletePhrase(ref) {
        this.busy := true
        try {
            this.panel.Opt("+OwnDialogs")
            label := ref.item.title != "" ? ref.item.title : SubStr(ref.item.body,1,36)
            if MsgBox("确定删除「" label "」吗？", "删除常用语", "YesNo Default2 Icon?") = "Yes" {
                this.book.Change("Remove", ref)
                this.Refresh()
            }
        } catch as err {
            this.Warn(err.Message, this.panel)
        } finally this.busy := false
    }
    Warn(message, owner) {
        owner.Opt("+OwnDialogs")
        MsgBox(message, "常用语助手", "Icon!")
    }
}
