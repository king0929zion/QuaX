# Halftone 重写进度

## 环境（2026-10-28 重建）
- 新回环镜像 /workspace/work/toolchain/big2.img (14G ext4) 挂载到 ~/big：`sudo mount -o loop /workspace/work/toolchain/big2.img ~/big`
- Flutter 3.47.8 git 浅克隆在 ~/big/flutter（linux-arm64 host 工件已 precache），PUB_CACHE=~/big/pub-cache，环境 ~/env.sh
- 检查脚本 /workspace/work/qcheck.sh <log> <cmd...>：rsync 源码到 ~/big/q 后运行（analyze/test）
- 基线：flutter analyze 无问题

## 阶段
- [x] 1 主题/组件层：lib/halftone/{tokens,theme,motion,widgets,icons}.dart；字体 assets/fonts/halftone (OFL)
- [x] 2 动效：页面推入(-22%+变暗)、rise/fadeIn/shim/pop+burst/roll/flash/按压缩放、大标题折叠、tabs 指示条、底栏弹簧指示条、FAB 隐藏
- [x] 3 逐页（第三轮补：登录/账号/引导页）
- [x] 4 analyze/test/截图
- [ ] 5 APK/zip/README

## 已改页面（第 3 阶段进行中）
- 主框架 home_screen（底栏/抽屉/FAB/淡入）、feed shell（大标题+关注/为你 tabs，ExtendedNestedScrollView）
- 推文行 tweet.dart（网格、动作栏、详情 stats、引用、社区备注、线程）、like 按钮、会话
- 推文详情 status.dart（HalftoneAppBar、detail 参数）、资料页 profile.dart（Banner、方形头像、文字）
- 搜索/趋势 trends_screen + _list
- 测试：test/halftone/ 截图测试；脚本 /workspace/work/qshots.sh；qcheck 用 QDIR=~/big/qa 做 analyze 以免与 test 冲突
- 注意：主题里不能设 tabAlignment.start（非滚动 TabBar 会断言）

## 第三轮（2026-10-28）
- 基线复核：analyze 无问题；全量 flutter test 1019 个（1015 + 4 截图）全过，无需修复
- 引导页 Halftone 化：_page.dart 头部（红色方块图标、"03 / 07" 步骤号 mono、Archivo display 标题、2px 墨线），OnboardingChoice 改为发丝框行；次要按钮 OnboardingPage.secondaryStyle（墨框）；按钮高度 merge 主题样式以保持直角；主题选择器标签改 mono、色块直角
- 账号页 _account.dart：HalftoneAppBar、编号行 HalftoneRow、空状态；登录 WebView 用 HalftoneAppBar(title: 登录)
- 推文详情 status.dart：栏标题 L10n.tweets（"推文"）
- 修复：推文动作行按钮内边距 8（详情页一行放下）+ 列表动作行右缘渐隐；HalftoneTextTabs 全宽（已保存页标签左对齐）；全屏媒体查看拖拽背景固定深色；趋势地点 TabBar 左轴对齐 + 发丝线
- 字体回退加 Noto Color Emoji / Noto Emoji（截图环境用 /workspace/work/shotfonts/NotoEmoji.ttf）；截图 harness 调用 setTimeagoLocales()
- 截图 11 张：01 主页浅色、02 主页深色折叠、03 推文详情（非根页、统计行）、04 资料、05 搜索/趋势（样例趋势数据）、06 设置、07 已保存（含文件夹标签）、08 媒体查看、09 分享底部菜单、10 Articles 阅读（正文为样例文本，夹具无文章正文）、11 引导-登录
- 已知小问题：资料页 tabs 底部双发丝线；设置行图标为灰色 Material 填充图标

## 第三轮补充：Lucide 图标
- lib/halftone/lucide_glyphs.dart 由 /workspace/work/lucide/gen/gen.py 从 lucide-static 1.62.0 生成；HalftoneIcon 继承 Icon（finder/语义不变），1.75 线宽

## 第四轮（2026-10-28）设置页重设计
- 新文件 lib/halftone/settings.dart：
  - HalftoneSettingsGroup：编号（红色 mono 01/02…，位于图标列）+ IBM Plex Mono 小号大写标题（位于文字轴），组间 1.5px 墨线
  - HalftoneSettingsTile：Lucide 图标列（16px）、标题/副标题（56px 文字轴）、右侧 mono 当前值 + 箭头/控件；destructive 红色；disabled 40% 透明
  - HalftoneSettingsDivider：发丝线内缩到文字轴
  - HalftoneSwitch（直角：关=墨框+墨块，开=红底+白块，250ms 缓动，遵循减少动画）、HalftoneRadioMark（直角红色单选）、HalftoneSliderThumb/HalftoneSliderTick（直角红色滑块，主题 sliderTheme 全局生效）
  - HalftonePrefSwitch extends PrefSwitch（重写 State；pref 无值时回退 super.build 同原行为），HalftonePrefChoice（取代 PrefDropdown：右侧显示当前值，点开底部面板单选），HalftonePrefSlider，HalftonePrefValue（跨页面监听 pref 刷新右侧值）
  - 分组标题本地化：halftoneSettingsLabel（zh/ja/en，其余回退英文；L10n 无对应词条）
- 设置主页：01 阅读（通用[当前语言]、推文、媒体、主页）02 外观（主题[当前模式]、无障碍）03 账户 04 数据（导入=红色危险操作，因会覆盖当前设置；导出）05 关于（版本值 mono、贡献、反馈、Discord、许可）
- 子页全部统一：通用、推文、媒体（显示/视频/播放/下载 4 组）、主题、无障碍、主页（红色“重置主页页面”行 + 发丝线复选行）、操作栏自定义（HalftoneAppBar + HalftoneSwitch）
- “隐藏敏感推文”原为 PrefCheckbox，改为开关（同一 bool pref，行为不变）
- 引导页主题选择中的纯黑开关用 TrueBlackPref(compact: true)
- 无障碍源码检查测试 _prefToggles 加入 HalftonePrefSwitch（要求同样包 LabeledPref；所有用法已包）
- 顺手：miscellaneous_services → Lucide settings；gen.py 修复紧凑弧线标志（door-open/zap-off 解析崩溃）；资料页标签栏双发丝线修复（内层 AppBar 无边框、高度=TabBar，TabBar 不画分隔线，只留外层一条）
- 截图：06_settings 重拍；新增 12_settings_general（开关+当前值）、13_settings_choice_sheet（直角红色单选面板）
- 验证：flutter analyze 无问题；全量 flutter test 1028 个全过（1015 + 13 截图）
- README：新增“图标许可”（Lucide ISC）与设置页说明；源码包 /workspace/projects-out/QuaX-Halftone-src.zip

## 第四轮 APK（未完成，按“同一阻碍两种办法失败即停”停止）
- 已就绪：Temurin JDK 25.0.5 aarch64（~/big/jdk25，已导入 gateway-ca）；qemu-user + amd64 交叉库；Flutter SDK FlutterPlugin.kt 加 `FLUTTER_SKIP_NDK_FORCE` 开关（env 存在时跳过 forceNdkDownload）；pub-cache jni-1.1.0/android/build.gradle 去掉 CMake/ndkVersion，改 `jniLibs.srcDirs=['/home/sandbox/big/dartjni-prebuilt']`（原文件 .orig）；engine android-*-release/profile 的 gen_snapshot（qemu 包装）放入 ~/big/flutter/bin/cache/artifacts/engine 并写 android-sdk.stamp；构建脚本 /workspace/work/qapk.sh（每次按当前 HTTPS_PROXY 重写 ~/big/gradle-home/gradle.properties 代理，-Xmx1536m、workers.max=1、daemon=false、Kotlin in-process，flutter pub get --offline 修正 .flutter-plugins-dependencies 路径，--target-platform android-arm64）
- 阻碍：沙箱根文件系统 overlay 是内存盘（6.3G 上限，计入内存 Shmem）。~/big-local.img 放在其上，Gradle 缓存写入 ~/big 即占内存。
  - 办法 1：Gradle 缓存放 ~/big → 缓存 2.1G 后根盘 99%、可用内存 1.3G，Gradle 守护进程在 assembleRelease 配置阶段被杀（DaemonDisappearedException，OOM）。
  - 办法 2：清理（删 qa、debug 引擎目录、fstrim）后把 caches 软链到 JuiceFS（/workspace/work/gradle-caches）→ flutter_tools/gradle/build.gradle.kts 脚本编译 “Unresolved reference JvmTarget / gradlePlugin”（Kotlin 编译器读 JuiceFS 上的插件 jar 失败，与此前 android.jar I/O 错误同类）。已删除该 JuiceFS 缓存。
- 下次可试：更大内存的沙箱；或只把非 jar 内容（pub-cache、Flutter SDK 的 dart 部分）移到 JuiceFS、给 Gradle 缓存腾出内存盘空间；或在别处（CI/本地）用 README 的命令构建：`QUAX_KEYSTORE_PROPERTIES=… flutter build apk --release --target-platform android-arm64`

## 第五轮（2026-10-28）Limrun 远程构建
- `lim run` 对本项目只会克隆 iOS 样例 app（已移出到 /workspace/work/limrun-sample-native-app，其创建的 iOS 实例已删除），改用 `lim gradle` 远程构建（x86_64，32 核，标准 Flutter SDK / pub-cache，无本地 qemu/NDK 补丁）
- 新增构建文件：
  - `mise.toml`：java = temurin-25，flutter = 3.47.8-stable（远程 mise 自动安装）
  - `tool/limrun_build.sh [release|debug]`：mise install → pub get → dart_pubspec_licenses / intl_utils / flutter_iconpicker 生成 → flutter build apk
  - `android/app/build.gradle`：release 无 keystore 时回退 debug 签名（有 keystore 时行为不变）
- 用法：`npx -y lim gradle run -- bash tool/limrun_build.sh release`，`lim gradle pull-file build/app/outputs/flutter-apk/<apk>` 取回
- 远程构建修复：① 被 .gitignore 排除的生成图标（assets/icon-*.png、android res drawable-*/mipmap-*）需同步：`--include '^assets/icon-[^/]*\.png$' --include '^android/app/src/main/res/(drawable|mipmap)-[^/]+(/.*)?$'`；② flutter_iconpicker 非常量 IconData → 加 `--no-tree-shake-icons`（与上游 CI 一致）
- 结果：release APK（95.2MB，全 ABI，debug 签名）→ /workspace/projects-out/QuaX-Halftone-release.apk；已在 Limrun 模拟器安装并启动（引导页 Halftone 风格）
- 已知问题：引导首页 on-device 插画（黑色人形+锁）尺寸溢出，盖住介绍文字（模拟器 360dp 宽下截图 limrun_running.png）
