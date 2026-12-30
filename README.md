# 猪培根桌宠 · 纯原生 macOS 版 (`bacon-pig-mac`)

> **上游来源与致谢（Upstream Attribution）**  
> 本项目基于 **ApplePig Lab 苹果猪实验室** 发布的开源发布仓库 [**ApplePiglab/applepiglab.github.io**](https://github.com/ApplePiglab/applepiglab.github.io)（官网：[https://applepiglab.github.io/](https://applepiglab.github.io/)，对应上游发布版本：**Windows V1.0.3 / [`v1.0.3`](https://github.com/ApplePiglab/applepiglab.github.io/releases/tag/v1.0.3)**）的功能设计与交互体验，从零使用 **Swift + AppKit + SwiftUI** 完整开发的**纯原生 macOS 桌面宠物**。
>
> 为尊重原角色及上游作者版权，**本仓库仅开源纯原生 macOS Swift 源代码与构建脚本，不直接分发任何第三方角色图片、音频或二进制资源文件**；构建时通过脚本从上述上游官方公开 Release 在本地自动提取素材。

---

## 核心特性

- **纯原生 macOS 体验**：Swift + AppKit + SwiftUI + AVFoundation + CoreGraphics 原生构建，Apple Silicon (`arm64`) / macOS 13+，零 Electron / Python 运行时 / Wine / .NET 依赖。
- **悬浮桌宠 & 顶部菜单栏**：透明无边框置顶窗口、多桌面与全屏空间跟随、自由拖拽记位置与「恢复默认位置」、**超小 / 小 / 中 / 大 / 超大** 5 档尺寸、右键与 `Control + 单击` 双触发、顶部菜单栏图标随时召回。
- **鼠标穿透防锁死优化（macOS 专属增强）**：
  - 开启「鼠标穿透」后，**按住 `⌥ Option` 键**即可临时恢复点击、右键与拖动，并在培根下方弹出「🔓 点击取消鼠标穿透」快捷按钮（无需额外系统权限）；
  - 顶部菜单栏图标旁显示 `穿透` 提示，下拉菜单第一项即为「🔓 取消鼠标穿透」；
  - 从 Spotlight / 应用程序重新打开 App 也会自动解除穿透并召回培根。
- **159 款高清表情 & 4 种陪伴模式**：自由陪伴、工作陪伴（办公联动）、学习陪伴、摸鱼模式；支持自动换表情、自动睡眠（先打盹 20 秒后入睡与「唤醒培根」）、戳戳升级情绪/抱抱/哄哄、悬停快捷栏与悬停观察、20 套主动互动气泡与回应选项。
- **键鼠实时联动 & 8 套办公配色**：61 键 ANSI 键帽按压高亮 + 左右猪蹄动态敲击 + 5 帧鼠标点击/滚轮联动 + 连击计数；完整支持 **培根粉 / 抹茶旦旦绿 / 暖暖熊棕 / 大王子黄 / 复古奶油 / 静谧蓝 / 香芋紫 / 深夜黑** 8 套配色、微笑/O 型嘴形象切换，以及独立键盘/鼠标音效与音量滑块。
- **专注计时 & 46 款专注纪念卡册**：自定义专注与休息时长、桌面倒计时浮条、完成提示音；完成后由 CoreGraphics 合成 `680×1320` 高清纪念票（涵盖普通 / 特别 / 稀有与「彩虹镭射」隐藏款），自动入册并支持按月份/稀有度筛选、原图预览和 PNG 导出。
- **培根游乐场 / 小花园 / 培根日记**：
  - 人猪猜拳（三局两胜，平局重来）、培根奶茶点单、培根表情盲盒（7 主题）、敲木鱼（+1 功德动效与木鱼音效）；
  - 培根小花园（小春花 / 太阳花 6 阶段成长，10 分钟浇水冷却，完成专注 +20、工作/学习每满 30 分钟 +5）；
  - 培根日记按日汇总陪伴时长、键鼠次数、专注、木鱼、花花与奶茶记录。
- **培根便签 / 待办事项 / 心情月历**：5 种便签底色、4 种纸张纹理（纯色 / 横线 / 星星 / 复古）、置顶与历史管理、今日/全部待办事项、心情月历及自动/手动代表心情统计。
- **macOS 系统集成**：开机自启动（`~/Library/LaunchAgents/`）、单实例保护、本地 JSON 自动备份（`~/Library/Application Support/BaconPigMac/`）与一键导出备份。

---

## 本地构建与安装

### 环境要求
- macOS 13.0+（已验证 macOS Tahoe / Apple Silicon）
- Xcode Command Line Tools（`xcode-select --install`）
- 7-Zip（用于从上游官方 Windows 安装包本地提取素材）：

```bash
brew install sevenzip
```

### 一键拉取上游素材并编译打包 `.app` & `.dmg`

```bash
git clone https://github.com/wangyam1/bacon-pig-mac.git
cd bacon-pig-mac

# 1. 从 ApplePig Lab 官方 v1.0.3 Release 本地提取素材并生成 macOS 图标
python3 Scripts/prepare_assets.py

# 2. 编译 Release 并打包 dist/猪培根桌宠.app 与 dist/BaconPig-V1.0.3-macOS-arm64.dmg
./Scripts/build_app.sh

# 3. 安装到应用程序目录并启动
cp -R "dist/猪培根桌宠.app" /Applications/
open -a "/Applications/猪培根桌宠.app"
```

> 若你本机已下载过上游安装包，可直接传入本地路径避免重复下载：  
> `python3 Scripts/prepare_assets.py --installer ~/Downloads/BaconPig-V1.0.3-Windows-Setup.exe`

---

## 权限说明（全局键盘联动）

macOS 要求授予「辅助功能」权限后才能在其他软件中监听全局键盘敲击：
- 右键小猪（或点击顶部菜单栏小猪图标）→ **键鼠设置 → 键盘与鼠标音效…** → 点击 **前往授权**，在「系统设置 → 隐私与安全性 → 辅助功能」中勾选 **猪培根桌宠** 即可。

---

## 目录结构

```text
bacon-pig-mac/
├── Package.swift                           # SwiftPM 工程配置
├── Sources/BaconPigMac/
│   ├── main.swift                          # 应用入口
│   ├── AppDelegate.swift                   # 菜单栏、右键菜单与多窗口调度
│   ├── Models/
│   │   ├── AppModels.swift                 # 数据模型与主题配色
│   │   └── Catalogs.swift                  # 46 款纪念卡、盲盒主题与 61 键键位映射
│   ├── Services/
│   │   ├── AssetManager.swift              # 高清表情、办公套件、花园与票面资源加载
│   │   ├── DataStore.swift                 # 本地 JSON 持久化、自动备份与开机自启
│   │   ├── FocusTicketRenderer.swift       # CoreGraphics 680x1320 纪念票渲染器
│   │   ├── InputMonitor.swift              # macOS 全局/本地键鼠事件监听
│   │   ├── PetController.swift             # 桌宠状态机、互动气泡、专注与防锁死穿透
│   │   └── SoundManager.swift              # AVAudioPlayer 低延迟音效池
│   ├── Pet/
│   │   ├── OfficeDeskView.swift            # 键鼠联动桌面与左右猪蹄动画
│   │   ├── PetOverlayView.swift            # 透明悬浮桌宠、快捷栏、气泡与拖拽交互
│   │   └── PetWindowController.swift       # NSPanel 悬浮窗管理
│   └── Views/
│       ├── FocusViews.swift                # 专注计时设置、获得纪念卡弹窗与卡册
│       ├── PlaygroundView.swift            # 猜拳、奶茶点单、表情盲盒
│       ├── GardenView.swift                # 培根小花园
│       ├── DiaryView.swift                 # 培根日记
│       ├── NotebookView.swift              # 便签、待办事项与心情月历
│       └── SettingsAndPickerViews.swift    # 睡眠/换表情设置、音效权限与表情选择器
└── Scripts/
    ├── prepare_assets.py                   # 从上游官方 Release 本地提取素材并生成图标
    └── build_app.sh                        # Release 编译、.app 打包签名与 .dmg 构建
```

---

## 版权与开源协议

- 本仓库中的 **macOS 原生 Swift 源代码与构建脚本** 采用 [MIT License](LICENSE) 开源。
- 本项目基于上游仓库 [**ApplePiglab/applepiglab.github.io**](https://github.com/ApplePiglab/applepiglab.github.io)（**ApplePig Lab 苹果猪实验室**，非官方同人桌宠）进行 macOS 端独立重写与适配。
- **猪培根原角色及相关图片、音效素材版权均归原权利人及上游作者所有**，本仓库不包含亦不重新分发上述素材文件，仅供个人学习与交流使用。
