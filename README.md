# 工具箱 ToolBox —— iOS 多功能工具

一个原生 SwiftUI 写的 iPhone App,包含两个功能:

- ⏳ **倒计时**:创建多个倒计时,App 内实时显示 天/时/分/秒,到期有通知提醒
- 📱 **桌面小组件**:主屏幕显示最近的一个倒计时,点击跳回 App
- 📁 **文件管理**:管理 App 自己的文件,支持浏览、新建文件夹、复制、移动、重命名、删除、导入导出

---

## ⚠️ 先说清楚两个 iOS 限制

1. **文件管理不是"全盘浏览器"**。iPhone 的沙盒机制决定了 App 只能管理自己内部的文件,以及你通过系统"文件"App 主动导入的文件。做不到安卓 ES 那种扫描整个手机存储——这是苹果的系统限制,所有 App 都一样。
2. **桌面小组件不能秒级刷新**。iOS 小组件按系统预算刷新,本 App 的小组件按小时更新数字,小时以内的精确倒计时在 App 内看。秒级跳动只在 App 打开时可见。

---

## 项目结构

```
ToolBox/
├── ToolBox.xcodeproj/
│   └── project.pbxproj          # Xcode 工程(App + Widget 两个 target)
├── ToolBox/                     # 主 App
│   ├── ToolBoxApp.swift         # 入口
│   ├── ContentView.swift        # Tab 主界面
│   ├── Models/
│   │   ├── CountdownStore.swift # 倒计时逻辑 + 通知 + Widget 刷新
│   │   └── FileStore.swift      # 文件增删改查
│   ├── Views/
│   │   ├── CountdownListView.swift
│   │   ├── CountdownEditView.swift
│   │   └── FileManagerView.swift
│   ├── Info.plist
│   └── ToolBox.entitlements     # App Group 权限
├── ToolBoxWidget/               # 桌面小组件 target
│   ├── ToolBoxWidget.swift
│   └── ToolBoxWidget.entitlements
├── Shared/                      # App 与 Widget 共用代码
│   ├── CountdownEvent.swift     # 数据模型
│   ├── SharedStore.swift        # App Group 数据共享
│   ├── CountdownFormatter.swift # 时间格式
│   └── Color+Hex.swift
└── codemagic.yaml               # 云端构建配置
```

**数据共享原理**:App 和 Widget 通过同一个 App Group(`group.com.example.toolbox`)的 UserDefaults交换倒计时数据。当你在 App 里增删改倒计时,会自动通知 Widget 刷新。

---

## 完整使用流程(从代码到手机)

### 第 1 步:把代码推到 GitHub

这个项目目前在本地,需要先推到你的 GitHub 仓库(可以用之前那个 Token 方式,或新建一个仓库):

```bash
cd E:\iMAC\ToolBox
git init -b main
git add .
git commit -m "ToolBox iOS app"
git remote add origin https://github.com/<你的用户名>/<仓库名>.git
git push -u origin main
```

> 如果这台机器连不上 github.com(国内网络常见),我可以像上次那样用 API 帮你推。

### 第 2 步:Codemagic 云端编译出 IPA

1. 打开 https://codemagic.io/start,用 GitHub 登录
2. **Add application** → 选你刚推的仓库
3. 配置方式选 **codemagic.yaml**
4. 点 **Start new build**,选 `ios-unsigned-ipa` 工作流
5. 等 5-10 分钟,构建完成后在 **Artifacts** 下载 `ToolBox-unsigned.ipa`

> 出的是**未签名 IPA**——正常,因为侧载时 SideStore 会用你的免费 Apple ID 重新签名。

### 第 3 步:用 SideStore 装到 iPhone

沿用你之前那套 SideStore 环境(如果还没装,见 `E:\iMAC\SIDESTORE_GUIDE.md`):

1. 把 IPA 传到手机(微信文件助手 / 邮件 / AirDrop)
2. 打开 SideStore → My Apps → 左上角 **+** → 从文件安装 → 选 IPA
3. 签名安装完成后,桌面出现"工具箱"图标

### 第 4 步:添加桌面小组件

1. 回到主屏幕,长按空白处进入编辑模式
2. 点左上角 **+**(或搜索"工具箱")
3. 选"工具箱" → 选小/中尺寸 → 添加
4. 小组件会显示最近的倒计时

### 第 5 步:每 7 天续签

打开 WiFi + SideStore 的 VPN → SideStore → My Apps → **Refresh All**。数据不会丢。

---

## 打包前要改的地方(重要)

用免费 Apple ID 侧载时,Bundle ID 必须是**全球唯一**的,否则可能和别人冲突导致安装失败。构建前请让我把这两个 ID 改成你专属的:

- `com.example.toolbox` → 例如 `com.你的名字.toolbox`
- Widget:`com.example.toolbox.ToolBoxWidget` → 对应改

App Group(`group.com.example.toolbox`)也要一起改,且必须与 Bundle ID 的团队前缀匹配正式签名——侧载场景下保持默认通常也能工作,遇到了再调。

把你想用的名字告诉我,我改好并推送。

---

## 常见问题

**Q: 小组件显示"打开 App 添加倒计时"?**
A: App 和小组件的数据通过 App Group 共享。先打开一次 App 添加倒计时,小组件会自动读到。如果没更新,手动刷新一次时间线(增删改倒计时会触发)。

**Q: 文件管理里的文件在哪能看到?**
A: 在"文件"App → 我的 iPhone → 工具箱,可以看到 App 的 Documents 目录。你也可以通过 App 内的"导入文件"从系统文件选择器把外部文件复制进来。

**Q: 通知不弹?**
A: 首次打开 App 时会请求通知权限,需要点"允许"。倒计时到期时会发本地通知。

**Q: 能用 Mac 直接编译吗?**
A: 可以。双击 `ToolBox.xcodeproj` 用 Xcode 打开,选模拟器或真机,Command+R 运行。但需要先在 Signing 里配你的 Apple 账号。

---

## 技术说明

- 最低系统:iOS 17.0(使用了 Widget 的 `containerBackground` 等新 API)
- 语言:Swift 5 / SwiftUI
- 无第三方依赖,纯系统框架
- Widget 时间线:按小时生成 entry,两小时后请求刷新,兼顾电量和数据同步
