<div align="center">

# MemNap

### *Let idle AI apps nap, keep your Mac awake.*

**AI 时代的 Mac 内存分级管家 + 防烧包安全合盖控制器**  
同时挂着 **Claude、ChatGPT、Gemini、Antigravity / Cursor** 不爆 Swap、不关窗口、不丢上下文；合盖跑任务也不再担心忘了关 `pmset` 把 Mac 闷熟在背包里。

[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B-0EA5E9?style=flat-square&logo=apple&logoColor=white)](https://github.com/violet4310/MemNap)
[![Swift 6](https://img.shields.io/badge/Swift-6.0%20Native-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![Zero Dependencies](https://img.shields.io/badge/Dependencies-Zero-10B981?style=flat-square)](Package.swift)
[![Zero Idle CPU Pet](https://img.shields.io/badge/Idle%20CPU-0.0%25%20Pet%20%2B%20IOKit-8B5CF6?style=flat-square)](docs/GUIDE.md)
[![License: MIT](https://img.shields.io/badge/License-MIT-64748B?style=flat-square)](LICENSE)

[**快速安装**](#-30-秒快速上手--quick-start) · [**完整使用说明书 (中文)**](docs/GUIDE.md) · [**为什么选 MemNap**](#-为什么是-memnap对比市面工具) · [**CLI 自动化**](#-命令行-cli--raycast--ai-agent-集成)

<br />

<img src="docs/assets/hero-showcase.png" alt="MemNap Dual Theme Showcase — Radiant Tech vs Serene Zen" width="900" />

</div>

---

## 为什么做 MemNap？

如果你用着 **8 GB 或 16 GB 内存的 Mac**，又习惯同时开着 **Claude + ChatGPT + Gemini + Antigravity / Cursor + 微信 / 飞书**：
- 这些现代 Electron / WebView 桌面端每个都要拉起 5–17 个子进程；即使退到后台，定时器和内存垃圾回收仍会不断唤醒冷内存页，导致 **Swap 反复换入换出（抖动）、风扇狂转、打字掉帧**。
- 传统“一键清理内存”只是丢掉系统缓存，几分钟后照样涨回来；直接关掉 App 又会丢掉对话和工作现场。
- 晚上想合上笔记本跑 Agent / 编译任务，在终端敲完 `sudo pmset -a disablesleep 1` 却经常忘了关，第二天合盖塞包里差点把电脑闷成暖手宝。

**MemNap** 用纯原生 Swift 6（零第三方依赖）把这些痛点一次性收进一个高颜值菜单栏小工具里：**让闲置 App 乖乖打盹（Nap），让合盖跑任务的 Mac 安全保持清醒（Awake）。**

---

## 五大核心卖点

### 1. 冻而不关 × 四档精细分层（默认全部「观望」，绝不擅自乱动）
- **永活（Keep Alive）**：永不冻结、永不退出——留给微信、QQ、飞书、Clash 代理、终端、本地 Agent。
- **冻结（Freeze · 冻而不关）**：后台闲置且安静后，按「先子进程、后主进程」对整棵进程树发 `SIGSTOP`，彻底止住 Electron 后台唤醒与 Swap 抖动；**切回窗口的瞬间（< 2 ms）自动 `SIGCONT` 唤醒，不关窗口、不丢上下文**。
- **自动退（Auto-Quit）**：长时间不用的低频软件（WPS、预览、计算器、系统设置等）温和发送标准 `Cmd+Q` 退出（从不强杀），真正释放 RAM 与 Swap；遇到未保存文档弹窗 15 秒后自动停止打扰。
- **观望（Observe）**：首次打开默认全员观望；菜单栏一键 **「套用 AI 推荐配置」** 即可 3 秒开跑。

### 2. 懂 AI 干活，绝不误冻（AI Busy Guard）
普通冻结工具切走窗口就一刀切冻死，很容易把正在流式写代码或跑 MCP 的 AI 冻卡住。MemNap 同时检测四重活跃信号：
- 当前前台窗口
- **正在播放音频或占用麦克风**（通过 macOS CoreAudio 只读 API，零权限——听歌、开会、播客、语音通话绝不误冻）
- **整棵进程树 CPU + 任意单个子进程 CPU**（3 点滑动中位数平滑偶发 Electron 心跳毛刺，同时 2.5 倍突发峰值立刻拦截；且真实工作会刷新活跃时间，后台多轮 Agent 在等待 LLM 思考的间隙绝不会被误冻）
- **真实磁盘写入增量**（仅统计 `byteswritten`，严格剔除 Swap 换入读盘噪音，下载、编译、写文件绝不打断，也不再因 Swap 抖动误判闲置大软件为“在干活”）

同时内置 **异常哨兵**：后台子进程 CPU 长期满载或常驻应用内存异常膨胀时，默认**弹窗提醒 + 一键温和重启**，绝不擅自重启你的核心应用。

### 3. 全型号 Mac 比例自适应（8 GB – 128 GB 通用）
所有内存决策均按**本机物理内存比例**自动换算，并同时适配笔记本与台式机（Mac mini / Studio / iMac 自动隐藏多余的电池与合盖项）：

| Mac 内存 | Swap 加速线（默认 75%） | 单应用膨胀提醒线（默认 35%） |
| --- | --- | --- |
| **8 GB**（Air / Pro） | **6.0 GB** | **2.8 GB** |
| **16 GB**（主流机型） | **12.0 GB** | **5.6 GB** |
| **24 GB**（M2/M3/M4） | **18.0 GB** | **8.4 GB** |
| **32 GB**（Pro / Studio） | **24.0 GB** | **11.2 GB** |
| **64 GB**（Max / Studio） | **32.0 GB**（上限） | **22.4 GB** |
| **128 GB+**（Ultra / Studio） | **32.0 GB**（上限） | **24.0 GB**（上限） |

> 注：macOS 内核内存压力一旦升高也会独立立即触发加速；Swap 比例线专门兜底“绿灯但 Swap 臃肿”的场景，可在设置页按 10%–120% 自由微调。

### 4. 把 `pmset` 做成「防烧包安全合盖保险箱」
- **开盖防休眠**：基于 `IOPMAssertion`，免密码即开即关。
- **安全合盖不休眠**：点选 `1h / 2h / 4h` 时弹出一次 macOS 原生 Touch ID / 密码框，底层通过**无特权哨兵子进程 + 零临时文件 Root Watchdog** 看护：
  - 倒计时到期自动恢复 `SleepDisabled = 0`
  - 电池低于安全线（默认 ≤ 20%）或可选拔掉充电器时自动恢复
  - 手动点关闭、App 退出或意外崩溃时**免第二次密码**自动恢复
  - 启动自动巡检历史残留的 `SleepDisabled = 1`，发现即弹顶部红色横幅 **一键救命恢复**。

### 5. 9 套风格迥异的前端主题 × 专属 2D 桌宠（全部 0.00% 待机 CPU）
切换任意主题，**前端底纹、卡片边框、仪表盘表盘、字体气质与悬浮桌宠一键同步变身**（同时支持自由混搭）：
- **✦ 赛博极光（Cyber Neon）× 机甲浮空核**：深空霓虹玻璃 + 24 刻度彗星表盘 + 发光 LED 面罩无人机；
- **◯ 水墨瓷韵（Ink & Porcelain）× 青瓷水墨猫**：宣纸远山国风 + 极简衬线细环 + 青瓷茶碗朱印水墨小猫；
- **▦ 像素掌机（8-Bit Retro）× 像素小精灵**：复古暗夜格纹 + 硬朗直角像素边框 + 16 格血条表盘 + 纯点阵像素史莱姆；
- **❀ 绯樱漫格（Japanese Manga）× 绯樱狐巫女**：樱粉网点纸 + 粗黑漫画描边硬阴影 + 赛璐珞日系动漫狐娘；
- **✎ 暖纸手账（Warm Sketchbook）× 手账围巾柴**：方格牛皮手账纸 + 虚线缝边卡片 + 绘本格子围巾咖啡柴犬；
- **`>_` 极客终端（Hacker CRT）× 复古终端机**：纯黑扫描线 + 荧光翠绿等宽框线 + 1984 绿屏 ASCII 迷你电脑；
- **🔥 齐天大圣（Dark Ink Wukong）× 三段变身大圣**：暗黑玄墨水墨底纹 + 纯金佛环赤轮表盘 + **休眠玄墨隐雾 / 日常红眼金环 / 紧张横棍破魔特写**三段独立变身；
- **🍊 柚子温泉（Yuzu Onsen）× 佛系卡皮巴拉**：奶油果冻胶囊圆角 + 温泉水纹泡泡 + 桧木桶顶橘子卡皮巴拉；
- **☾ 塔罗星穹（Astral Tarot）× 星穹占星枭**：午夜皇家蓝绒 + 装饰艺术烫金星盘 + 黄金新月魔法帽猫头鹰。
- **0.00% 待机 CPU + 主动气泡播报**：全部采用纯静态矢量与点阵图层（无常驻轮询与帧动画），息屏自动降频巡检；冻结/膨胀/合盖事件轻跳弹窗，单击桌宠随时回看，右键一键切换 9 套风格或直达主界面。
- **五重无感唤醒 + 推荐可选「精准点击唤醒（辅助功能）」**：
  - 零权限即可支持 **桌面窗口直点唤醒**、**`Cmd+Tab` 切换瞬醒** 与 **Dock 左键严格兜底**；
  - 在设置中一键开启推荐的「辅助功能权限」后，进一步解锁 **Dock 精准单点唤醒**、**顶部菜单栏托盘图标（微信/飞书/QQ）预缓存瞬醒** 与 **聚焦搜索 / 启动台点击唤醒**，彻底零误触。
- **全量应用规则与全局默认策略**：设置页提供「全部应用规则」标签页，扫描本机全部已安装应用（含未启动应用），并支持将未单独配置的应用统一设为默认「观望 / 冻结 / 自动退」。

<p align="center">
  <img src="docs/assets/preview-pet.png" alt="MemNap Desktop Pet Nappy — Radiant Crystal & Serene Mochi" width="880" />
</p>

<p align="center">
  <img src="docs/assets/preview-settings.png" alt="MemNap Settings — Dual Theme Picker, Desktop Pet Toggle & Adaptive Mac Ratio Sliders" width="520" />
</p>

---

## 为什么是 MemNap？（对比市面工具）

| 能力 | **MemNap（开源）** | App Tamer（\$14.95） | Amphetamine（闭源） | CleanMyMac（订阅） | AppFreeze / GreenRAM（开源） |
| --- | :---: | :---: | :---: | :---: | :---: |
| 后台冻结不丢上下文 + 切回瞬醒 | ✅ | ✅ | ❌ | ❌ | 仅冻结 或 仅退出 |
| 永活 / 冻结 / 自动退 四档精细分层 | ✅ | ❌ | ❌ | ❌ | ❌ |
| AI 忙碌保护（进程树 + 磁盘 I/O + 音频） | ✅ | 部分 | ❌ | ❌ | 弱 / 无 |
| 8 GB – 128 GB 内存比例自适应 | ✅ | ❌ | ❌ | ❌ | ❌ |
| 防烧包安全合盖（免二次密码 + 低电恢复 + 残留检测） | ✅ | ❌ | 需装闭源插件 | ❌ | ❌ |
| 崩溃 / 休眠 / 关机自动安全解冻 | ✅ | ✅ | — | — | 部分缺失 |
| 零权限（无需辅助功能 / 录屏）+ 零依赖原生 Swift | ✅ | ❌ | ✅ | ❌ | 部分 |
| 绚烂 / 宁静双主题 + CLI JSON 接口 | ✅ | ❌ | ❌ | ❌ | ❌ |

---

## 安全兜底设计

- **硬编码系统保护名单**：Finder、Dock、输入法、ControlCenter、WindowManager、CoreServices 与 MemNap 自身永不可冻结或退出。
- **崩溃与休眠/关机零残留**：每次冻结前校验进程启动时间防 PID 复用误伤，并原子落盘到 `~/.config/memnap/frozen-state.json`；App 退出、`SIGINT`/`SIGTERM`、休眠前、关机注销前同步全部解冻；就算遭遇 `kill -9`，下次启动或运行 `memnap thaw-all` 也会全部安全解冻。
- **最小权限、零系统侵入**：核心内存/进程/休眠/窗口唤醒全部零权限且纯进程内 IOKit 读取（不拉子进程、不装常驻 Root LaunchDaemon）；「辅助功能」为推荐可选项，仅用于精准识别 Dock、顶栏托盘与聚焦搜索图标点击。

---

## 30 秒快速上手 / Quick Start

系统要求：**macOS 14.0（Sonoma）及以上**，Apple Silicon（M1–M4）与 Intel 均支持。

### 方式一：直接下载安装包（推荐，免编译）
前往 [**Releases 页面**](https://github.com/violet4310/MemNap/releases/latest) 下载：
- **`MemNap-v0.3.3-macos-arm64.dmg`**（标准 Mac 安装镜像：双击打开后将 `MemNap.app` 拖入 `Applications` 文件夹即可）
- 或 **`MemNap-v0.3.3-macos-arm64.zip`**（解压即用）

> **首次打开提示**：本项目为开源自签（Ad-hoc）应用，未购买 Apple 开发者公证；若 macOS 提示“无法验证开发者”，请在 `应用程序` 中右键 `MemNap.app` → 点击「打开」，或在终端执行一次 `xattr -cr /Applications/MemNap.app`。

### 方式二：从源码编译（仅需 Command Line Tools，无需完整 Xcode）

```sh
git clone https://github.com/violet4310/MemNap.git
cd MemNap

# 1. 运行全部 21 项单元测试
sh scripts/test.sh

# 2. 编译打包 MemNap.app、DMG 安装镜像、ZIP 与 CLI
sh scripts/build-app.sh

# 3. 启动 MemNap
open dist/MemNap.app
```

> 启动后点右上角菜单栏图标，点击 **「套用 AI 推荐配置」** 即可体验；完整十章使用教学、不同职业配法模板与 FAQ 请阅读 **[docs/GUIDE.md](docs/GUIDE.md)**（App 底部点「说明书」也可直接打开）。

---

## 命令行 CLI（Raycast / 快捷键 / AI Agent 集成）

```sh
./dist/memnap status           # 查看内存压力、Swap、本机比例阈值、休眠状态与 Top 应用
./dist/memnap status --json    # 结构化 JSON 输出（适合脚本 / Raycast / AI Agent）
./dist/memnap freeze Claude    # 手动冻结指定后台应用（支持应用名或 Bundle ID）
./dist/memnap thaw Claude      # 唤醒指定已冻结应用
./dist/memnap thaw-all         # 紧急一键唤醒全部冻结进程，并巡检 SleepDisabled 残留
```

---

## License

MIT License — see [LICENSE](LICENSE).
