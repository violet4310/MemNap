# MemNap 完整使用说明书（User Guide）

欢迎使用 **MemNap**！这是一份面向所有 Mac 用户（从 8 GB MacBook Air 到 128 GB Mac Studio）的完整上手与进阶指南。

---

## 目录

1. [一分钟看懂工作原理](#1-一分钟看懂工作原理)
2. [安装与 30 秒快速上手](#2-安装与-30-秒快速上手)
3. [界面导览与双视觉主题切换](#3-界面导览与双视觉主题切换)
4. [四档应用策略详解与配法模板](#4-四档应用策略详解与配法模板)
5. [全型号 Mac 比例自适应规则](#5-全型号-mac-比例自适应规则)
6. [AI 防误冻机制与异常膨胀哨兵](#6-ai-防误冻机制与异常膨胀哨兵)
7. [安全合盖运行与开盖防休眠教学](#7-安全合盖运行与开盖防休眠教学)
8. [命令行 CLI 与 Raycast / Agent 集成](#8-命令行-cli-与-raycast--agent-集成)
9. [配置文件详解与手工微调](#9-配置文件详解与手工微调)
10. [常见问题排错与紧急恢复（FAQ）](#10-常见问题排错与紧急恢复faq)

---

## 1. 一分钟看懂工作原理

### 为什么 Mac 同时开几个 AI 桌面端就会卡？
Claude、ChatGPT、Gemini、Antigravity、Cursor、飞书、微信等现代桌面端大多基于 Electron / Chromium / WebView。每个应用启动后会拉起 5–17 个子进程，即使你没在看它，后台定时器、动画、心跳和内存垃圾回收仍会不断唤醒内存页——导致 macOS 刚把它的内存压缩或换出到硬盘（Swap），几秒后又被它自己吵醒拉回内存，形成「**Swap 抖动**」，机器就会发烫、掉帧、打字延迟。

### MemNap 怎么解决？
- **「冻结」（冻而不关）**：当你切走一个后台应用且它连续安静一段时间后，MemNap 对它的**整棵进程树**发送 macOS 原生 `SIGSTOP` 暂停信号（先子进程、后主进程）。它不会关闭窗口、不会丢对话上下文；因为不再有后台唤醒，macOS 内存压缩器与 Swap 可以稳稳把它的冷数据压出物理内存。**当你切回它的窗口或点击 Dock 图标的瞬间（< 2 ms），MemNap 自动发送 `SIGCONT` 瞬时唤醒**，肉眼无感。
- **「自动退」（温和关闭）**：对于计算器、预览、WPS 等很久才用一次的软件，长期闲置后发送标准 `Cmd+Q` 退出信号（从不强杀），彻底释放物理内存与 Swap；如果你有未保存的文档弹窗拦住了退出，MemNap 会在 15 秒后识别并停止打扰。
- **「异常哨兵」**：有些常驻软件（如开了一周的 IDE 或聊天软件）会出现内存缓慢泄漏或后台子进程死循环吃满 CPU，MemNap 默认**弹窗通知 + 提供一键温和重启**，绝不擅自把你正在用的核心应用重启掉。

---

## 2. 安装与 30 秒快速上手

### 从源码编译（仅需系统自带 Command Line Tools，无需安装完整 Xcode）

```sh
git clone https://github.com/violet4310/MemNap.git
cd MemNap

# 1) 运行单元测试（可选，验证环境）
sh scripts/test.sh

# 2) 一键打包菜单栏应用与 CLI
sh scripts/build-app.sh

# 3) 启动 MemNap（也可将 dist/MemNap.app 拖进「应用程序」文件夹）
open dist/MemNap.app
```

> **系统要求**：macOS 14.0（Sonoma）及以上，Apple Silicon（M1 / M2 / M3 / M4 全系列）与 Intel Mac 均支持。  
> **隐私权限说明**：MemNap 核心功能（内存/进程/音频/电池/IOKit 休眠状态、桌面窗口直点与 `Cmd+Tab` 瞬醒）均**无需任何系统权限**；在设置中开启推荐的「辅助功能权限」后，还可额外解锁 Dock 精准单点、顶栏托盘（微信/飞书/QQ）与聚焦搜索启动台的无误触瞬时唤醒。

### 首次打开 30 秒上手
1. 启动后，屏幕右上角菜单栏会出现 MemNap 图标与当前 Swap/内存读数（例如 `✦ 4.4G`）。
2. **默认全员「观望」**：为了绝对安全，首次启动时 MemNap 不会擅自冻结或退出任何应用。
3. 点开菜单栏面板，在「运行中应用」右上角点一次 **「套用 AI 推荐配置」**，会自动为常见 AI 客户端、聊天软件、代理与办公工具配好推荐档位。
4. 你也可以随时在应用列表右侧的下拉框里，按自己的习惯把任意应用改成「永活 / 冻结 / 自动退 / 观望」。
5. 确认顺手后，点底部「**设置**」打开 **「开机自动启动」** 即可长期后台静默护航。

---

## 3. 界面导览与双视觉主题切换

<p align="center">
  <img src="assets/hero-showcase.png" alt="MemNap Radiant vs Serene Dual Theme Showcase" width="880" />
</p>

### 一键切换两种视觉风格
点菜单栏面板右上角的风格胶囊按钮（或进入「设置 → 界面风格」），即可无重启即时切换并自动记住：

| 风格 | 定位 | 视觉气质 |
| --- | --- | --- |
| **✦ 绚烂（Radiant）** | 极光科技 · 深邃霓虹 | 深空暗夜毛玻璃、青紫流彩光晕、高亮环形内存仪表盘，适合暗色模式与夜猫开发 |
| **◯ 宁静（Serene）** | 淡雅宁静 · 晨雾瓷韵 | 浅瓷白与晨雾青灰低饱和配色、柔和水绿/青蓝指示条，适合白天长时间护眼专注 |

### 桌面小宠物（Nappy）玩法
<p align="center">
  <img src="assets/preview-pet.png" alt="MemNap Desktop Pet Nappy" width="840" />
</p>

- **一键开关**：菜单栏面板右上角点击「**桌宠**」按钮、或在「设置 → 显示二次元桌面小宠物」、或在桌宠上右键「隐藏桌面小宠物」均可随时开关。
- **5 套二次元漫画形象（0% 待机 CPU）**：内置 **星野猫娘 / 绯樱狐巫女 / 月见垂耳兔 / 极光机娘 / 经典团子** 五套赛璐珞描边风格形象，无后台轮询与帧动画，右键或设置页一键切换。
- **静态漫画状态表达**：后台有应用冻结时眯眼并显示漫画 `zZz` 徽章；开启安全合盖时左上角亮起夜航弯月徽章；内存吃紧时脸颊泛红冒漫画汗滴。
- **主动气泡播报与回看**：每当触发内存膨胀提醒、后台自动冻结或合盖护航状态变化时，桌宠会轻跳在头顶弹出小窗（几秒后收起，鼠标悬停时不收起）；消失后**随时单击桌宠即可再次看到实时内存、合盖倒计时、未处理告警与「温和重启 / 冻结后台 / 全唤醒 / 主界面」按钮**。
- **交互与右键跳转**：按住拖动可摆到屏幕任意角落并自动记住位置；右键菜单可直接切换桌宠形象、切换界面主题、打开 **「MemNap 主界面」** 或 **「全部应用规则与设置…」**。

### 顶部状态栏图标含义
| 状态栏图标 | 含义 |
| --- | --- |
| `✦ 4.4G` / `✦ 78%` | 正常运行中（Swap ≥ 0.05G 时优先显示 Swap 大小，否则显示内存占用百分比） |
| `🌙 4.4G` | 「安全合盖不休眠」正在生效中 |
| `⏸ 暂停` | 已手动暂停自动管理（暂停时会自动唤醒全部已冻结应用） |
| `⚠️` 红色横幅 | 检测到系统底层存在历史残留的 `SleepDisabled = 1`，点开即可一键恢复正常休眠 |
| `❗` | 哨兵检测到某个应用后台 CPU 失控或单应用内存膨胀，点开可一键温和重启或忽略 |

### 仪表盘各数字怎么看
- **左侧圆环（如 `78% RAM`）**：当前已用物理内存占本机总内存的百分比（口径与 macOS 活动监视器一致：应用内存 + 联动内存 + 压缩内存）。
- **压力标签（正常 / 偏紧 / 吃紧）**：直接读取 macOS 内核 `kern.memorystatus_vm_pressure_level`。
- **Swap 加速线进度条**：展示当前 Swap 离本机自适应加速阈值有多远；一旦达到加速线或内核压力升高，后台闲置冻结等待时间自动减半（最低 1 分钟）。

---

## 4. 四档应用策略详解与配法模板

| 档位 | 英文标识 | 行为说明 | 适合哪些应用 |
| --- | --- | --- | --- |
| **永活** | `keep_alive` | 永不冻结、永不自动退；仅在内存异常膨胀或后台 CPU 死循环时提醒 | 微信、QQ、飞书、Slack、Clash Verge、本地 Agent、终端、音乐播放器 |
| **冻结** | `freeze` | 后台安静满 N 分钟（默认 5 分钟）后整树暂停，切回窗口瞬间恢复 | Claude、ChatGPT、Gemini、Antigravity、Cursor、VS Code、Notion、Chrome（如不开会议） |
| **自动退** | `auto_quit` | 后台安静满 M 分钟（默认 30 分钟）后温和 `Cmd+Q` 退出，遇未保存弹窗自动放弃 | WPS、预览（Preview）、计算器、系统设置、不常用的工具软件 |
| **观望** | `observe` | 仅监控展示内存占比与 CPU，不做自动冻结或退出 | 刚装的新软件、仍在观察使用习惯的应用 |

> **对所有应用统一设置**：打开「设置 → **全部应用规则**」，可以设置「全局默认策略（观望 / 冻结 / 自动退）」来接管电脑上所有未单独配置过的应用，也可以在下方搜索并提前给任意已安装软件（哪怕当前未启动）分配档位。

### 典型人群推荐配法
- **AI 多端重度用户（8 GB / 16 GB MacBook）**：
  - 永活：代理工具、微信/飞书、本地 Agent
  - 冻结：Claude、ChatGPT、Gemini、Antigravity、Cursor、Notion（配合默认 5 分钟 + 高压加速）
  - 自动退：WPS、预览、计算器、系统设置
- **前端 / 全栈 / 后端开发者（16 GB / 32 GB Mac）**：
  - 永活：Terminal / Warp / iTerm2、Docker Desktop、聊天工具
  - 冻结：暂时不看的其他 IDE 窗口、Figma、文档类 Electron 应用（注意：正在跑 `npm run dev` 或编译的 IDE 会被 AI/CPU 活跃保护自动放过，不会误冻）
  - 自动退：偶尔打开查一下的 PDF 预览、办公套件
- **大内存创作者（32 GB / 64 GB / 128 GB MacBook Pro / Mac Studio）**：
  - 内存富余，可主要把长期开着吃后台电量的 Electron 工具放「冻结」省电降温，把高膨胀阈值保留默认比例（35%，上限 16 GB）当内存泄漏预警哨兵用。

---

## 5. 全型号 Mac 比例自适应规则

MemNap **不写死固定 GB/MB 数值**，而是根据本机物理内存自动按比例换算，同时设有合理上下限，保证从 8 GB 轻薄本到 128 GB 工作站都顺手：

- **Swap 加速阈值** = `本机内存 × pressureSwapRatio`（默认 **75%**，下限 `2.0 GB`，上限 `32.0 GB`；注：macOS 内核内存压力一旦偏紧/吃紧也会独立立即加速，因此 Swap 线专门用于兜底“压力绿灯但 Swap 长期偏高”的场景，避免日常 4 GB Swap 就误触发持续加速）
- **单应用膨胀提醒线** = `本机内存 × memoryBloatRamRatio`（默认 **35%**，下限 `1.5 GB`，上限 `24.0 GB`）

### 全型号换算对照表（默认比例）

| Mac 内存规格 | Swap 加速冻结线（75%） | 单应用膨胀提醒线（35%） | 硬件形态自适应 |
| --- | --- | --- | --- |
| **8 GB**（M1/M2/M3 Air/Pro） | **6.0 GB** | **2.8 GB** | 自动显示电池电量 + 安全合盖护栏 |
| **16 GB**（主流 Air/Pro/Mini） | **12.0 GB** | **5.6 GB** | 笔记本显合盖面板，台式机自动精简 |
| **24 GB**（M2/M3/M4 Air/Pro） | **18.0 GB** | **8.4 GB** | 笔记本显合盖面板，台式机自动精简 |
| **32 GB**（Pro / Studio） | **24.0 GB** | **11.2 GB** | 同上 |
| **64 GB**（Max / Studio） | **32.0 GB**（封顶） | **22.4 GB** | 设置滑块下限至 10%，大内存机仍可自由调低 |
| **128 GB+**（Ultra / Studio） | **32.0 GB**（封顶） | **24.0 GB**（封顶） | 同上，封顶值会在设置中明确标注「已封顶」 |

> 在「设置 → 全型号 Mac 比例自适应」里拖动百分比滑块时，界面会**实时显示本机对应的具体 GB 数**，所见即所得。

---

## 6. AI 防误冻机制与异常膨胀哨兵

### 什么情况下绝对不会冻结？
即使某个应用被设为「冻结」且已经在后台超过 5 分钟，只要命中以下任意一条，MemNap 就绝不动它：
1. **系统硬保护名单**：Finder、Dock、输入法、控制中心、窗口管理器、CoreServices 与 MemNap 自身。
2. **当前前台应用**：正在看、正在操作的窗口永远不会被冻结。
3. **正在播放音频**：通过 macOS CoreAudio API 实时探测正在输出声音的进程（听歌、开会、视频播客、AI 语音朗读均不会被冻）。
4. **进程树在干活**：整棵进程树 CPU ≥ `4.0%`、或任意单个子进程 CPU ≥ `2.5%`、或单轮磁盘读写 ≥ `256 KB`（AI 流式回复、MCP 工具执行、后台下载或本地构建均会重置安静计数）。
5. **连续安静校验**：必须连续满足多次安静采样（默认 2 次，约 10 秒）才会真正触发冻结。

### 异常哨兵（失控 CPU & 内存膨胀）
- **后台 CPU 失控**：后台任意子进程持续超过 85% CPU 满载 3 分钟，弹出提醒并标注具体罪魁子进程与 PID。
- **单应用内存膨胀**：「永活」或「冻结」档位应用常驻内存超过本机膨胀比例线时弹出提醒（同类提醒 2 小时冷却一次，不刷屏）。
- **重启策略**：默认**只通知提醒 + 提供「温和重启」按钮**，不擅自重启你的应用；只有当你在设置中主动打开「允许冻结档位膨胀超限时自动温和重启」才会自动执行。

---

## 7. 安全合盖运行与开盖防休眠教学

### 两种防休眠模式的区别
1. **开盖防休眠（免密码）**：适合屏幕开着跑任务、下载或挂脚本，系统不会因空闲息屏休眠，但合上盖子仍会正常休眠。
2. **安全合盖不休眠（仅笔记本，需授权一次）**：适合需要合上屏幕继续跑长任务、编译、AI Agent 或本地服务的场景。

### 为什么比网上随便敲 `pmset` 更安全？
很多人在终端执行 `sudo pmset -a disablesleep 1` 后忘了关，结果合上笔记本塞进背包，电脑在包里继续全速运行，导致严重发热甚至耗尽电池。MemNap 用**无临时文件 Root Watchdog + 哨兵子进程**彻底兜底：
- **只需授权一次**：点 `1h` / `2h` / `4h` 时弹出一次 macOS 原生 Touch ID / 密码框。
- **四重自动免密恢复**（以下任一条件满足，自动执行 `pmset -a disablesleep 0`，**不需要第二次输密码**）：
  1. 选定的倒计时到期（1 / 2 / 4 小时）；
  2. 笔记本拔电且电量降到安全线以下（默认 ≤ **20%**，可在设置中调至 10%–50%）；
  3. 如果开启了「拔掉电源适配器后立即恢复正常休眠」，拔电瞬间即恢复；
  4. 你手动点「关闭」、或退出/重启 MemNap、甚至 MemNap 意外崩溃。
- **历史残留检测**：如果你昨晚曾在别处执行过 `sudo pmset -a disablesleep 1` 忘了关，打开 MemNap 时顶部会立刻弹出醒目的**红色提醒横幅**，点「一键恢复正常休眠」即可清理。

> **物理安全提示**：即使开了合盖不休眠，也请将 MacBook 放在桌面通风处散热，**不要在开启合盖运行时把它放进密闭内胆包或背包里**。

---

## 8. 命令行 CLI 与 Raycast / Agent 集成

打包后的 `dist/memnap`（或 `MemNap.app/Contents/MacOS/MemNap --cli`）可直接用于终端、快捷键、Raycast Script Command 或 AI Agent：

```sh
# 查看系统内存压力、Swap、自适应阈值、休眠状态与 Top 12 应用
./dist/memnap status

# 输出结构化 JSON（方便脚本 / Agent / 状态栏插件解析）
./dist/memnap status --json

# 手动冻结指定后台应用（支持应用名或 Bundle ID 模糊匹配）
./dist/memnap freeze Claude
./dist/memnap freeze com.openai.chat

# 手动唤醒指定已冻结应用
./dist/memnap thaw Claude

# 紧急一键唤醒全部冻结进程，并检查 SleepDisabled 是否残留
./dist/memnap thaw-all
./dist/memnap cleanup
```

> 可将 `dist/memnap` 软链到 `/usr/local/bin/memnap`（或 `~/.local/bin/memnap`），在任何目录直接输入 `memnap status`。

---

## 9. 配置文件详解与手工微调

配置文件保存于：`~/.config/memnap/config.json`（可在菜单栏底部点「**配置**」直接定位打开）。

```json
{
  "allowOptionalAutoRestartOnBloat": false,
  "appPolicies": {
    "com.anthropic.claudefordesktop": "freeze",
    "com.google.antigravity": "freeze",
    "com.google.geminimacos": "freeze",
    "com.kingsoft.wpsoffice.mac": "auto_quit",
    "com.openai.chat": "freeze",
    "com.tencent.xinwechat": "keep_alive"
  },
  "autoQuitAfterSeconds": 1800,
  "bloatAlertCooldownSeconds": 7200,
  "busyCpuPercent": 4,
  "busyDiskIOBytesPerTick": 262144,
  "busyMemberCpuPercent": 2.5,
  "clamshellMinBatteryPercent": 20,
  "clamshellRequireACPower": false,
  "enabled": true,
  "freezeAfterSeconds": 300,
  "memoryBloatRamRatio": 0.35,
  "pollIntervalSeconds": 5,
  "pressureAccelerate": true,
  "pressureSwapRatio": 0.75,
  "quietSamplesRequired": 2,
  "runawayCpuPercent": 85,
  "runawayCpuSeconds": 180,
  "theme": "radiant",
  "version": 2
}
```

- **前向兼容与防误删**：手工编辑时即使漏写某些字段、写混了 Bundle ID 大小写，MemNap 也会自动补全默认值并小写归一化；若不小心写坏了 JSON 语法，MemNap 会自动把原文件备份到 `~/.config/memnap/config.json.bak` 后再回退默认配置，绝不静默清空你的规则。

---

## 10. 常见问题排错与紧急恢复（FAQ）

**Q1：某个应用冻结后，如果我强杀（`kill -9`）了 MemNap，那个应用会卡死吗？**  
不会。每次冻结时，MemNap 都会把被冻进程的 `(pid, startTimeSec)` 原子写入 `~/.config/memnap/frozen-state.json`。重新打开 MemNap 或在终端运行 `./dist/memnap thaw-all` 时，它会自动核对进程启动时间并把全部残留冻结进程安全解冻。

**Q2：为什么我把某个应用冻结了，但活动监视器里它的内存数值没有瞬间变成 0？**  
这是正常现象。冻结（`SIGSTOP`）的作用是让应用彻底停转、不再唤醒冷内存页，从而阻止 Swap 反复读写与 CPU 空耗；之后当其他前台应用需要内存时，macOS 会更顺畅地把已冻结应用的冷页压缩并换出。如果你想立刻把内存和 Swap 彻底归零，应该把该应用设为「自动退」或点击「温和重启」。

**Q3：系统休眠或关机时，已冻结的应用会卡住关机吗？**  
不会。MemNap 监听了 `willSleepNotification`、`willPowerOffNotification`、`applicationWillTerminate` 以及 `SIGINT`/`SIGTERM`，会在系统进入休眠、注销、关机或 App 退出前同步唤醒全部已冻结应用，唤醒后也会重置闲置计时器，避免刚一亮屏就把后台应用立刻冻住。

**Q4：怎么核实电脑当前的合盖休眠是否已经恢复正常？**  
在终端运行：
```sh
pmset -g | grep SleepDisabled
```
看到 `SleepDisabled 0` 即表示合盖休眠完全正常。如果看到 `1`，打开 MemNap 点顶部红色横幅的「一键恢复正常休眠」，或直接执行 `sudo pmset -a disablesleep 0`。

**Q5：如何彻底卸载 MemNap？**  
1. 在 MemNap 菜单栏点「退出」（自动唤醒全部应用并恢复正常休眠）；
2. 删除 `MemNap.app`；
3. 如不再保留个人配置，删除 `~/.config/memnap/` 目录即可（无任何系统内核扩展或后台 LaunchDaemon 残留）。
