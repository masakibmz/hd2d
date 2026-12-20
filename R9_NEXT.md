# 槐渡问剑 R9 换窗交接

> **2026-12-20 23:56 北京时间更新**　以下三项和追加的 Esc 设置均已完成，Windows 版已重新导出并解压复验。请从 [HANDOFF.md 顶部](HANDOFF.md) 读取实际交付状态、[本次验收记录](制作记录/R9/定版/验收记录.md) 与 [实机图录](实机照片/R9/定版/实机图录.html)。下方保留 23:01 的交接原文，其中的未完成状态、旧计数与试包说明仅供追溯。

记录于 2026-12-20 23:01 北京时间。工程根目录为 `C:\Users\SudaMasaki\Desktop\槐渡问剑`，Godot 4.5.2 Forward+，Windows PowerShell 7。**直接在当前工作树接着改。没有待接管的进程。** 这里大量文件在 Git 中仍为未跟踪状态，保留当前磁盘成果，勿用 git clean、reset 或旧压缩包覆盖。

## 新窗口第一句话可以直接用

> 请先读根目录 R9_NEXT.md 和 HANDOFF.md 顶部，直接继续槐渡问剑 R9。先接入数字 5 武学和普攻第四剑两条真气盾路径，无盾长按永远只有一刃，有盾可蓄三响三刃。把已改好的左右换剑姿势烘回两张 PNG，让发射数和人物出剑数一致。接着按交接清单完成实机截图、回归和性能验证，保留已有美术、音效和其他玩法。旧试包与旧截图不能当成最终结果。

## 1　最新决定，优先于早期的“四键不动”和“随时三响”

用户刚刚在澄清选项里亲自补充了规则，随后要求先写交接文件换窗。此时**尚未实现数字 5、真气盾或三剑门槛**。不要再次询问是否要做盾。

| 条件 | 应有结果 |
|---|---|
| 平常没有真气盾 | 长按左键或 R 任意久都只能蓄一响、发一刃。不能响三次再只砍一次。短按仍然普攻。 |
| 路径一 | 主键区数字 **5** 施放对应武学，打完后立即可接蓄力三响。参考为「出畏之」接两次「执讯连连」完成后获得真气盾。 |
| 路径二 | 普攻仍是 **四连斩**。第四剑打完也获得真气盾，同样可以接三响三剑。两条路径各自成立。 |
| 有真气盾 | 可以继续蓄第二、第三响。沿用每响一刃、提前松手按已蓄段数出刃，满蓄才有第三大刃。各刃独立出手、飞行、命中。 |

**解读边界**　用户语音识别中“虚拟”“键起”“蒸汽盾”分别指蓄力、剑气、真气盾。数字 5 是武学热键。当前工程没有绑定数字 4 的战斗技，`code/chronicle.gd` 的 1–4 是卷册选项，请勿替换。现有 Shift 后左键「流云贯日」另有用途，保留。具体武学名的语音有误识，数字 5、平常一刃及两个解锁入口确定。建议按参考做独立的 5 键武学连招，三段完成授盾。连按或连段输入窗口、盾量、起手锁定资格或按实时盾计时、是否消耗等尚未指定，合理取值后在最终说明中交代。按“打完”优先在最后一剑实际出招时授盾，不能按下就授盾，途中取消不能白拿。盾需有实际防护和克制的可读反馈。参考时长 3 秒，勿擅称用户指定了具体数值。

**已看过的参考**　[技能展示约 8–12 秒看普攻](https://www.bilibili.com/video/BV1eKnoeZE7k/?t=8)、[约 15 秒听蓄力](https://www.bilibili.com/video/BV1eKnoeZE7k/?t=15)、[约 39–41 秒看三剑和护盾](https://www.bilibili.com/video/BV1eKnoeZE7k/?t=39)。背面看先右上展开，再转腰向另一侧回扫，最后稍顿沉肩反向斜压。[招式说明](https://piglife.tw/where-winds-meet/martial-arts/10102/) 和 [三段武学与盾内蓄力说明](https://www.taptap.cn/moment/627686794288171815) 支持参考武学授盾链。普攻第四剑授盾是用户明确新增的项目规则。动作借鉴节奏，角色和特效均使用本项目原创素材。

## 2　下一步按这个顺序做

1. **战斗逻辑和按键**。先读 [ferry.gd](code/ferry.gd) 的输入分发、[sword_intent.gd](code/sword_intent.gd) 的按压与缓冲、[cast.gd](code/cast.gd) 的 `command`、`_light`、`_begin_form`、`_cut`、`_incoming`、`_discharge`、`_charge_value` 和 `while charge<3`。此刻无条件可蓄三响。统一约束计时、音效、进度、姿势、发射，处理无盾长按不发呆、受击、过期、取消、切图、重开、失焦和暂停。不要沿用无盾可三响的旧测试断言。给新技能单独的状态或明确映射，注意现有 HIT / STEP / HARM 等数组的有效索引。同步 [duel_hud.gd](code/duel_hud.gd)、[ink.gd](code/ink.gd)、[卷册](data/卷册.json)、[木桩教学](data/文案剧本.json) 与操作说明，沿用原 UI。训练木桩、实战都应可练两条路线。
2. **把新版动作接完**。[poses.mjs](tools/sprites/poses.mjs) 在 22:57 已改好 release、settle、rise、return、drive、moon 等姿势。两张 PNG 仍为 22:08 版。已用 check.mjs 重绘检查 1,110 帧，0 个基线、越界或动作内重复错误。[主角换剑](制作记录/R9/换窗留档/主角三剑.png) · [沈霜换剑](制作记录/R9/换窗留档/沈霜三剑.png) · [普攻侧面](制作记录/R9/换窗留档/普攻侧面.png) 是离线预览，三剑图从上到下为侧、正、背。检查背面第二剑是否被发尾遮掉，视需要调整 [paint.mjs](tools/sprites/paint.mjs) 的剑锋涂抹与层次，再执行下方烘焙命令。
3. **挥几剑就放几刃**。[fighter.gd](code/fighter.gd) 的 `_release(since,face,beats)` 当前无条件走完 1、2、3。增加参数用主角本次锁定的 `int(c.charge_echo)`，沈霜单发给 1。单发第一剑后接 rise 收势，两发第二剑后接 return 收势或画专用过渡，三发再压出第三剑接 settle。不要用正在衰减的 UI 值。保持 `CHIMES=[.396,.806,1.219]` 与发射计时分开。[sword_waves.gd](code/sword_waves.gd) 中 `BEATS=[0,.064,.143]`，松手后第 95、159、238 毫秒离剑，间隔 **64、79 毫秒**，命中顿帧按战斗时钟冻结。三发分别以 14.8、14.05、13.45 飞行。已处理蓄力远处目标松手转向的问题，保留 `WAVE_AIM`。
4. **重跑验收**。修改 [clockwork.gd](tools/verify/clockwork.gd)、[shots.gd](tools/verify/shots.gd)、[movie.gd](tools/verify/movie.gd)、[visible.gd](tools/verify/visible.gd)、[journey.gd](tools/verify/journey.gd)、[performance.gd](tools/verify/performance.gd) 中依赖无条件三响的场景。走真实按键演示两条路径，补无盾久按、途中取消、过期、携盾提前松手 1/2/3 发、第四剑获得盾后立即按住、受击吸收、沈霜只出一剑等检查。放慢审阅普攻连招与三刃的身体方向，核对释放帧、音效和实际碰撞。补正背侧三剑换势及护盾前后截图。更新 [plates.ps1](tools/verify/plates.ps1) 和 [HANDOFF.md](HANDOFF.md)。
5. **再考虑发行**。旧 `build/R9` 是 22:21 的试包，连新版剑鸣也没有。若继续交付 Windows 版，先更新说明，再导出、校验 ZIP、解压重测。当前仅 R8 有上次完整交付。保留 R8。不要将试包标为定版。

## 3　已经完成并应保留的内容

- [cast.gd](code/cast.gd) 两名战斗角色均用 [fighter.gd](code/fighter.gd) 继承 AnimatedSprite3D，战斗时钟离散选帧，受击停顿、遮挡轮廓、闪白、脚底阴影、倒影与残影共用图集。旧 paper_body、sword_body 等放在 [退役目录](制作记录/R9/退役/)。场景中的水面、取景用 SubViewport 仍需要。
- [主角 PNG](assets/sprites/hero/hero_wuxia.png) · [主角 SpriteFrames](assets/sprites/hero/frames.tres) · [沈霜 PNG](assets/sprites/rival/rival_wuxia.png) · [沈霜 SpriteFrames](assets/sprites/rival/frames.tres)。各自 `layout.json` 为帧清单。每人 35 行 × 三方向，共 105 动画、555 张有效帧。单格 128×128，透明图 3072×4480，正、侧、背起始列 0、8、16，左向水平翻转。脚底锚点 (64,93)，最低不透明行 92。每帧 12 个数记录剑柄、剑尖、副手、双脚和胯的位置。同版式外部换图用 [换图后导入.cmd](tools/sprites/换图后导入.cmd)。外部换图后不要误跑 bake 覆盖画稿，手位变化时同步锚点。
- [stride.gd](code/stride.gd) 已取消硬钉脚，八帧小步、两帧收步、八帧跑步、五帧急停或折返，步态随移动距离采样。正常步行 2.1 米/秒，双脚开合不超过 10 像素，抬脚约 2 像素。用户最新步态偏好优先，允许轻微视觉过渡。
- 普攻每段 4 帧爆发 + 4 帧可取消收招，轻斜挑、反斜劈、半步低刺、拧腰满月重斩。第四击加强顿帧与击退。下一段、E、Shift 能取消收招。蓄力用 6 关键帧穿插 6 过渡帧，满蓄 2 帧循环。三响时侧面握剑手横向位置为 15、9、3。闪避、突刺、架剑、格挡、太极、受击、气竭与处决都已有帧。
- [ink_blades.gd](code/ink_blades.gd)、[sword_ink.gd](code/sword_ink.gd)、[blade_wash.gdshader](shaders/blade_wash.gdshader) 与 [宣纸纹理](assets/vfx/brush/xuan.png) 已做 7 个预热立体刃面。第一刃冷白飞白卷竹叶，第二刃反斜飞墨金点，第三刃长尾墨云、贴地金红碎星与命中墨花。已移除 scythe-reap 的战斗复用。留住既有 pixelfx 池、卸势与处决特效。
- [temper.py](tools/audio/temper.py) 已用 3 次独立的真实钢刃碰撞原速重剪 `assets/audio/sfx/chime1_01.wav` 至 `chime3_01.wav` 并导入。旧版相同采样逐级升调已去掉。保留 [soundscape.gd](code/soundscape.gd) 及冷兵器音效。[先旧后新](实机照片/R9/引剑三鸣·先旧后新.wav) · [实机混音](实机照片/R9/引剑三鸣·实机混音.wav) · [录音核验 9/9](制作记录/R9/录音复核.log)。
- 保留现有 HD-2D 场景、宋体、去框界面、剑谱、剧情与其他操作。WASD、城中 Shift 疾跑、试剑坪 Shift 闪避、闪后左键突刺、E 或点右键卸势、长按右键格挡、1/Q 太极、F 交互或处决、B 卷册、Esc 收起、V 取景、Y 晴雨。

## 4　复验入口与历史证据

从项目根目录用 PowerShell 7 执行。先读改动和预览，确认要覆盖生成品后才执行 bake。若任何一步失败先修正再继续。下列为新窗口操作指南，换窗时没有启动这些任务。

```powershell
$env:HDWORK = (Resolve-Path '制作记录/R9').Path
$env:HDSHOTS = (Resolve-Path '实机照片/R9').Path
$g = (Resolve-Path 'engine/Godot_v4.5.2-stable_win64_console.exe').Path
node tools/sprites/check.mjs
node tools/sprites/check.mjs release::1 release::0 release::2
# 预览输出在 $env:HDWORK/inspect.png
node tools/sprites/bake.mjs
& $g --headless --path . --import
& $g --headless --path . --script tools/sprites/inspect.gd
& ./tools/verify/contacts.ps1
& $g --headless --path . --script tools/verify/clockwork.gd
```

实机采集要用有 GPU 的 Forward+。用独立输出目录保留旧图，以下示例只在新规则和拍摄脚本就绪后运行。性能测试单独运行，不同时录制、截图或打包。

```powershell
$base = $env:HDSHOTS
$env:HDSHOTS = Join-Path $base '盾与换剑复验'
New-Item -ItemType Directory -Force -Path $env:HDSHOTS | Out-Null
& $g --path . --position -5200,-4000 --audio-driver Dummy --disable-render-loop --fixed-fps 120 --script tools/verify/shots.gd -- offscreen walk sword duel angles range
& ./tools/verify/plates.ps1 -Root $base -Shots $env:HDSHOTS
$env:HDSHOTS = $base
$env:HDWORK = Join-Path (Resolve-Path '制作记录/R9').Path '盾与换剑长测'
New-Item -ItemType Directory -Force -Path $env:HDWORK | Out-Null
& $g --path . --position -5200,-4000 --script tools/verify/performance.gd -- soak book
```

- 上一阶段 [时序回归](制作记录/R9/clockwork.log) 30/60/120/144/240 Hz 共 12,462 项通过，[同场](制作记录/R9/同场检查/visible.log) 370 项通过，[章节](制作记录/R9/章节回归/journey.log) 83 项通过。这些通过记录都在新换势和新机制之前。
- [实机照片](实机照片/R9/) 有 173 张原图、两名角色总览、01–07 对照图与 [有声录像](实机照片/R9/槐渡问剑·无名剑法与轻步.mp4)。已经审阅过内收、三刃飞行与命中、步行收步、普攻爆发与收势、四向闪避、架剑接锋。新版需重新截取并核对，尤其是护盾的两个来源、常态一刃、受盾三刃与背面换势。录像用 movie.gd 的 60 FPS 引擎混音，encode.ps1 转码，audible.py 检查实际声音。若改章节，连同音频核验同步更新。保留了 [图录草稿](制作记录/R9/换窗留档/实机图录草稿.html.txt)，只有部分 HTML 和样式，属可选工作。
- 1920×810、RTX 5060、Forward+。[早期试包](制作记录/R9/发行长测/performance.log) 平均 143.29 FPS，P99 8.636 ms，最长 20.239 ms，4 帧超过 16.67 ms。[后一次工程长测](制作记录/R9/工程终测/performance.log) 平均 136.79 FPS，P99 15.656 ms，最长 49.875 ms，129 帧超过 16.67 ms。**还不能声称全程 100+ 或零掉帧**。继续查练剑区抖动、预热和渲染等待，分别报告真实帧时间、最低滚动秒帧率、错误与实测环境。stats.py 需要纳入新目录。
- 导出命令为 `& $g --headless --path . --export-release Windows 'build/R9/槐渡问剑.exe'`。先更新包内说明和资源，再用 [package.py](tools/verify/package.py) 校验压缩包，最后在解压版本用独立测试存档跑同场、章节、时序和长测，写实测结果回 HANDOFF.md。
- 交接保障包括 [R9 改动前备份](制作记录/R9/改动前.zip)、[换剑姿势调整前副本](制作记录/R9/改剑势前/) 和 [本次换窗源码快照](制作记录/R9/换窗留档/源码快照.zip)。后者只收录关键源码、脚本、精灵表和新音效以便对比，完整工程仍在原目录。
