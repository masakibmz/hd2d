# 槐渡问剑 · R16 接手

当前源码为 R15「凌风」。R16 优先讨论和设计分阶段的战斗教学。先读 [AGENTS.md](AGENTS.md) 和 [R15 动作及验收](R15_凌风.md)，再看[离线图录](实机照片/R15_凌风/御剑图录.html)。[凌风练习](R15_凌风练习.cmd)供用户直接试剑。交接前未导出发布包。

**每完成一项独立修改都必须验收、按路径暂存、提交并立即推送 GitHub，再核对对应远端分支。** 先查 `git status -sb`、`git branch -vv`、`git remote -v`。主仓库为 [masakibmz/hd2d](https://github.com/masakibmz/hd2d)，默认 main。不得强推。保护用户未提交改动、正式存档和设置。验收使用独立 APPDATA、HDWORK、HDSHOTS，全程隐藏进程。

## R16 战斗教学 · 已确认方向，尚未实装

用户希望先讨论方案。本次只记录交接，游戏仍按 R15 运行。

- **前几位 Boss 各教一段，再由同一位 Boss 正式考验玩家。** 从主线「北岭试剑」的试剑坪开始。进镇时先让玩家探索，第一次需要战斗时再教操作。
- **每一项教学都要由玩家亲手完美完成。** 逐项检查实际战斗结果，所有教学项都达标后才结束本关教学。教学完成与正式击败 Boss 分开记录，教学中不能结算正式胜利、评级、剧情奖励或武学解锁。
- **教完必须从头再打一场。** 双方恢复正常开战状态，清掉教学时缓、指定喂招和操作提示，同一位 Boss 按正常难度、正常招式和节奏完整交手。正式战以击败对手为过关条件。
- **教学时缓只在教学关卡内生效。** 关键一招临身时放慢动作，给玩家看清来招、判断和操作的时间。离开教学、转入正式切磋时清除教学时缓。普通战斗和辅助模式都不新增这种减速。保留 R15 已有的命中停顿、完美闪避和卸势反馈。
- **以后每次新增技能或武学，都要配套新的教学关卡。** 随习得进度逐步开放，给每门新招单独练习的机会。后续内容不要全部塞回沈霜的第一课。

### 前两位 Boss 的顺序

| 对手 | 教学战 | 正式战与进度 |
| --- | --- | --- |
| 第一位 · 沈霜 | 只教地面战斗。玩家尚未学会御剑和三剑。 | 教学全部达标后，仍用地面招式从头挑战正常水平的沈霜。**正式击败沈霜后才习得御剑和三剑。** |
| 第二位 · 闻砚 | 承接沈霜战后学到的御剑和三剑，让玩家实际练会新招及其衔接。 | 全部教学项完美完成后，重新开战，击败正常水平的闻砚才算过关。 |

后续承担教学的 Boss 沿用这个顺序。每一关只教当前能用的招式。

**实施时注意 R15 的两处差异。** [剧情进度](code/chronicle.gd)目前在胜过沈霜后发竹牌，三剑要到残碑亭才习得。R16 需要衔接战后授艺、残拓和断碑剧情，避免重复授艺或跳过任务。[开发者开关](code/ferry.gd)目前可让新档提前用剑。验收正常主线时要确认沈霜两场都不能提前使用御剑或三剑，另保留独立试招能力。

### 下轮继续讨论

建议沈霜逐招喂招，先练出剑与起盾，再练格挡、卸势、闪避、太极回送和处决。闻砚可先教踏剑起落，再教御剑起盾接三刃。具体课目、每项的完美判定、时缓倍率和后续哪些 Boss 承担教学仍待讨论。

建议单项失误只重练该项，正式战落败直接重试正式战，避免重复已经通过的教学。这里的“完美”针对每个教学目标，用户没有要求整场无伤或一次连续做对所有项目。

用户还反馈**敌人进攻频率偏快**。这与教学时缓分开处理。可先对比沈霜和闻砚收招后留给玩家的反击时间，再讨论是否调整出招间隔。尚未确定改动范围和数值。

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
