# 考勤统计页（Android）

一个仿钉钉「统计」页的 Android 考勤统计应用：单页 WebView + 原生外壳，**点任意数字就地编辑**，数据只存在本机。

- 安装包大小 ≈ 40 KB，无任何第三方依赖、无网络权限、无广告 SDK
- 支持 Android 5.0（API 21）及以上
- 页面全部在一个 `index.html` 里，改样式/改文案不用碰 Java

![统计页](docs/screenshot.png)
![点击数字就地编辑](docs/screenshot-edit.png)

## 功能

| 区块 | 说明 |
| --- | --- |
| 顶部导航 | 「统计」标题、返回、搜索（版式占位） |
| 个人信息 | 头像取姓名末两字，点姓名可直接改名 |
| 日 / 周 / 月 | 三套数据独立保存，切换互不影响 |
| 月份条 | 12 个月横向滑动，一屏 6 个，当月蓝圈；每个月的日/周/月数据各自独立 |
| 指标网格 | 平均工时、出勤天数、出勤班次、休息天数、迟到、早退、缺卡、旷工、外勤、加班、补卡申请 |
| 就地编辑 | 点数字 → 数字变成带蓝色下划线的输入框 → 回车或点别处生效；`Esc` / 返回键取消 |
| 数值着色 | 0 显示浅灰，非 0 显示黑色，迟到/早退/缺卡/旷工大于 0 显示橙色 |
| 统计时间 | 「统计截至」显示进入页面时的本地时间 |
| 持久化 | `localStorage`，关掉重开仍在；返回键在编辑状态下先退出编辑，再按一次退出应用 |

## 目录结构

```
daka-stat/
├── app/
│   ├── build.gradle.kts              # 模块配置（namespace / SDK 版本 / 版本号）
│   ├── proguard-rules.pro
│   └── src/main/
│       ├── AndroidManifest.xml       # 无任何权限声明
│       ├── assets/index.html         # 整个界面（HTML + CSS + 原生 JS）
│       ├── java/com/doubao/daka/
│       │   └── MainActivity.java     # WebView 外壳：资源拦截、JS 对话框、返回键
│       └── res/
│           ├── values/strings.xml    # 应用名
│           ├── values/styles.xml     # 主题、状态栏配色
│           └── mipmap-xxhdpi/ic_launcher.png
├── scripts/build_apk.sh              # 不依赖 Gradle 的命令行构建
├── docs/                             # 截图
├── gradle/wrapper/                   # Gradle Wrapper 8.7
├── build.gradle.kts / settings.gradle.kts / gradle.properties
└── LICENSE
```

## 构建

### 方式 A：Android Studio（推荐）

1. `File → Open` 选择本目录；
2. 等待 Gradle Sync（需要 JDK 17、Android SDK Platform 34、Build-Tools 34）；
3. 运行 `app` 即可，`Build → Generate Signed Bundle / APK` 可打正式包。

命令行等价：

```bash
./gradlew assembleDebug        # 产物：app/build/outputs/apk/debug/app-debug.apk
./gradlew assembleRelease      # 未签名正式包，需自行配置 signingConfigs
```

### 方式 B：只用 SDK 命令行（不装 Gradle）

```bash
export ANDROID_SDK_ROOT=/path/to/android-sdk
./scripts/build_apk.sh
# 产物：build/attendance-stat-unsigned.apk、build/attendance-stat-debug.apk
```

脚本用 `aapt2 + javac + d8 + zipalign + apksigner` 走完整流程；签名用的是本机调试证书（`~/.android/debug.keystore`，不存在会自动生成），仅适合本地安装测试。

## 定制

| 想改什么 | 改哪里 |
| --- | --- |
| 姓名 / 默认示例数据 | `app/src/main/assets/index.html` → `state` 里的 `user` 与 `seedData()` |
| 文案、配色、字号、间距 | 同文件的 `<style>` 与 HTML 结构 |
| 指标项目（增删列） | 同文件的 `FIELDS` 数组 |
| 应用名 | `app/src/main/res/values/strings.xml` |
| 应用图标 | 替换 `app/src/main/res/mipmap-xxhdpi/ic_launcher.png` |
| 包名 | `app/build.gradle.kts` 的 `namespace`/`applicationId`，并把 `app/src/main/java/com/doubao/daka/` 目录与 `MainActivity.java` 首行 `package` 一起改 |

> 页面里的 `HOST = appassets.androidplatform.net` 是本地虚拟域名：`MainActivity` 用 `shouldInterceptRequest` 把请求映射到 `assets/`，这样页面运行在 https 源下，`localStorage` 才能稳定持久化。改包名时不用动它。

## 隐私与数据

- 应用**不声明任何权限**（无网络、无存储、无定位、无读取应用列表）；
- 所有数据保存在 WebView 的 `localStorage`，不上传、不联网、无埋点、无第三方 SDK；
- 卸载应用即清空数据；仓库内的示例数据（张三 / 8.2 等）全部为虚构值；
- 仓库中**不包含**任何签名证书、口令、构建产物或真实考勤截图。

## 发布到 GitHub

```bash
git init
git add .
git commit -m "feat: 考勤统计页 v2.1"
git branch -M main
git remote add origin git@github.com:<你的账号>/<仓库名>.git
git push -u origin main
```

`.gitignore` 已排除 `build/`、`*.apk`、`*.jks`、`*.keystore`、`local.properties` 等，直接提交不会带出构建产物与签名文件。

## 免责声明

本项目仅用于 Android 开发学习与个人记录，**与钉钉（DingTalk）官方无关**，界面版式参考其考勤统计页，相关商标与设计归各自权利人所有。请勿用于伪造考勤记录等违规用途。

## License

[MIT](LICENSE) — 使用前请把 `LICENSE` 里的 `<YOUR NAME>` 换成你自己的名字。
