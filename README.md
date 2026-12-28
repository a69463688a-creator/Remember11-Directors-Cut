# Remember11 · 导演剪辑版攻略

一份可以陪你从第一天读到最后的非官方离线攻略。卡住时只看眼前的一条提示，也可以收起攻略，写下自己的观察。后续内容按你确认的进度开放。

**初次游玩推荐直接下载发行版。** 源码、测试和提交差异中含有完整剧透。

[下载 Windows 免安装版](https://github.com/a69463688a-creator/Remember11-Directors-Cut/releases/download/v1.0.2/Remember11-Directors-Cut-v1.0.2-win-x64.zip)　·　[下载离线网页](https://github.com/a69463688a-creator/Remember11-Directors-Cut/releases/download/v1.0.2/Remember11.html)　·　[全部版本](https://github.com/a69463688a-creator/Remember11-Directors-Cut/releases)

## 第一次使用

1. 在 Windows 10 或 11 的 64 位电脑上，把发行版 ZIP 完整解压到一个新文件夹。请使用发行版中的程序包，GitHub 自动生成的 Source code 是源码。
2. 双击 `Remember11.exe`。第一次打开时，只显示 1 月 11 日，日记和进度为空。
3. 从游戏序章开始。游戏日期变更后再点「下一天」，已到达的日期可以随时回看。游戏内的存档和系统数据仍需自行保存。

桌面版使用 .NET Framework 4.6.2 或更高版本和 Microsoft Edge WebView2 运行时。若环境不支持，也可用现代浏览器打开包内的 `web/Remember11.html`，或单独下载上面的网页文件。阅读正文无需联网。资料链接会在你点击时打开外部网页。

## 进度与分享

- 攻略不读取游戏文件，也不上传日记和推理笔记。
- 桌面版为每个新解压的目录生成独立编号 `lib/copy.id`，内容保存在当前 Windows 用户的 `%LOCALAPPDATA%\Remember11DirectorsCut\Profiles` 下。请保留原文件夹和编号，继续使用同一份程序。目录只读时按路径区分。
- 网页版和桌面版分开保存。网页版按浏览器和文件路径区分记录。移动或改名会切换存档，清理浏览器数据可能丢失记录。请一次只用一个窗口记录。出现暂停保存的提示时，先复制新写的文字另存。
- 想从头开始或分享给朋友，请把原始发行版 ZIP 解压到新目录。覆盖旧文件夹可能沿用旧进度。

### 从旧版升级

- 继续用桌面版时，先退出旧程序，将新版解压到原位置，保留原来的 `lib/copy.id`。不要把已运行过的文件夹重新打包分享。
- 从 v1.0.1 网页升级时，保留文件名和路径，用原浏览器重新打开即可。初见时，日历从上次停留的日期开始接续，之后的日记会在到达相应日期时重新显示。
- v1.0.0 网页在部分浏览器中共用一份记录。新版不会自动载入它。如需接续，请用原浏览器打开新版网页，在翻页或输入文字前展开页面底部的「导入旧版网页记录」，确认后导入。原记录仍会保留。如果已经开始新进度，可以把新版网页复制到另一个新目录，再导入旧记录。

## 从源码构建

使用 Node.js 22.13+ 或 24 LTS。

```sh
npm ci
npm run build
```

输出为 `dist/Remember11.html`。在 Windows x64 上运行 `npm run package:win` 可另外生成便携 ZIP。打包脚本使用 Windows 自带的 .NET Framework C# 编译器，首次构建会从 NuGet 下载固定版本的 WebView2 SDK，并校验 SHA-256。压缩包始终从新建目录生成。

浏览器测试使用 Playwright。首次运行前执行 `npx playwright install chromium`，或用环境变量 `CHROME_PATH` 指定本机 Chrome，然后执行 `npm test`。Windows 版打包后可用 PowerShell 运行 `.\tests\windows.ps1`，检查文件清单、首次启动、保存恢复和不同副本间的隔离。

## 说明与致谢

本项目仅提供攻略和笔记工具，不含游戏本体、原画、音乐或游戏存档。剧情整理参考 Remember11 中文专题站的资料和解析，路线及其他参考来源在攻略内按进度列出。玩家假说与可核对的资料分开标示。

界面使用 Vue 和 Lucide。网页内附相应许可信息。Windows 发行包另附 Microsoft WebView2 组件的许可与声明。
