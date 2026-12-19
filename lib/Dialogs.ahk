class PhraseApp extends PhrasePanel {
    NewDialog(title) {
        if this.dialog {
            WinActivate(this.dialog.Hwnd)
            return 0
        }
        if this.visible
            this.panel.Opt("+Disabled")
        d := this.dialog := Gui("+AlwaysOnTop -MaximizeBox -MinimizeBox +Owner" this.panel.Hwnd, title)
        d.BackColor := "FFFFFF"
        d.SetFont("s10 c173745", "Microsoft YaHei UI")
        d.OnEvent("Close", (*) => this.Dismiss())
        d.OnEvent("Escape", (*) => this.Dismiss())
        return d
    }
    Dismiss(*) {
        d := this.dialog
        if this.visible
            this.panel.Opt("-Disabled")
        this.dialog := 0
        d.Destroy()
        if this.visible {
            WinActivate(this.panel.Hwnd)
            this.search.Focus()
        }
    }
    Edit(ref := 0) {
        if !(d := this.NewDialog(ref ? "编辑常用语" : "新增常用语"))
            return
        group := ref ? ref.group : Max(1, this.category)
        d.AddText("x18 y16 w276 h22", "标题（可选）")
        d.AddText("x308 y16 w142 h22", "分类")
        title := d.AddEdit("vPhraseTitle x18 y40 w277 h31 -Multi Limit100", ref ? ref.item.title : "")
        category := d.AddDropDownList("vCategory x308 y40 w154 R9 Choose" group, this.book.Names())
        d.AddText("x18 y85 w442 h23", "正文")
        body := d.AddEdit("vBody x18 y109 w444 h182 Multi WantReturn +VScroll", ref ? ref.item.body : "")
        d.AddText("x18 y307 w237 h32 +0x200 c61727B", "支持多行，保留空格和换行")
        d.AddButton("x274 y307 w88 h32", "取消").OnEvent("Click", ObjBindMethod(this, "Dismiss"))
        d.AddButton("vSave x374 y307 w88 h32 Default", "保存").OnEvent("Click", SaveItem)
        d.Show("w480 h356")
        if !ref
            body.Focus()
        SaveItem(*) {
            try {
                dest := this.book.Change("Put", ref, category.Value, title.Value, body.Value)
                if this.visible {
                    this.search.Value := ""
                    this.ReloadGroups(dest)
                }
                this.Dismiss()
            } catch as err {
                this.Warn(err.Message, d)
            }
        }
    }

    Groups() {
        if !(d := this.NewDialog("分类管理"))
            return
        lv := d.AddListView("vCategories x16 y16 w366 h174 -Multi NoSortHdr +ReadOnly", ["分类名称", "条数"])
        lv.ModifyCol(1, 260)
        lv.ModifyCol(2, "81 Right")
        d.AddText("x16 y204 w363 h22", "分类名称")
        name := d.AddEdit("vGroupName x16 y228 w366 h30 -Multi Limit40")
        d.AddButton("vAdd x16 y273 w85 h32", "新增").OnEvent("Click", (*) => Update("AddGroup"))
        d.AddButton("vRename x109 y273 w85 h32", "重命名").OnEvent("Click", (*) => Update("Rename"))
        d.AddButton("vDelete x202 y273 w85 h32", "删除").OnEvent("Click", (*) => Update("RemoveGroup"))
        d.AddButton("x297 y273 w85 h32", "完成").OnEvent("Click", ObjBindMethod(this, "Dismiss"))
        lv.OnEvent("ItemSelect", Selected)
        Fill(Max(1, this.category))
        d.Show("w398 h321")
        Selected(ctrl, row, selected) {
            if selected && row && lv.GetNext() = row
                name.Value := lv.GetText(row)
        }
        Fill(i) {
            lv.Delete()
            for group in this.book.groups
                lv.Add("", group.name, group.items.Length)
            lv.Modify(i, "Select Focus Vis")
            name.Value := this.book.groups[i].name
        }
        Update(action) {
            i := lv.GetNext()
            try {
                if action = "AddGroup"
                    next := this.book.Change(action, name.Value)
                else {
                    if !i
                        throw Error("请先选择一个分类。")
                    if action = "Rename"
                        next := this.book.Change(action, i, name.Value)
                    else {
                        if this.book.groups[i].items.Length
                            throw Error("请先移走或删除分类中的常用语。")
                        d.Opt("+OwnDialogs")
                        if MsgBox("删除分类「" lv.GetText(i) "」？", "分类管理", "YesNo Default2 Icon?") != "Yes"
                            return
                        next := this.book.Change(action, i)
                    }
                }
                Fill(next)
                this.search.Value := ""
                this.ReloadGroups(next)
            } catch as err {
                this.Warn(err.Message, d)
            }
        }
    }

    Settings() {
        if !(d := this.NewDialog("常用语助手设置"))
            return
        d.SetFont("s11 Bold c13454A")
        d.AddText("x20 y16 w380 h26", "呼出快捷键")
        d.SetFont("s10 Norm c203947")
        hk := d.AddHotkey("vKey x20 y49 w266 h31")
        SendMessage(0x401, this.shortcut.key, 0, hk)
        d.AddButton("vDefaultKey x296 y48 w104 h32", "恢复默认").OnEvent("Click",
            (*) => SendMessage(0x401, Shortcut.defaultKey, 0, hk))
        d.SetFont("s9 c58717A")
        d.AddText("x20 y88 w386 h23", "点击输入框，直接按下新组合键。默认键为 Ctrl + 反引号。")
        d.SetFont("s10 c203947")
        autostart := d.AddCheckBox("vStartup x20 y125 w379 h28", "登录 Windows 时自动启动")
        try autostart.Value := this.startup.Enabled()
        d.AddText("x20 y168 w380 h1 BackgroundE4EBEE")
        d.SetFont("s11 Bold c13454A")
        d.AddText("x20 y185 w368 h25", "本地词库")
        d.SetFont("s10 Norm c203947")
        d.AddButton("x20 y218 w145 h32", "导入文本或 Markdown").OnEvent("Click", (*) => this.ImportText(d))
        d.AddButton("x176 y218 w133 h32", "打开词库目录").OnEvent("Click", (*) => Run(this.root "\data"))
        d.SetFont("s9 c58717A")
        d.AddText("x20 y260 w383 h24", "每个文件作为一个分类，仅导入所选文件，保留原文件。")
        d.SetFont("s10 c203947")
        d.AddButton("x215 y302 w87 h33", "取消").OnEvent("Click", ObjBindMethod(this, "Dismiss"))
        d.AddButton("vSave x312 y302 w88 h33 Default", "保存").OnEvent("Click", SaveOptions)
        d.Show("w420 h354")
        hk.Focus()

        SaveOptions(*) {
            try {
                key := SendMessage(0x402, 0, 0, hk)
                this.shortcut.Bind(key)
                this.UpdateKey()
                if this.startup.Enabled() != autostart.Value
                    this.startup.Set(autostart.Value)
                this.Dismiss()
            } catch as err {
                this.Warn(err.Message, d)
            }
        }
    }

    ImportText(d) {
        d.Opt("+OwnDialogs")
        paths := FileSelect("M3", , "选择要导入的 UTF-8 文件", "文本或 Markdown (*.txt; *.md)")
        if !paths.Length
            return
        if MsgBox("将所选 " paths.Length " 个文件立即导入本地词库？`n每行一条，支持 标题@@正文 和 <br> 换行。`n请避免导入密码等敏感信息。",
            "导入常用语", "OKCancel Default2 Icon?") != "OK"
            return
        try {
            count := this.book.Change("Import", paths)
            if this.visible {
                this.search.Value := ""
                this.ReloadGroups(0)
            }
            MsgBox("已新增 " count " 条常用语，同分类的重复内容已跳过。", "导入完成", "Iconi")
        } catch as err {
            this.Warn(err.Message, d)
        }
    }
}
