# 槐渡问剑 · R16 授剑

**第一阶段已完成，等用户看过[教学试看](实机照片/R16_教学/教学试看.html)后再接入游戏。** [流畅档原图](实机照片/R16_教学/流畅档/)保留原来的教学界面，供对照。[卸势近景](实机照片/R16_教学/卸势近景.png)和[三刃引线](实机照片/R16_教学/三刃引线.png)是本地试看页的画面。此阶段没有导出 Windows 发布包。

**每完成一项独立修改都必须验收、按路径暂存、提交并立即推送 GitHub，再核对对应远端分支。** 先查 `git status -sb`、`git branch -vv`、`git remote -v`。主仓库为 [masakibmz/hd2d](https://github.com/masakibmz/hd2d)，默认 main。不得强推。保护用户未提交改动、正式存档和设置。验收使用独立 APPDATA、HDWORK、HDSHOTS，全程隐藏进程。

## 已进游戏的基线

- `98e5096` 关闭默认开发者权限。R15 配置保存时可能附带默认开启的 developer，旧项不再自动生效。R16 新的主动选择会保存，其他原设置沿用。双档设置各通过 331 项。
- `275b367` [课程](code/lessons.gd)与[战斗](code/cast.gd)已接通。新档进镇先探索，青萍、玄岳、残红均可换。沈霜七课依次练换剑命中、起盾、格挡、卸势、闪避、回送、处决。每过一招自动保存下一项，失误只重练本招。课毕重开正常切磋，落败可以直接再战。
- 正式胜过沈霜才授御剑与三柄灵剑，和开局三把可选佩剑分开。竹牌、回观取拓、断碑对照仍按原路线走。`rubbing_read` 管断碑进度，已取消此处授艺，不加残影剧情。闻砚依次教起落、一刃、三刃、踏浪、开阵追斩收剑。胜负、评级和两人的 `shen_lesson`、`wen_lesson` 分开保存。旧档按竹牌、旧三剑标志及闻砚战绩迁移。
- 复测用下文独立目录与隐藏引擎命令，脚本列表改为 `'r16','r10'`，均只带 `--lite`，不要传练习入口。新档两章 [r16.gd](tools/verify/r16.gd) 571 项、旧档与回剑 [r10.gd](tools/verify/r10.gd) 2631 项通过。正式战节奏未调。

## 第一阶段 · 只在本地页面试玩

打开 HTML，点「键印对照」可并排试看当前出剑键的两种动作。也可直接看[点按与长按循环](实机照片/R16_教学/点按与长按.gif)。切换四个页签，拖动时间轴看同一时刻，点「原景对照」收起教学表现。「镜头跟进」可单独比较远近。选「亲手试招」会在操作点等待输入，便于慢看，不代表游戏放宽判定。键印可用对应键或点画面操作，H 重看残影。按键、看过哪些示范和提示档位只在当前页面内生效。

- 首版试看为 `b3c8643`。本轮重新取景，试剑坪用黄昏，听潮坪用清晨。镜头贴近时保留剑尖与来路，连续操作共用一次推近。键印取现有朱砂纹理，R、E 单画笔势。点按时印面轻弹一次。长按时圆印下沉，金色笔锋随蓄力绕行，合圈便提印放剑。格挡的金圈随接招推进。键印不用方向箭头或“松开”字幕。提示避开剑路。接剑时用原作格挡帧与短促的镜头回震，残影不触发击中表现。
- 残影复用十二招的实机角色帧、握剑点、实剑及背剑逐帧轨迹。对手待机。换剑用两枚独立键帽，避开成对标点夹住汉字。战斗画面不放底部报幕、课目编号或字幕。
- 示范正常播放。用户最新要求是每处需要玩家操作的教学都时缓。试看把镜头推近交手处，操作段用 0.24 倍速度，约 150 毫秒褪色、200 毫秒复色。保持主角、来招和身边键印可见。简略档只保留键印和亮剑，关闭档隐藏提示。原景对照也保留同一动作时钟，方便比较。
- 实测三刃资格按 EDGES 在 0.396、0.806、1.219 秒点亮。音频事件是 NOTES 的 0.655、1.215 秒两响，单刃在 0.396 秒一响。页面使用采样得到的原声和增益，播放速率跟着战斗时钟变化。三次亮剑从实际剑位引金线到手，未补第三个音。不要误把三次亮剑当三次发声。
- 剑谱十三行可左右键或悬停选择，右侧留白播放相应动作，改键在页内同步。上下键留给原有换页。成功时人物旁只留小印与一字反馈。

### 复跑试看

Windows、PowerShell 7、Godot 4.5.2、Node 24、Chrome，需 sharp、playwright-core。沿用本机 build/r15/node_modules，或在外部装依赖并配置 NODE_PATH。先按下方流程后台导入资源。在项目根目录运行下方命令。

```powershell
& ./tools/verify/r16_preview.ps1
```

[采集脚本](tools/verify/r16_sample.gd)在独立进程调用真实战斗循环，采样十二课和四条剑谱补充动作，并以隐藏父窗口拍两张空场和六张流畅档原图。另用默认档在 2560 × 1080 拍两地昼暮空场，[墨色处理](tools/verify/r16_wash.mjs)在生成页面时分离远近、纸纹和墨色，避免在播放中逐像素计算。[生成器](tools/verify/r16_preview.mjs)按武器贴图映射打包 381 帧原画和 2,830 个动作采样点，内嵌字库、声音和轨迹。[试看源页](tools/verify/r16_preview.html)用浏览器合成，不改运行时。[无头检查](tools/verify/r16_preview_check.cjs)覆盖十二课、三档提示、改键、跳过与重看、原图链接和声音解码。输出在默认忽略目录，按文件强制暂存 HTML、六张实机截图、两张近景与键印对照 GIF。近景取自新建临时目录的 proofs/1-parry.png 和 proofs/2-trio.png，循环图取自 proofs/press.gif。build 中的中间数据和测试档不提交。

## 待用户确认后 · 第二阶段

1. 接入游戏内无碰撞、无伤害的残影，首次看过的独立存档标志，允许按当前课目有效键跳过，改键系统增加重看。保持 allows、contact、伤害、动作与判定窗口、旧断点含义不变。
2. 只在课程的操作段扩展时缓，声音同步。镜头跟近，朱砂键印跟人并避开手、脸、剑。按对后收印复色。用真实 3D 镜头与轻量遮罩测试 Iris Xe，流畅档太重时降级压暗四周。原有命中停顿、卸势、完美闪避和普通切磋不变。
3. 接入亮剑与初学金线、剑谱小演示和记招印。助战页新增完整、简略、关闭，三档都能过课。扩展 r16.gd 检查跳过、重看、复色、听鸣与三剑对应、改键、提示关闭、旧档迁移，复测后按原要求打包可玩版。补记实机表现与发布包位置。

## R15 已确认的设计

- 用户明确要求背后三柄灵剑照旧。脚下剑和手里的实剑为同一把，绝不能借走背剑做坐骑。三剑形制随装备换。按用户最新要求，悬剑凝气从起蓄到回锋、收势全程踏实剑，无盾随机调一把背剑，有盾按资格调一到三把。没有可用背剑时不发射。地面听鸣沿用 R14 规则。
- 用户明确选定御剑时按 5 全程留在实剑上，第三击起盾，连斩中提前按住左键或 R 即可接二、三刃。图录和实战采集使用真实按键起盾。`tools/verify/r15_art.gd` 在闻砚实战中验证。无盾单剑先沿背抽起再绕过发冠，见[离背慢放](实机照片/R15_凌风/离背对照.html)。
- 平飞双脚踏实，一手掐诀、一手负后。斜向靴底的像素高差来自透视。动作衔接优先检查剑柄与掌心、脚底高度、转角和命中停顿。破阵回剑的转角必须沿整段回旋分配，不要每帧重新选最短转向。
- 开发者权限和原存档沿用。切磋中解锁后也能起剑。主线普通地区临时装载的背剑在落地后退出，避免改变该地区的地面技能。原地面速度、疾跑和御剑速度常量未动。
- 默认档在本机 Iris Xe 隐藏渲染未到 60 FPS。原来的自动选档仍让这张卡跑流畅档。R15 改了慢帧时钟和角色原画密度，GPU 负载仍值得单独实测。不要把固定步长当性能数字。

## 主要提交与位置

| 提交 | 内容 |
| --- | --- |
| ee75c06 | 地面踏浪、开阵、追斩、开天补帧和战斗时钟取样 |
| fd1df96 | 双足起降、八向投影及专用剑体。此时暂借背剑，已被下一项修正 |
| 2f56c91 | 实剑与三灵剑分离，空中派生、输入衔接、错峰开阵 |
| 2cb11b6 | 慢帧分步，实测 8–144 Hz |
| 9eb5667 | 交互图录及实机留影 |
| 74f1370 | 地区权限与切磋时序 |
| 4f51ede | 消除回锋和接剑反转，逐轨检验 |
| 3be96c4 | 练习入口与启动导入检查 |
| 37942f2 | 悬剑凝气专用踏剑手势和四向围剑，取消实剑首发 |
| 1a48f52 | 八向凝气图录、四向满蓄与分刃留影 |
| 70c0647 | 单剑沿背抽起、越肩翻锋及同机位对照 |
| 0cdb468 | 御剑 5 第三击得盾，提前长按可接凝气，新增实战专项 |

[空中动作](code/air_forms.gd)管理动作和实剑。御剑蓄力只使用三灵剑槽 0–2，`lead_wave` 仅记录第一把灵剑的回锋，用于保持旧的取消窗口。当前 air 图集已用 1020 / 1024 格，增加动作需另建图集或重新排版。凝气和御剑 5 只需重建 `node tools/sprites/air.mjs` 后后台导入。[输入与战斗](code/cast.gd)、[人物](code/fighter.gd)、[投影](code/sky_ink.gd)、[追斩与开阵](code/sword_flight.gd)、[背剑](code/returning_swords.gd)、[剑气](code/sword_waves.gd)协作。由 Node 24 在项目根目录分别运行 `node tools/sprites/currents.mjs`、`boarding.mjs`、`ferry-steel.mjs`、`air.mjs`（均在 tools/sprites），只重建对应 R15 资源。不要用旧主角整表烘焙覆盖新帧。

## 复跑

Godot 4.5.2，Node 24。图录生成另需 sharp，浏览器自检需 playwright-core 和 Chrome。下列示例用 PowerShell，保留引擎的隐藏父窗口。切档和重拍均新建工作目录。性能另跑，将 HD_BENCH 设为 60 再运行采集命令，普通拍图清空该变量。

```powershell
$env:HDWORK = Join-Path $PWD ('build/r15-' + [guid]::NewGuid().ToString('N'))
$env:HDSHOTS = Join-Path $env:HDWORK shots
$env:APPDATA = Join-Path $env:HDWORK appdata
New-Item -ItemType Directory -Path $env:APPDATA,$env:HDSHOTS -Force | Out-Null
New-Item -ItemType File -Path "$env:HDWORK/.gdignore" | Out-Null
$env:HD_BENCH=$null
$env:HD_LITE=$null
$engine=(Resolve-Path 'engine/Godot_v4.5.2-stable_win64.exe').Path
foreach($test in 'import','r15','r15_art','r15_moves','r15_book') {
    $opts=@('--headless','--path','.')
    if($test -eq 'import') { $opts+='--import' }
    else {
        $practice=if($test -in @('r15','r15_art')){'--r15-practice'}else{'--r14-practice'}
        $opts+=@('--fixed-fps','60','--script',"tools/verify/$test.gd",'--',$practice,'--lite')
    }
    $p=Start-Process $engine -ArgumentList $opts -WindowStyle Hidden -Wait -PassThru -RedirectStandardOutput "$env:HDWORK/$test.txt" -RedirectStandardError "$env:HDWORK/$test.err"
    if($p.ExitCode -or (Get-Item "$env:HDWORK/$test.err").Length) {throw $test}
}
& ./tools/verify/r12_capture.ps1 -R15
node tools/verify/r15_book.mjs $env:HDWORK $env:HDSHOTS
node tools/verify/r15_gallery_check.cjs $env:HDWORK
```

图录使用流畅档记录位置，默认档拍正常游戏视角。只更新悬剑凝气留影时，可在拍图和生成图录前设置 `$env:HD_GESTURES='1'`，保留其他招式已入库的留影。两档渲染剑阵的装饰剑数不同。图录会内嵌帧图，截图位于同级“图”目录，默认忽略，交付时逐项检查并按路径强制暂存。正式文件均在仓库内，build 下的本机依赖、缓存和测试存档不入库。
