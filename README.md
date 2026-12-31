# 定格展映 · 平板离线照片放映 App

iPad（当前验收机：iPad Air 5，iPadOS 27.2.1）与 Android 平板通用的离线照片放映应用：纯本地相册（导入复制进沙盒）、不联网、展示态常亮不熄屏、4 槽位轮播 + 滚动字幕 + 留白文字。

- 技术栈：Flutter 3.47.8 / Dart 3.13.7，M0 阶段零第三方依赖
- 包名 / Bundle ID：`com.dinggezhanying.app`（Android `applicationId` 与 iOS `PRODUCT_BUNDLE_IDENTIFIER` 一致）
- 设计基准：1600×1000 画布等比 `contain`；iPad Air 5 逻辑 1180×820pt 时缩放 0.7375（上下各 41.25pt 黑边）；4:3 专用母版（1366×1024）排入 M0.5

## 目录

```
lib/
  app.dart                  MaterialApp + 深色主题
  core/                     设计 token（theme.dart）、常亮通道（keep_awake.dart）
  domain/                   调度表编译器（schedule.dart，ADR-004 三分支）、演示数据（demo_data.dart）
  features/home/            M0 入口页：3 套演示预设
  features/showcase/        展示态：四槽位、双缓冲淡入、滚动字幕、控制层、性能指标
android/                    Kotlin MainActivity：FLAG_KEEP_SCREEN_ON 通道
ios/                        AppDelegate.swift：isIdleTimerDisabled 通道；仅 iPad（TARGETED_DEVICE_FAMILY = 2）
test/                       调度 5 例 + 展示冒烟 2 例（16:10 与 iPad Air 5 尺寸）
.github/workflows/          ios-unsigned.yml：云端 macOS 构建未签名 IPA（无 Mac 出包路线）
```

## 本地开发（Windows）

```bash
flutter pub get
dart analyze          # 当前 0 issue
flutter test          # 7/7 通过
```

Android 出包（注意：用户名含中文时需在英文路径副本构建）：

```bash
flutter build apk --release
```

iOS 包（本机无 macOS）：推送到 GitHub 公开仓库后在 Actions 手动运行 `ios-unsigned`，下载 `dingge_zhanying-unsigned.ipa`，在 Windows 用 Sideloadly / 爱思助手以免费 Apple ID 签名安装到 iPad（7 天有效，过期重签即可，数据保留）。

## 阶段

- M0 展示引擎原型：✅ 代码完成（Android 模拟器验证通过；iPad 真机待验）
- M0.5 4:3 专用母版（提前）：Air 5 满屏不留黑边
- M1 展示闭环：导入复制、转码、SQLite、方案与编辑器
