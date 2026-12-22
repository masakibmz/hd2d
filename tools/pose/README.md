# 听鸣人偶

独立看样，使用 [Mannequin.js](https://github.com/boytchev/mannequin.js) 5.2.3 与 Three.js r180。该工具按 GPL-3.0 提供，离线页包含许可、可读脚本和源码下载。未将库或人偶模型接入游戏。

在仓库根目录用 PowerShell 执行。依赖装在单独的工作目录。首次生成传入原始背影截图 PNG，比例为 127∶60。已生成时可省略图片参数，沿用当前页面中嵌入的截图。构建用无头 Chrome 预渲染无 WebGL 时的各角度静帧。

```powershell
$env:HDWORK = Join-Path (Get-Location) 'build\tingming-pose'
$env:HDSHOTS = Join-Path $env:HDWORK 'shots'
$env:APPDATA = Join-Path $env:HDWORK 'appdata'
New-Item -ItemType Directory -Force -Path $env:HDSHOTS,$env:APPDATA | Out-Null
New-Item -ItemType File -Force -Path "$env:HDWORK\.gdignore" | Out-Null
$env:NODE_PATH = "$env:HDWORK\node_modules"
npm.cmd install --prefix $env:HDWORK --ignore-scripts --no-audit --no-fund mannequin-js@5.2.3 three@0.180.0 esbuild@0.25.10 playwright
node tools/pose/build.cjs "原始背影截图.png"
node tools/pose/check.cjs
```

成品为 `制作记录/听鸣蓄势/听鸣蓄势·人偶.html`。页面中的「保存参数」包含关节设置、展示视角与显剑状态，可在本页载入。「复制姿势」的内容用于[在线编辑器](https://boytchev.github.io/mannequin.js/src/editor/posture-editor.html)的 Posture → Set，仅包含人偶。截图对照、剑形和镜头留在本地。
