<div align="center">

# MemNap

### *Let idle AI apps nap, keep your Mac awake.*

**AI 时代的 Mac 内存分级管家 + 防烧包安全合盖控制器**  
同时挂着 **Claude、ChatGPT、Gemini、Antigravity / Cursor** 不爆 Swap、不关窗口、不丢上下文；合盖跑任务也不再担心忘了关 `pmset` 把 Mac 闷熟在背包里。

[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B-0EA5E9?style=flat-square&logo=apple&logoColor=white)](https://github.com/violet4310/MemNap)
[![Swift 6](https://img.shields.io/badge/Swift-6.0%20Native-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![Zero Dependencies](https://img.shields.io/badge/Dependencies-Zero-10B981?style=flat-square)](Package.swift)
[![Zero Permissions](https://img.shields.io/badge/Accessibility%20%2F%20Screen%20Perm-Not%20Required-8B5CF6?style=flat-square)](docs/GUIDE.md)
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
- **正在播放音频**（通过 macOS CoreAudio 只读 API，零权限——听歌、开会、播客、语音朗读绝不误冻）
- **整棵进程树 CPU + 任意单个子进程 CPU**（哪怕主界面空闲，子进程在跑工具/编译也放行）
- **磁盘 I/O 读写增量**（后台下载、索引、写文件时绝不打断）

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

### 5. 高级感双视觉主题 + 原生体验
菜单栏右上角一键无重启切换并持久记忆：
- **✦ 绚烂 · 极光科技（Radiant）**：深空暗夜毛玻璃、柔和青紫极光流彩、发光环形 RAM 仪表盘。
- **◯ 宁静 · 淡雅瓷韵（Serene）**：晨雾浅瓷白与柔和青岚低饱和护眼配色，久看清爽零干扰。

<p align="center">
  <img src="docs/assets/preview-settings.png" alt="MemNap Settings — Dual Theme Picker & Adaptive Mac Ratio Sliders" width="520" />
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
- **零隐私权限、零系统侵入**：不需要辅助功能权限，不需要录屏权限，不安装任何常驻 Root LaunchDaemon。

---

## 30 秒快速上手 / Quick Start

系统要求：**macOS 14.0（Sonoma）及以上**，Apple Silicon（M1–M4）与 Intel 均支持；编译仅需系统自带 Command Line Tools（**无需安装完整 Xcode**）。

```sh
git clone https://github.com/violet4310/MemNap.git
cd MemNap

# 1. 运行全部 12 项单元测试
sh scripts/test.sh

# 2. 编译并打包菜单栏应用 dist/MemNap.app 与命令行工具 dist/memnap
sh scripts/build-app.sh

# 3. 启动 MemNap（也可直接将 dist/MemNap.app 拖进「应用程序」文件夹）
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
