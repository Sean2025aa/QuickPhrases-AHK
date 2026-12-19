#Requires AutoHotkey v2.0
#NoTrayIcon
#Include ..\lib\Book.ahk

OnError(Fail)
Fail(err, *) {
    FileAppend("FAIL " err.Message "`n" err.Stack "`n", "*", "UTF-8")
    ExitApp(1)
}

Check(condition, label) {
    if !condition
        throw Error(label)
    FileAppend("PASS " label "`n", "*", "UTF-8")
}

Reject(book, action, args*) {
    try book.Change(action, args*)
    catch
        return
    throw Error("应当拒绝 " action)
}

folder := A_ScriptDir "\tmp\" A_NowUTC "-" A_TickCount
book := PhraseBook(folder)
Check(book.Search(0, "").Length = 6, "初始化示例")
Check(book.Search(1, "确认").Length = 1, "分类内搜索")
index := book.Change("AddGroup", "示例分类")
body := "第一行`n`n第二行%0A%25\test`t^!+{Enter} 😀   `n"
book.Change("Put", 0, index, "多行", body)
book := PhraseBook(folder)
Check(book.groups[index].items[1].body == body, "多行、表情、制表符和百分号保存后原样读回")

Reject(book, "AddGroup", "示例分类")
Reject(book, "RemoveGroup", index)
Reject(book, "Put", 0, index, "空内容", " `t`n")
Check(book.groups.Length = 4 && book.Search(index, "").Length = 1, "无效操作不会破坏词库")
book.Change("Rename", index, "分类改名")
Check(book.Search(0, "分类改名 多行").Length = 1, "分类改名和多关键词查询")
book.Change("Put", book.Search(index, "多行")[1], 1, "已移动", body)
Check(!book.Search(index, "").Length && book.Search(1, "已移动 第二行").Length = 1, "编辑和跨分类移动")
book.Change("Remove", book.Search(1, "已移动")[1])
book.Change("RemoveGroup", index)
Check(book.groups.Length = 3 && book.Search(0, "").Length = 6, "删除条目和空分类")
Check(InStr(FileRead(book.path ".bak", "UTF-8"), "分类改名"), "保留上一次保存的备份")

sample := folder "\导入.md"
FileAppend("标题@@正文<br>第二行`n纯文本`n标题@@正文<br>第二行", sample, "UTF-8")
Check(book.Change("Import", [sample]) = 2, "导入文本和 Markdown")
Check(book.Change("Import", [sample]) = 0, "重复导入去重")
Check(book.Search(0, "标题")[1].item.body == "正文`n第二行", "导入保留换行")
ExitApp(0)
