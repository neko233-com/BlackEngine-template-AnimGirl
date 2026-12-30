# BlackEngine-template-AnimGirl

默认场景只渲染一名 AK-74M。姿态、脸部光影、水面交互、对白和 HUD 都在这个窗口里。多人压力测试由 [BlackEngine 的 CharacterCrowd](https://github.com/neko233-com/BlackEngine/blob/main/packages/skinned-mesh/tests/CharacterCrowd/README.md) 独立启动。

## 启动

在同一父目录准备 [BlackEngine](https://github.com/neko233-com/BlackEngine)、[Wang](https://github.com/neko233-com/wang) 和本仓库。请使用支持 `RenderDensity` 和 `prepare-gui.ps1 -Project` 的引擎版本。本仓库只发布源码，不包含外部角色素材。请自行准备有使用权限的本地素材，保留 `FBX/ofFISHul.fbx`、`FBX/ofFISHul.fbm/` 和 `skirt/` 目录。

在模板根目录使用 PowerShell 7.7+。需要同级的 `BlackEngine`、`wang` 和锁定的 wang-gui v0.4.0。首次缺少 GUI 缓存时执行 `pwsh -NoProfile -File ../BlackEngine/tools/prepare-gui.ps1 -Project .`。本地素材默认取自下载目录的 `少女前线 AK-74M`，也可传 `-Art` 指定同结构目录。入口按内容摘要仅复制 FBX 和 PNG，不修改源素材。

```powershell
pwsh -NoProfile -File ./run.ps1 -Mode view
pwsh -NoProfile -File ./run.ps1 -Mode story -Language zh-CN -Quality 3
```

第一条启动单人自由镜头，默认使用引擎的 2× 设置。第二条用 3× 播放 12.8 秒近景演出。点手套、点其他部位或者等待会得到不同回应。标题、HUD 和气泡跟随系统语言，可选 zh-CN、zh-TW 和 en，其他语言回退英文。默认运行期限 600 秒，可传 `-Seconds`。

## 窗口与清晰度

初始内容区按可用桌面扣除标题栏和边距后居中。窗口使用逻辑点，三维渲染尺寸为内容区点数乘画质倍率。屏幕背板由系统决定，文字独立按背板像素绘制。切换倍率不改变外窗，也不重启角色、摄像机或水体。

| 画质 | 本机 1632×918 点窗口的场景像素 | 适用场景 |
| --- | --- | --- |
| 1× | 1632×918 | 降低 GPU 负载 |
| 2×（默认） | 3264×1836 | 日常使用 |
| 3× | 4896×2754 | 近景与细线超采样，像素量为 2× 的 2.25 倍 |

用 HUD 顶栏单选按钮或 M 切换。启动参数为 `-Quality 1`、`-Quality 2` 或 `-Quality 3`。输出 PNG 保留背板实际像素，超采样会缩回背板。详见 [显示实测](https://github.com/neko233-com/BlackEngine/blob/main/openspec/changes/native-display-fitting/evidence.md)。

## 操作

| 操作 | 功能 |
| --- | --- |
| 1、2 | 全身、特写。5 不触发任何切换 |
| L、J/K、O | 切换预设、左右转灯、开启或停止自动转灯 |
| 左键、拖动、滚轮 | 点击角色分区互动或水面飞溅，拖动环绕，滚轮缩放 |
| Q、E、B、N、V | 招手、敬礼、鞠躬、点头、邀请，可随时打断 |
| Z、X | 循环动作、停止并让当前一步落地 |
| WASD、F | 排队移动、普通和快走切换。演出期间不接收新步伐 |
| T 或右键 | 播放或重播近景互动 |
| R、P、C | 站姿射线遮蔽、后处理、裙摆变形 |
| H、空格、Esc | HUD、暂停或继续、退出 |

## 画面和测试

- [角色](src/Character.wang) 使用 100,462 个三角形、73,059 个唯一顶点、27 张纹理和 251 个矩阵槽。单人路径没有人数设置或多人绘制循环。贴图使用 mipmap 和设备支持范围内最多 8× 各向异性过滤。
- [Toon](src/Toon.wang) 使用头部局部坐标和真实下颌轮廓，分别调整额头、眼睛、面颊、下巴和颈部。2048² 深度图跟随动作和主光。眼睛和面颊有独立补光，刘海阴影压低，颏下保留接触阴影。脸部曲线适配当前模型。原模型眉毛、眼睑、上下睫毛槽没有对应面。
- [站姿射线采样](src/Trace.wang) 烘焙环境和主光可见性，复用经摘要校验的本地缓存。[水面](src/StudioShader.wang) 使用天空盒、折射和镜像倒影。角色落水使用固定步长高度场、弹道水滴与近似腿部碰撞。没有硬件路径追踪、逐纤维或体积流体模拟。
- [动作](src/Actions.wang) 在呼吸片段上叠加手势，打断时保留姿态和速度。[步态](src/Walk.wang) 使用腿部逆运动学。拾取测试蒙皮三角形，透明贴图按几何面处理。
- 本地验证生成 `build/portrait.png`、`build/rim.png`、`build/full.png`、`build/encounter.png` 和 `build/hud.png`。请按原图判断清晰度，名称含 review 的小图只用于快速查看。

## 增量复验

先做本次影响到的无窗口检查，再按需启动图形场景。以下参数接在 `pwsh -NoProfile -File ./run.ps1` 后。

| 参数 | 范围 |
| --- | --- |
| `-Mode build` | 原生编译和严格所有权 |
| `-Mode check` | 模板单元测试与真实模型检查 |
| `-Mode face`、`-Mode materials` | 颏部网格与遮挡、材质坐标 |
| `-Mode poses`、`-Mode walk`、`-Mode encounter` | 动作中断、脚部约束、演出分支 |
| `-Mode replay`、`-Mode water`、`-Mode picking` | 布料、水面和射线 |
| `-Mode import`、`-Mode stream`、`-Mode cache` | 完整与静态读取、分段读取和缓存对照 |
| `-Mode index`、`-Mode bounds`、`-Mode bake` | 顶点去重、倒影剔除、可见性烘焙 |
| `-Mode display`、`-Mode display-readback` | 同一窗口验证三档画质、单人限制和面部换光，校验实际 PNG |
| `-Mode overlay`、`-Mode overlay-readback` | HUD 和动作读回 |
| `-Mode proof`、`-Mode actions` | 单人角色画面、动作演示 |
| `-Mode verify`、`-Mode readback` | 两组单人验收及对应读回 |

[单人验收](https://github.com/neko233-com/BlackEngine/blob/main/openspec/changes/anim-girl-solo-toon/evidence.md)和[独立性能实验](https://github.com/neko233-com/BlackEngine/blob/main/openspec/changes/desktop-crowd-frame-budget/evidence.md)分开记录。当前实机为 macOS Apple M4，Windows 和 Linux 未验证。


## Wang 1.0.11 / BlackEngine 0.5.0 source qualification (linked headless scope)

Eight linked non-GUI graphs (Actions, Camera, Dialogue, Direction, Lighting, Picking, Surface, Walk): official Linux x64 Wang 1.0.11 stock0 strict/list exact and all 23 original tests independently Source, WBC and native, zero unsupported. [Exact free qualification](https://github.com/neko233-com/BlackEngine/actions/runs/52801262411), artifact SHA256 `81cc64c5889793ce3756210a95bce5c2345b7a8a617f7e829c9944ad3ed6f064`. Only canonical import/qualified aliases changed, 38 compiler plans and two exact field-safe manual aliases; linked engine input immutable `f30206090a9e407b2b16c7db02550466114f3c53`. Existing independently qualified Cloth/Trace tests unchanged. This is an exact linked development-source qualification, **not** a portable all-Git package, complete root GUI, real device, rendering or physical performance claim. No root stable tag from this evidence.
