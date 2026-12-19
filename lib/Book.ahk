; 本地 UTF-8 词库。每次先写同目录临时文件，成功后再替换原文件。
WriteLocal(path, content, backup := false) {
    temp := path ".new"
    stream := FileOpen(temp, "w", "UTF-8")
    try {
        stream.Write(content)
        if !DllCall("FlushFileBuffers", "Ptr", stream.Handle)
            throw OSError()
    } finally stream.Close()
    if FileRead(temp, "UTF-8") !== content
        throw Error("保存后的内容校验失败。")
    if backup && FileExist(path)
        FileCopy(path, path ".bak", 1)
    FileMove(temp, path, 1)
}

class PhraseBook {
    static header := "常用语助手·词库 1"
    __New(folder) {
        DirCreate(folder)
        this.path := folder "\词库.tsv"
        if FileExist(this.path) {
            this.Load()
            return
        }
        if FileExist(this.path ".bak") || FileExist(this.path ".new")
            throw Error("找不到主词库，请先检查同目录下的备份。")
        this.groups := []
        this.AddGroup("日常沟通")
        this.AddGroup("工作回复")
        this.AddGroup("其他")
        this.Put(0, 1, "收到", "收到，谢谢！")
        this.Put(0, 1, "稍等", "请稍等，我确认一下。")
        this.Put(0, 1, "问候", "您好，请问有什么可以帮您？")
        this.Put(0, 2, "跟进", "收到，我会尽快处理，有进展就回复您。")
        this.Put(0, 2, "确认", "麻烦您核对一下，有问题随时联系我。")
        this.Put(0, 2, "已完成", "已处理完成，请查收。")
        this.Save()
    }

    ; 按固定顺序转义，保留正文里的反斜杠、制表符、空行和百分号。
    static Encode(s) => StrReplace(StrReplace(StrReplace(StrReplace(s,
        "%", "%25"), "`t", "%09"), "`r", "%0D"), "`n", "%0A")
    static Decode(s) => StrReplace(StrReplace(StrReplace(StrReplace(s,
        "%0A", "`n"), "%0D", "`r"), "%09", "`t"), "%25", "%")

    Load() {
        lines := StrSplit(RTrim(FileRead(this.path, "UTF-8"), "`r`n"), "`n", "`r")
        if !lines.Length || lines[1] != PhraseBook.header
            throw Error("词库文件格式不正确。")
        this.groups := []
        for n, line in lines {
            if n = 1
                continue
            fields := StrSplit(line, "`t")
            if fields.Length = 2 && fields[1] = "G"
                this.AddGroup(PhraseBook.Decode(fields[2]))
            else if fields.Length = 3 && fields[1] = "P" && this.groups.Length
                this.Put(0, this.groups.Length, PhraseBook.Decode(fields[2]), PhraseBook.Decode(fields[3]))
            else
                throw Error("词库第 " n " 行格式不正确。")
        }
        if !this.groups.Length
            throw Error("词库缺少分类。")
    }

    Save() {
        data := PhraseBook.header "`r`n"
        for group in this.groups {
            data .= "G`t" PhraseBook.Encode(group.name) "`r`n"
            for item in group.items
                data .= "P`t" PhraseBook.Encode(item.title) "`t" PhraseBook.Encode(item.body) "`r`n"
        }
        WriteLocal(this.path, data, true)
    }

    Change(action, args*) {
        try {
            result := this.%action%(args*)
            this.Save()
            return result
        } catch as err {
            this.Load()
            throw err
        }
    }

    Names() {
        names := []
        for group in this.groups
            names.Push(group.name)
        return names
    }

    FindGroup(name) {
        for i, group in this.groups
            if group.name = name
                return i
        return 0
    }

    CheckName(name, current := 0) {
        name := Trim(name)
        if name = "" || RegExMatch(name, "[\r\n\t]") || StrLen(name) > 40
            throw Error("分类名需要 1 至 40 个字符。")
        other := this.FindGroup(name)
        if (other && other != current) || name = "全部"
            throw Error("分类名已使用，请换一个名称。")
        return name
    }

    AddGroup(name) {
        this.groups.Push({name: this.CheckName(name), items: []})
        return this.groups.Length
    }
    Rename(i, name) {
        this.groups[i].name := this.CheckName(name, i)
        return i
    }
    RemoveGroup(i) {
        if this.groups.Length = 1
            throw Error("请至少保留一个分类。")
        if this.groups[i].items.Length
            throw Error("分类中还有常用语，请先移走或删除这些条目。")
        this.groups.RemoveAt(i)
        return Min(i, this.groups.Length)
    }
    Remove(ref) {
        this.groups[ref.group].items.RemoveAt(ref.index)
        return ref.group
    }
    Put(ref, dest, title, body) {
        if Trim(body, " `t`r`n") = ""
            throw Error("请填写常用语正文。")
        item := {title: Trim(title), body: StrReplace(body, "`r`n", "`n")}
        if ref && ref.group = dest
            this.groups[dest].items[ref.index] := item
        else {
            if ref
                this.Remove(ref)
            this.groups[dest].items.Push(item)
        }
        return dest
    }
    Search(category, query) {
        rows := []
        terms := StrSplit(Trim(query), " ")
        for g, group in this.groups {
            if category && category != g
                continue
            for i, item in group.items {
                haystack := group.name "`n" item.title "`n" item.body
                found := true
                for term in terms {
                    if term != "" && !InStr(haystack, term) {
                        found := false
                        break
                    }
                }
                if found
                    rows.Push({group: g, index: i, item: item})
            }
        }
        return rows
    }

    ; 仅解析由用户手动选中的文本文件，不打开链接或本地附件。
    Import(paths) {
        count := 0
        for path in paths {
            SplitPath(path, , , , &name)
            if FileGetSize(path) > 4194304
                throw Error("文件超过 4 MB，请分批导入。")
            g := this.FindGroup(name)
            known := Map()
            if g
                for entry in this.groups[g].items
                    known[entry.title "`n" entry.body] := true
            for line in StrSplit(FileRead(path, "UTF-8"), "`n", "`r") {
                if Trim(line) = "" || RegExMatch(line, "i)^\s*\[[a-z]+://[^\]]+\]\s*$")
                    continue
                pos := InStr(line, "@@")
                title := pos ? Trim(SubStr(line, 1, pos - 1)) : ""
                body := RegExReplace(pos ? SubStr(line, pos + 2) : line, "i)<br\s*/?>", "`n")
                key := title "`n" body
                if Trim(body, " `t`n") = "" || known.Has(key)
                    continue
                if !g
                    g := this.AddGroup(name)
                this.Put(0, g, title, body)
                known[key] := true
                count++
            }
        }
        return count
    }
}
