# 槐渡问剑 · R15 接手

**当前版本是 R14「听鸣」，下一轮是 R15。** 双手架剑、站姿、围剑和收式都已进入游戏，已推送到 [GitHub 的 main 分支](https://github.com/masakibmz/hd2d/tree/main)。用户尚未指定 R15 的第一项改动。按新窗口收到的要求继续。

## 每个新窗口都要执行

**用户已明确授权并要求，每完成一项独立修改就提交并推送到 GitHub。** 详见 [AGENTS.md](AGENTS.md)。验收后按路径暂存，检查差异，执行 `git commit` 和 `git push`，再核对远端分支已包含该提交。代码、资产、文档和交接都适用。禁止强推或覆盖别人的改动。推送受阻要保留本地提交，明确报告未同步的哈希和原因。将来更换交接文件时，也要把这条规则带过去。

1. 先检查 `git status -sb` 和 `git branch -vv`。当前仓库是 `masakibmz/hd2d`，当前分支是 `main`。换机时保护已有改动，干净的 main 分支可用 `git pull --ff-only origin main` 同步。
2. 先看[收剑慢放对照](实机照片/R14_听鸣/收剑对照.html)，再看[实机图录](实机照片/R14_听鸣/听鸣实机.html)和 [R14 操作与验收](R14_听鸣.md)。这些离线页已入库，拉取后可直接打开。用户试剑可双击 [R14 听鸣练习](R14_听鸣练习.cmd)。开发验收保持后台运行。
3. 用户描述的常是直观感受。先复现，独立判断，再说明原因和取舍。上次用户说角色像变小了，同机位检查后发现是收脚和放剑在同一帧突变。不要仅凭观感调整模型比例。

## R14 交接点

| GitHub 提交 | 内容 |
| --- | --- |
| [fbf07b3](https://github.com/masakibmz/hd2d/commit/fbf07b3) | 逐项提交、推送和核验的长期规则 |
| [9141bc7](https://github.com/masakibmz/hd2d/commit/9141bc7) | [双手架剑人偶](制作记录/听鸣蓄势/听鸣蓄势·人偶.html)，供转动视角核对姿势 |
| [ba4d650](https://github.com/masakibmz/hd2d/commit/ba4d650) | [四向动态](制作记录/听鸣蓄势/听鸣蓄势·四向动态.html)、[透明帧包](制作记录/听鸣蓄势/听鸣·双手架剑_游戏帧.zip)和生成源码 |
| [7fc786b](https://github.com/masakibmz/hd2d/commit/7fc786b) | 正式游戏接入、练习入口、收步落剑和专项测试 |
| [f1dfe21](https://github.com/masakibmz/hd2d/commit/f1dfe21) | 默认与流畅两档实机图录、收式对照、采集与生成工具 |

最后一项修正是三剑回锋后的放剑衔接。两档 R14 专项各通过 8,420 项，破风声音回归通过 359 项。正式图集与帧包逐像素核对了 480 帧及 2,880 个定位点，收式末帧与四向三剑待机首帧均一致。尚未收到用户对新版收剑的进一步反馈，未打包发布。

## 已确认的取舍

- 双手同握剑柄。右手近格、右肘下沉，左手近柄尾、左肘外架。原图视角有遮挡。不能退回旧版的左手剑指。双脚从起势到第三斩站稳，收剑时依次换脚，保留膝盖、靴口和脚尖的分离。看动作要检查整个过程。
- 三把灵剑与手里实剑分开。休息时对称背负，蓄势沿弧线离背，逐刃点亮。青萍青绿、玄岳淡金、残红绯红。不要恢复手连到灵剑的细线。原有两响、三刃资格、出剑时点与去回判定见 R14 记录。
- 听鸣使用真实发射、折返和碰撞。踏浪追斩复用可见剑位，回旋不增加伤害。用户反馈三剑回来放下动作时像变小了。同机位复查确认是宽步突然切换到窄站姿。已将收式从 5 帧细分为 13 帧，仍为 528 毫秒，可立即打断。见[收剑对照](实机照片/R14_听鸣/收剑对照.html)。正式图集现在每方向 40 帧，20 列，两行一组。
- 用户曾关注起手、连续攻击停顿和转招衔接。若要继续调手感，优先对比挥空、近桩、远桩、连续再蓄和追斩接普攻，分开观察角色动画与战斗顿帧。任何伤害、取消窗口或打击时序变动都需明确说明。旧 [R13_NEXT](R13_NEXT.md) 用于回溯，里面的接入前状态和旧帧数已经过时。

## 改动位置

- [像素动作](tools/sprites/tingming.mjs) 的 `recoverTimes`、`relax` 和 `readyBridge` 控制放剑。0–26 帧保持原有起势、蓄满和三斩，27–39 帧收式，最后接持剑待机第 0 帧。[游戏选帧](code/fighter.gd)读取[定位与时间数据](assets/sprites/tingming/points.tres)，[战斗时钟](code/cast.gd)负责让新输入中断收式。
- [三剑运动](code/returning_swords.gd)、[剑光](code/sword_ink.gd)和[剑身着色器](shaders/cold_steel.gdshader)控制显示。[听鸣判定](code/sword_waves.gd)和[踏浪追斩判定](code/sword_flight.gd)各自独立。实战按命中距离回锋，离线看样只演示固定弧线。
- 独立帧包与正式图集的朝向顺序不同。帧包看 [layout.json](制作记录/听鸣蓄势/双手架剑帧/layout.json)，顺序为西、东、南、北。正式图集按每把剑的南、东、北、西排列，左向不再由游戏二次翻转。

## 重建和检查

正常玩只需 Godot 4.5.2 标准版和项目里的正式资源。引擎目录 `engine/`、导入缓存 `.godot/`、本机依赖和 `build/` 不随 Git 同步。换机可将标准版的两个 Windows 引擎程序放进 `engine/`，或用当地 Godot 打开 `project.godot`。启动脚本会检查图集缓存。

改美术时用 Node.js 24、Chrome 和 playwright。运行 `node tools/sprites/tingming-game.mjs` 只写独立的三份正式资源，之后用 Godot 后台导入。不要用旧的主角烘焙脚本覆盖图集。独立人偶工具不参与游戏构建。帧包用 `node tools/sprites/tingming-sheet.mjs` 生成，另需 pngjs。注意检查 `制作记录/` 与 `实机照片/` 中的新增文件，这两个目录默认忽略；只将本次确实要交付的文件按路径加入版本库。

开发测试全程后台，不抢焦点，不读写正式存档与设置。先为测试进程设置独立的 `HDWORK`、`HDSHOTS`、`APPDATA`，每次采集使用新目录。在项目根目录运行以下命令，Godot 使用隐藏进程。默认和流畅的截图分目录保存。

```powershell
$engine = (Resolve-Path 'engine/Godot_v4.5.2-stable_win64.exe').Path
$work = Join-Path (Get-Location) ('build/check-' + [guid]::NewGuid().ToString('N'))
foreach ($mode in @('quality','lite')) {
    $env:HDWORK = Join-Path $work $mode
    $env:HDSHOTS = Join-Path $env:HDWORK 'shots'
    $env:APPDATA = Join-Path $env:HDWORK 'appdata'
    New-Item -ItemType Directory -Force -Path $env:HDSHOTS,$env:APPDATA | Out-Null
    if (!(Test-Path "$work/.gdignore")) { New-Item -ItemType File -Path "$work/.gdignore" | Out-Null }
    if ($mode -eq 'quality') {
        $import = Start-Process -FilePath $engine -ArgumentList @('--headless','--path','.','--import') -WindowStyle Hidden -Wait -PassThru -RedirectStandardOutput "$env:HDWORK/import.txt" -RedirectStandardError "$env:HDWORK/import-errors.txt"
        if ($import.ExitCode -or (Select-String -Path "$env:HDWORK/import*.txt" -Pattern 'ERROR:' -Quiet)) { throw "Import failed in $env:HDWORK" }
    }
    $env:HD_LITE = if ($mode -eq 'lite') { '1' } else { $null }
    $options = @('--headless','--path','.','--fixed-fps','60','--script','tools/verify/r14.gd','--','--r14-practice',('--'+$mode))
    $p = Start-Process -FilePath $engine -ArgumentList $options -WindowStyle Hidden -Wait -PassThru -RedirectStandardOutput "$env:HDWORK/check.txt" -RedirectStandardError "$env:HDWORK/errors.txt"
    if ($p.ExitCode -or (Get-Item "$env:HDWORK/errors.txt").Length) { throw "Check $env:HDWORK" }
    & .\tools\verify\r12_capture.ps1 -R14
}
node tools/verify/r14_gallery.cjs "$work/quality/shots" "$work/lite/shots"
```

生成图录另需 sharp。若需要新的收剑对照，修改前后分别在独立目录用 `r12_capture.ps1 -Settle` 采集，使用 `node tools/verify/r14_settle.cjs <修改前的HDWORK> <修改后的HDWORK>` 合成，另需 @napi-rs/canvas。已入库的对照页保留 R14 旧版与修正后的画面，换机无需本机临时采集目录就能查看。

后续按改动范围复测 R13 声音、R12 御剑、sky_checks、R10、clockwork 和 settings。检查日志中的脚本及着色器报错，不能只看进程退出码。默认给本地交互图录，不另录视频。
