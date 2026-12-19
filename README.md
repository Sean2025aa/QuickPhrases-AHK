# 常用语助手 · QuickPhrases AHK

Windows 上的本地常用语工具。把光标放到输入框，按 <kbd>Ctrl</kbd> + <kbd>&#96;</kbd>，在鼠标旁点选一句话，即可填入原位置。多行内容一次粘贴，不会替你按发送键。

**[下载 Windows x64 免安装版](https://github.com/Sean2025aa/QuickPhrases-AHK/releases/latest/download/QuickPhrases-AHK-win-x64.zip)** · [查看发行版本](https://github.com/Sean2025aa/QuickPhrases-AHK/releases) · [使用说明](使用说明.md)

![常用语面板，左侧是分类，右侧可搜索标题和正文](docs/panel.png)

## 第一次使用

1. 把免安装包完整解压到可写的固定目录，双击 **常用语助手.exe**。请将同名脚本和 `lib` 目录留在原处。
2. 在网页、聊天输入框或办公软件中点击要输入的位置。按 **Ctrl + 反引号**，即数字 1 左边的键，无需按 Shift。
3. 输入关键词，可用空格组合搜索分类、标题和正文。单击条目，或用方向键选择后按 Enter。按 Esc 或点击外部取消。

| 操作 | 入口 |
| --- | --- |
| 新建、编辑或移动常用语 | 「新增」，或右键条目选择编辑并更换分类 |
| 删除条目 | 右键条目，选择「删除」并确认 |
| 整理分类 | 左侧「管理」，可新增、重命名或删除空分类 |
| 只管理词库 | 单击系统托盘中的青绿色对话气泡 |
| 自定义快捷键、开机启动 | 右上角「设置」，修改后保存。自启动默认关闭 |
| 导入 TXT 或 Markdown | 「设置」中选择 UTF-8 文件，按文件名创建分类 |

<details>
<summary>查看设置界面与导入示例</summary>

![快捷键、登录时自动启动和本地词库设置](docs/settings.png)

每行一条，标题可省略。`@@` 分隔标题和正文，`<br>` 表示换行。同分类中，标题和正文均相同的条目会跳过。

```text
收到@@收到，谢谢！
跟进@@您好，已收到您的反馈。<br>我会尽快核实并回复。
请稍等，我确认一下。
```

</details>

## 数据与隐私

- 首次运行生成示例。个人内容保存在本机 `data/` 目录，软件不主动上传或同步。换电脑时先退出助手，把 `data/` 复制到新程序目录，然后在新电脑单独开启自启动。
- 词库和备份为明文。工具临时使用剪贴板粘贴，并在内容没有被其他程序更改时尝试恢复。剪贴板历史可能保留文本，请避免用它保存密码等敏感信息。
- 普通输入框需要支持 Ctrl + V。受保护的输入框、管理员权限窗口或拦截粘贴的网站可能无法填入。默认热键可能与其他软件冲突，可在托盘菜单中修改。

## 从源码运行

GitHub 的 **Code → Download ZIP** 只有源码。在 Windows 上安装 [AutoHotkey v2](https://github.com/AutoHotkey/AutoHotkey/releases/tag/v2.0.34)，解压源码后双击 `常用语助手.ahk`。免安装版自带解释器，可直接运行。

用 PowerShell 在仓库根目录执行以下命令检查语法、测试词库。若解释器安装在别处，请调整路径。

```powershell
$ahk = "$env:ProgramFiles\AutoHotkey\v2\AutoHotkey64.exe"
& $ahk /ErrorStdOut=UTF-8 /Validate .\常用语助手.ahk | Out-Host
& $ahk /ErrorStdOut=UTF-8 .\tests\Book.test.ahk | Out-Host
```

测试仅使用 `tests/tmp/` 下的独立数据。要生成免安装包，请使用 PowerShell 7 和[官方 v2.0.34 ZIP 包](https://github.com/AutoHotkey/AutoHotkey/releases/download/v2.0.34/AutoHotkey_2.0.34.zip)。

```powershell
pwsh -File .\scripts\package.ps1 -RuntimeZip .\AutoHotkey_2.0.34.zip
```

打包脚本校验运行时哈希，仅打包明确列出的文件，生成 `dist/QuickPhrases-AHK-win-x64.zip`。发布时同时提供[解释器对应版本源码](https://github.com/AutoHotkey/AutoHotkey/archive/refs/tags/v2.0.34.zip)。

## 许可

助手源码、图标和文档使用 [MIT 许可证](LICENSE)。免安装包中的 `常用语助手.exe` 是原版 AutoHotkey64.exe 改名后的文件，遵循 [AutoHotkey 的原许可](lib/AutoHotkey-LICENSE.txt)。本项目未修改解释器。
