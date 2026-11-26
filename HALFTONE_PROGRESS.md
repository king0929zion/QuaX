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
- [x] 5 APK/zip/README（第六轮：v4.21.1，正式签名 quax-halftone.jks）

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

## 第五轮（2026-10-28）Limrun 远程构建（历史记录：Limrun 额度已用尽，构建改用 InstaBox，见第六轮）
- `lim run` 对本项目只会克隆 iOS 样例 app（已移出到 /workspace/work/limrun-sample-native-app，其创建的 iOS 实例已删除），改用 `lim gradle` 远程构建（x86_64，32 核，标准 Flutter SDK / pub-cache，无本地 qemu/NDK 补丁）
- 新增构建文件：
  - `mise.toml`：java = temurin-25，flutter = 3.47.8-stable（远程 mise 自动安装）
  - `tool/limrun_build.sh [release|debug]`：mise install → pub get → dart_pubspec_licenses / intl_utils / flutter_iconpicker 生成 → flutter build apk
  - `android/app/build.gradle`：release 无 keystore 时回退 debug 签名（有 keystore 时行为不变）
- 用法：`npx -y lim gradle run -- bash tool/limrun_build.sh release`，`lim gradle pull-file build/app/outputs/flutter-apk/<apk>` 取回
- 远程构建修复：① 被 .gitignore 排除的生成图标（assets/icon-*.png、android res drawable-*/mipmap-*）需同步：`--include '^assets/icon-[^/]*\.png$' --include '^android/app/src/main/res/(drawable|mipmap)-[^/]+(/.*)?$'`；② flutter_iconpicker 非常量 IconData → 加 `--no-tree-shake-icons`（与上游 CI 一致）
- 结果：release APK（95.2MB，全 ABI，debug 签名）→ /workspace/projects-out/QuaX-Halftone-release.apk；已在 Limrun 模拟器安装并启动（引导页 Halftone 风格）
- 已知问题：引导首页 on-device 插画（黑色人形+锁）尺寸溢出，盖住介绍文字（模拟器 360dp 宽下截图 limrun_running.png）

## 第六轮（2026-11-04）合入上游 v4.21.0 + v4.21.1、引导页修复、正式签名
- 状态：已合入 v4.21.1（含 v4.21.0）；release APK 已用正式签名 quax-halftone.jks；引导页插画遮字已修复。Limrun 额度用尽，构建改用 InstaBox。
- Git：本地分支 `halftone`。`764f935f` = 原 Halftone 改动（基于 v4.20.1）一次性提交；`3cd67aec` = `git merge v4.21.1`（上游 tag 已 fetch）；之后为 Spaces 样式/截图/测试提交。
- 冲突解决（6 个文件）：
  - home_screen.dart：保留 HalftoneNavBar，`_select` 改用上游 `FeedScrollController.scrollToTop(animate: true)`
  - _feed_shell.dart：保留 ExtendedNestedScrollView + 上游 MultiProvider（FeedRefreshController + FeedScrollController）
  - tweet.dart / profile.dart：保留 Halftone 文本样式，`displayRichText(parts, linkStyle(context))`（上游新签名）
  - _entities.dart：采用上游（链接颜色由 linkStyle = colorScheme.primary = Halftone accent 统一给出）；删除 HalftoneLinks 全局变量（main.dart、shot_harness 同步删除）
  - settings/_posts.dart：上游新开关“保留时间线位置”(optionKeepFeedOffset) 以 HalftonePrefSwitch 加入“行为”组，图标 Lucide locate-fixed
- Lucide 生成脚本 /workspace/work/lucide/gen/gen.py（备份 gen.py.bak-v4.20）新增映射：graphic_eq→audio-lines、mic、mic_off、event→calendar-clock、schedule→clock、open_in_browser→globe、replay_10→undo-dot、forward_10→redo-dot、key_off→key-round；设置 keepFeedPosition→locate-fixed（共 160 字形）
- Spaces Halftone 化：space_card（发丝框+顶部 2px 墨线/直播红线、mono “SPACE”、方形主持人框、直角 FilledButton：直播红/录音墨/无录音灰）、space_status（mono，红色方块代替圆点）、space_screen（HalftoneAppBar、Archivo 28 标题+2px 墨线、方形状态标签、HalftoneSection 分组）、space_player（直角墨色播放键、2px 轨道、mono 时间/倍速、Lucide 快退快进）；release_notes_card（title/mono/Lucide）
  - 注意：HalftoneType 的 tracking 是 em 倍数（letterSpacing = tracking × size），只能用 ±0.0x 量级
- 引导页 bug 根因：OnDeviceAnimation 的掉落图标在 `Positioned(left: 0, right: 0)` 里，被拉成 260 宽，HIcon 的 painter 按 `size.width/24` 缩放 → 图标放大约 9 倍、溢出盖住说明文字。修复：
  - HIcon painter 在最大居中正方形内绘制（min(宽,高)），全局防止被拉伸的图标溢出
  - 动画内图标外包 Center；锁改为直角墨色方块；动画 Stack 改 Clip.hardEdge
  - 新测试：onboarding_wizard_test “Should keep the drawing off the welcome text on a {small phone 320×568dp, 360dp phone, Pixel 10, tall phone}”（图标正方形、在绘图区内、说明文字在绘图下方不重叠、选项在文字下方）
  - 截图：14_onboarding_welcome_small / 14_onboarding_welcome_360dp、15_space_cards、16_space_screen（/workspace/projects-out/QuaX-Halftone-shots/）
- 构建（InstaBox nb，m_agqyoglt2lpjvjcvxv7uapbkdm，x86_64，HTTP API）：/data/tools/{jdk25（Temurin 25.0.5）, flutter（3.47.9）, android-sdk（platforms 37.0/36、build-tools 36/37、NDK 29.0.14206865、CMake 3.22.1 由 AGP 自动装）}；PUB_CACHE=/data/pub-cache，GRADLE_USER_HOME=/data/gradle-home（gradle.properties：-Xmx3g、workers.max=2、kotlin daemon 1.5g）
  - 脚本 /workspace/work/qx421/{setup.sh, build.sh, ib.sh}；源码以 tgz PUT 到 /data/work（不含 keystore/properties）；build.sh：pub get → licenses/intl_utils/iconpicker 生成 → generate_icons.py（venv）→ analyze → `flutter build apk --release --no-tree-shake-icons`（无 keystore → debug 签名）→ flutter test --concurrency=2
  - 本地重签：apksigner 34（~/jdk21 运行 jar）`--ks quax-halftone.jks`，密码经环境变量传入不落盘；Gradle 输出 .so 已 16K 对齐且未压缩，apksigner 保持对齐（已用脚本核对 15 个 .so 偏移 %16384==0）；zipalign 34（qemu-x86_64）`-c -p 4` 通过
- 验证：flutter analyze 无问题；全量 flutter test 1137 个全过、0 失败、0 跳过（含 4 个引导页尺寸测试与 4 张新截图测试）；APK com.teskann.quax.halftone / versionName 4.21.1 / versionCode 400001059 / minSdk 24 / targetSdk 37 / arm64-v8a+armeabi-v7a+x86_64；证书 SHA-256 58:2A:78:7F:…:99:96 与 quax-halftone.jks 一致
- 注意：旧 v4.20.1 APK 为 debug 签名，签名不同，设备上需先卸载旧 QuaX Halftone 再装新版（数据会清空，可先在设置里导出）

## 第七轮（2026-11-12）
- 合并上游 v4.23.0（含 v4.22.0），合并提交 067639d5，共 12 个冲突已解决。
- 订阅页、分组编辑器、X 列表/社区、搜索列表页签、Spaces 录音下载均已改成 Halftone 样式。Lucide 图标增至 173 个。
- 4.23.0 / 400001061，使用 quax-halftone.jks 签名。flutter analyze 无问题。全量测试 1344 个全部通过。

## 第八轮（2026-11-15）实用功能 + 全局打磨，4.23.0+halftone.1 / 400001062
- 审查范围：时间线（PaginatedTweetList / 分组 / 推荐）、推文详情、资料页、搜索、订阅、设置各子页、Spaces、引导页、媒体查看器与既有截图 01–26。主要问题：全应用 17 处 Material 圆形转圈（非 Halftone）；时间线首屏无骨架、空列表是裸 Text；EmojiErrorWidget（敏感账号/无推文等整页空态）仍是 Material ElevatedButton + 大号 emoji；行内错误长文本会横向溢出；StatusCard 标题仍用 Material 字体；ScaffoldErrorWidget 用原生 AppBar；全应用几乎没有触感反馈（只有收藏夹 2 处）；HalftoneSwitch 触控区 44×40 小于 48dp；媒体查看器无长按菜单；检查更新按完整 versionName 比较，加后缀会误报。深色 token 文字对比度均 ≥4.9:1（mute 7.2、accent 6.0），发丝线 1.3:1 为设计稿原值未改。
- 新功能（纯客户端）：
  - 静音过滤：lib/tweet/mute_filter.dart（关键词全文/转推/引用匹配、不区分大小写；@账号、x.com 链接自动归一）；设置 → 推文 → 静音过滤（lib/settings/_mute.dart）；PaginatedTweetList 中折叠为 MutedChainRow，点开显示；`applyMuteFilter: false` 用于搜索。pref：mute.words / mute.accounts（换行分隔字符串，可随设置导出）
  - 新推文提示 + 回到顶部：lib/tweet/new_posts_pill.dart；刷新后统计插到旧首条之上的新会话数，离开顶部时显示“↑ N 条新推文”；离顶部 >2 屏且上滑 >48px 时显示“↑ 回到顶部”；点击优先用 FeedScrollController.scrollToTop，否则滚动到 minScrollExtent（兼容 center/anchor 布局）
  - 媒体查看器长按菜单：保存 / 分享 / 复制图片链接 / 浏览器打开（Semantics 容器 + 标签，过无障碍测试）
  - 深色模式定时：主题模式新增 scheduled；theme.dark_from / theme.dark_until（默认 22 / 7）；lib/halftone/schedule.dart；main.dart 按下一个切换整点设 Timer 重建
  - 正文行距：tweets.line_height（compact −0.2 / standard / relaxed +0.25），lib/tweet/text_spacing.dart，作用于时间线与详情正文
- UI 打磨：HalftoneLoading（lib/halftone/states.dart，2px 轨道红块，减少动画时静止，读屏“加载中”）替换 17 处转圈（保留视频、按钮内与 space_card/space_screen 顶栏的小转圈，后两者有既有测试约束）；HalftoneTweetSkeleton 首屏骨架；时间线空态 HalftoneEmpty；EmojiErrorWidget 重排（发丝方框符号、Archivo 标题、Outlined/Filled 直角按钮）；InlineErrorWidget 红色图标 + mono + Flexible 防溢出；StatusCard 2px 级别色顶线 + Archivo 标题；ScaffoldErrorWidget → HalftoneAppBar；HalftoneHaptics（lib/halftone/haptics.dart，pref accessibility.haptics，默认开）用于点赞、收藏、底栏切换、开关、单选、下拉刷新、长按菜单；HalftoneSwitch 触控区 48×48
- 文案：lib/halftone/strings.dart（HalftoneStrings，zh/ja/en，其余回退英文），不改上游 ARB
- Lucide：gen.py 备份 gen.py.bak-v4.23，新增 arrow-up-to-line、image-down、message-square-off、user-x、vibrate、moon-star、sunset、sunrise、unfold-vertical、loader（183 个字形）
- 版本：pubspec 4.23.0+400001062；构建用 `--build-name=4.23.0+halftone.1 --build-number=400001062`（Flutter/AGP 接受）；main.dart `upstreamVersionOf()` 去掉 +后缀再与 GitHub tag 比较
- 测试：新增 test/tweet/mute_filter_test.dart、test/halftone/schedule_test.dart、test/halftone/halftone_round8_test.dart（截图 27–35 带断言：增删关键词、链接归一、48dp 触控、新推文计数与回顶、长按菜单、定时小时行、骨架、空态方框宽度、读屏标签）；accessibility_labels_test 抓到长按图片缺标签，已修
- 截图：27_mute_settings、28_feed_muted、29_new_posts_pill、30_media_long_press、31_theme_scheduled、32_feed_skeleton、33_empty_state_dark、34_accessibility、35_mute_settings_dark
- 构建：InstaBox nb，脚本 /data/work/b8.sh（analyze + build）、/data/work/test8.sh（先杀 Gradle/Kotlin 守护进程再全量测试 + 截图）；APK 分 30MB 块拉回本地，md5 校验后用 /workspace/work/qx423/sign.sh 本地签名
- 验证（最终）：flutter analyze “No issues found”；全量 flutter test 1371 个全部通过（第七轮 1344 + 本轮 27）；APK com.teskann.quax.halftone / versionName 4.23.0+halftone.1 / versionCode 400001062 / minSdk 24 / targetSdk 37 / arm64-v8a+armeabi-v7a+x86_64；证书 SHA-256 58:2A:78:7F:…:99:96；15 个 .so 未压缩且 16K 对齐；zipalign -c -p 4 通过。签名同第七轮，可直接覆盖升级 4.23.0。
- 未做 / 留待下轮：时间线推文“更多”菜单里一键静音该作者（需改 TweetAction 枚举与操作栏自定义）；静音过滤暂不作用于推文详情页的回复和资料页时间线；横屏/平板专用布局未做；space_card、space_screen 顶栏与视频控件仍是小圆形转圈；深色发丝线保留设计稿原值（对比 1.3:1）。

## 第九轮（2026-11-19）合并 v4.23.1 + 动效统一 + 网点插画 + 一键静音作者，4.23.1+halftone.2 / 400001063
- 合并上游 v4.23.1（Flutter 3.50.0 / Dart 3.14、AGP 9.3.3、Gradle 9.5.0、Kotlin 2.4.21）。冲突：lib/main.dart、lib/tweet/tweet.dart、pubspec.yaml（另 README、folder_picker、group_appearance_sheet、_media、_video_controls 有二次修改）。上游新增“下载全部媒体”操作按钮（默认关闭）映射 Lucide folder-down；dart_twitter_api 导出的 Size 与 Flutter 冲突，改为 `show Media` 导入。
- 动效统一：HalftoneDurations 时长刻度 + Halftone ease；lib/halftone/motion_kit.dart（8 处底部面板、弹出菜单、12 处对话框 showHalftoneDialog）；底栏图标落下回弹、收藏 HTick、点赞网点飞散；散落硬编码时长统一并尊重“关闭动画”。
- SVG/CustomPainter 插画（lib/halftone/doodles.dart、lib/halftone/refresh.dart，无新依赖）：下拉刷新网点（6 处替换 Material 刷新圈）、空状态、离线（放在错误卡片下方）、其他错误套印错位、侧边栏 Halftone 标志、引导页 Logo 网点浮现、回到顶部/新推文箭头。RepaintBoundary 隔离，播完静止，减少动画时直接末帧。
- 实用：推文“更多”菜单“静音 @作者”+ 撤销提示，当前列表立即折叠；静音过滤作用于详情页回复（主推文与上文不折叠）和资料页时间线（主人自己的推文不折叠）。注意上游默认关闭“更多”按钮，需在 设置 → 推文 → 自定义操作栏 开启。
- 测试：新增 test/halftone/halftone_round9_test.dart（截图 36–47 带断言）；errors_test 的 2 个失败（错误插画位置）已通过把插画移到卡片下方修复。
- 截图：36_refresh_pulling、37_refresh_refreshing、38_empty_feed、39_offline_dark、40_error_glitch、41_mark_reveal_lift、42_like_burst、43_dialog、44_profile_mute、45_more_mute_author、46_muted_toast、47_reduced_motion
- 构建：InstaBox /data/work/all9.sh（analyze → 全量 test + 截图 → `flutter build apk --release --no-tree-shake-icons --build-name=4.23.1+halftone.2 --build-number=400001063`）；APK 30MB 分片拉回、md5 校验，/workspace/work/qx9/sign9.sh 本地签名。
- 验证（最终）：flutter analyze “No issues found”；全量 flutter test 1405 个全部通过；APK com.teskann.quax.halftone / versionName 4.23.1+halftone.2 / versionCode 400001063 / arm64-v8a+armeabi-v7a+x86_64；证书 SHA-256 58:2A:78:7F:…:99:96；15 个 .so 未压缩且 16K 对齐；build-tools 37 `zipalign -c -P 16 4` 通过、`apksigner verify` 通过（v2+v3）。签名同前，可直接覆盖升级 4.23.0+halftone.1。
- 未做 / 留待下轮：横屏/平板布局；space_card、space_screen 顶栏与视频控件的小圆形转圈；深色发丝线对比度 1.3:1；下拉刷新提示框在下拉中途半透明，会透出下方第一行内容（松手刷新后不透明）。

## 第十轮（2026-11-21）更多网点动画 + 遗留体验修整，4.23.1+halftone.3 / 400001064
- 上游：最新正式发布仍是 v4.23.1（GitHub releases/tags 核对），无新版本。tag 后 master 两个提交：cherry-pick `f60d7fdf`（#409 恢复备份保持收藏推文保存顺序，明确 bug 修复，无冲突，本地提交 b667ae7b）；`81bde368`（移除 Flutter 更新 CI/skill）不合并。
- 新动画 lib/halftone/motion_art.dart（SVG path + CustomPainter，无新依赖）：HalftoneSearchArt（搜索无结果放大镜扫网点、晃动、红块落线；`HalftoneEmpty.search`，用于 search.dart 与 paged_results.dart）、HalftoneListEnd（PaginatedTweetList `noMoreItemsIndicatorBuilder`，发丝线合拢 + 网点 + 红块，“没有更多了”）、HDrawCheck（FollowButton 订阅后画红勾 + 三网点）、HTick(drops: true)（收藏落两网点一红块，motion.dart）、HalftoneSpaceWave（SpaceStatusLine 直播红块旁网点声波，3 遍）、HalftoneDotLoader / HalftoneDotRing（统一网点加载/进度环）、HalftonePhotoLoading（lib/tweet/_photo.dart，图片加载中柔和底面 + 网点扫描，替换 extended_image 默认圆圈）。
- 圆形转圈全部替换：_video.dart ×2、_video_controls.dart 缓冲、space_card 加载、space_player 播放键等待、space_screen 录音下载进度（HalftoneDotRing 保留 semanticsLabel/Value）、tweet.dart 翻译中。lib 内已无 CircularProgressIndicator。测试改写：space_screen_test 顶栏找 HalftoneDotRing；space_card_test 滚回时不应出现 HalftoneDotLoader。
- 体验：下拉刷新提示框底板一开始即不透明（只有网点与文字随下拉淡入，HalftoneRefreshTag.contentOpacity）；深色发丝线 #2A2927→#625F5B（对 #0F0F0E 3.0:1、纯黑 3.3:1，仍 1px），_media.dart 底栏同步；平板/横屏：PaginatedTweetList 推文、骨架、结尾最大宽 680dp（kHalftoneReadableWidth）居中。
- 测试：新增 test/halftone/halftone_round10_test.dart（9 个，截图 48–56 带断言：动画播放后停止、关闭动画全静止、加载器读屏“加载中”、确定进度环无 ticker、提示框底板不透明、深色对比 ≥3:1、1280dp 宽居中 ≤680）。全量 flutter test 1415 个全过；flutter analyze 无问题。
- 截图：48_search_no_results、49_feed_end、50_follow_save、51_space_live_wave、52_dot_loaders、53_refresh_opaque_plate、54_feed_dark_hairlines、55_tablet_feed、56_reduced_motion_r10；另用最终代码更新了 26_space_downloading（新网点进度环）。
- 构建：InstaBox /data/work/all10.sh（analyze → 全量 test + 截图 → `flutter build apk --release --no-tree-shake-icons --build-name=4.23.1+halftone.3 --build-number=400001064`）；APK 30MB 分片拉回 md5 校验，/workspace/work/qx10/sign10.sh 本地签名。
- 验证：com.teskann.quax.halftone / versionName 4.23.1+halftone.3 / versionCode 400001064；证书 SHA-256 58:2A:78:7F:…:99:96；15 个 .so 未压缩且 16K 对齐；build-tools 37 `zipalign -c -P 16 -v 4` 通过、`apksigner verify` 通过（v2+v3）。签名同前，可直接覆盖升级 halftone.2。
- 未做 / 留待下轮：平板双栏布局（目前只是单栏限宽居中，推文详情/资料页/设置未限宽）；长按推文快捷菜单；图片查看器手势调优；转推网点循环箭头（QuaX 只读，转推按钮打开引用列表，未加动画）。

## 第十一轮（2026-11-22）再加 23 处网点动画交互 + 操作栏裁切修复，4.23.1+halftone.4 / 400001065
- 上游：上一轮（11-21）已核对无新正式版，本轮按要求未查、未合并。
- 新文件 lib/halftone/motion_art_r11.dart（SVG path + 网点 + CustomPainter，无新依赖）。通用 `HalftoneCue`（值变化时播放一次、首次显示停末帧，测试用 `ValueKey('r11-<id>')` 定位）。23 处落点：
  1 HSwitchSpark（HalftoneSwitch 拨动）2 HRadioPulse（HalftoneRadioMark 选中）3 HalftoneThemeWipe（main.dart builder，浅↔深切换，旧底色网点对角缩小；只认三种纯底色，避免主题渐变中途色）4 HalftoneLineSpacingPreview（无障碍→正文行距，监听 pref）5 HalftoneNavTrail（HalftoneNavBar 切换）6 HalftoneTabLanding（HalftoneTextTabs 切换）7 HalftoneUnfold（ExpandableTweetText 点“显示更多”，720ms 后移除）8 HalftoneRefreshDone（HalftoneRefresh 刷新结束，“已刷新”liveRegion，1.4s 后移除）9 HalftonePollBar（_card.dart 投票条，替换 LinearProgressIndicator）10 HTranslateMark（翻译到达，按 _translations 计数只在本次到达时播放）11 HalftoneStageOpen（TweetMediaView 打开）12 HalftoneTapPulse（_photo.dart 双击，页面始终是 Stack 第一个子节点，不重建手势状态）13 HalftonePageDots（多图翻页）14–19 HalftoneSnackArt：copied（clipboard.dart）、saved（_media 保存/下载全部、space_screen 保存）、error（ui/errors.dart showSnackBar，替换 emoji）、imported（_data.dart）、exported（settings_export_screen）、muted（showHalftoneToast(kind:)，静音作者）20 HShareArcButton（ShareLinkButton、资料页分享）21 HalftoneSavedEmptyArt（home/_saved 空状态）22 HalftoneFrameDraw（EmptySubscriptions）23 HalftoneAvatarReveal（资料页头像）。
- 约束：RepaintBoundary、只在播放时重绘、播完停末帧；列表行内只有一次性的投票条/翻译标记；关闭动画时不启动 Ticker（主题擦除/展开网点/刷新框/双击脉冲直接不出现）；图形 ExcludeSemantics，提示文字仍为 Text。
- 操作栏修复（第十轮截图 49/54：360dp 上最右收藏图标右侧被裁）：新 lib/tweet/action_row.dart `HalftoneActionRow`——按位置判断跨过右边缘超过 4px 的那个按钮，从其左边开始整体 35%→0 淡出（不再出现半个图标）；能放下的按钮完整绘制；时间线计数按钮内边距 8→5（`footerCountedStyle`，LikeButton `compact`），360dp 上回复·转推·点赞·浏览·收藏完整放下；整行左移 10→5（原先第一个回复图标左侧被削 2px）。
- 顺带修复：关闭动画时点“显示更多”触发 `RenderAnimatedSize was mutated in its own performLayout`（关闭动画时不套 AnimatedSize）；HalftoneTextTabs 颜色过渡尊重关闭动画。
- 测试：新增 test/halftone/halftone_round11_test.dart（62 个：22 个图形逐个“触发后播放→自行停止→无残留 ticker”、22 个“关闭动画静止”、读屏隐藏、真实落点挂载、提示文字与图形、刷新完成播报、320/360dp 操作栏无裁切、仅跨边按钮淡出、截图 57–67）。
- 截图：57_switch_radio_tabs、58_theme_wipe、59_refresh_done、60_poll_translate_unfold、61_viewer_open_pulse_pages、62_toast_drawings、63_empty_saved_subs_avatar、64_settings_dark、65_action_bar_320dp、66_feed_dark_save_whole、67_reduced_motion_r11。
- 构建：InstaBox /data/work/all11.sh（analyze → 全量 test + 截图 → `flutter build apk --release --no-tree-shake-icons --build-name=4.23.1+halftone.4 --build-number=400001065`）；脚本副本 /workspace/work/qx11/；APK 拉回后 /workspace/work/qx11/sign11.sh 本地签名（密码只经环境变量）。

## 第十二轮（2026-11-26）合并 v4.24.1 + 动效与质感打磨，4.24.1+halftone.5 / 400001066
- 上游：GitHub releases 最新正式版 v4.24.1（2026-11-23，含 v4.24.0）。`git merge v4.24.1`，合并提交 f7b76887。上游 versionCode 400001064，本版 400001066。
- 冲突（6 个）：pubspec.yaml（版本 4.24.1+400001066）；lib/client/login_webview.dart（取上游新版：Chrome UA + sec-ch-ua 元数据、读取 screen_name 重试；重新套上 showHalftoneDialog 与 HalftoneAppBar）；lib/settings/_account.dart（保留 Halftone 图标导入，去掉上游删掉的 client_regular_account 导入）；lib/settings/_data.dart（加上游 _backup_password_dialogs 导入）；lib/tweet/paginated_tweet_list.dart（同时保留 applyMuteFilter 与上游 header）；test/settings/restore_backup_test.dart（取上游）。
- 上游改动全部保留：反封号（chrome.dart、WebViewUserAgentMetadata.kt、headers、x-client-transaction-id、信息流只加载第一批订阅 + FeedLimitWarning，pref feeds.unlimited）；Cookie 加密存储（flutter_secure_storage，数据库 34 版迁移 _moveAccountsToSecureStorage，backup_rules/data_extraction_rules 排除）；备份账号 Argon2id + AES-GCM 密码加密；错误报告带 X 全部细节。
- Cookie 迁移验证：halftone.4 的数据库版本是 33（与上游 4.23.1 相同，Halftone 未加迁移），覆盖升级时 33→34 迁移执行。新测试用 33 版数据库放两条明文账号（一条无 screen_name），迁移后重新读取：两条账号与 Cookie 原样在 secure storage，accounts 表已删除；之后同名重新登录会替换旧会话。上游自带 migration_test 第 34 版 3 个用例也通过。按上游设计，Keystore 写入失败时仍删明文（用户需重新登录一次），未改动这一安全取舍。
- Halftone 化的新界面：备份密码对话框（导出/导入，showHalftoneDialog、Lucide lock/lock-open、HalftoneLoading 替代 LinearProgressIndicator、说明文字与输入框间距 16）、FeedLimitWarning（StatusCard + Lucide shield）与“加载完整信息流”确认框（showHalftoneDialog + triangle-alert）、分组页加载态。Lucide 新增映射 shield_outlined→shield、lock_open→lock-open、password→key-round，设置图标 paper→grip（gen.py 备份 gen.py.bak-v4.24，共 186 字形）。
- 动效令牌 `HMotion`（tokens.dart）：short 160 / medium 300 / long 520 / extraLong 900 / loop 1200 / ambient 2400，stagger 50、hold 1400、toastHold 4s；曲线 standard (.2,0,0,1)、emphasized (.2,.8,.2,1)、exit (.4,0,1,1)、settle (.3,1.12,.4,1)、pop (.3,1.32,.5,1)。`HalftoneDurations` 全部改为令牌别名；kHalftoneSpring/Overshoot 指向 settle/pop（原 1.25/1.6 回弹收敛）。网点动画文件（doodles、motion、motion_art、motion_art_r11、motion_kit、refresh、states、texture）中没有自定义毫秒与 Curves.*（测试按源码检查）。HTick 用 long（原 roll）。
- 质感：lib/halftone/texture.dart——`inkDot`/`inkRect`（位置的平滑函数决定偏移 ≤0.28、大小 ±7%，红版固定错开 (0.55,−0.4)；主题擦除全屏网格不走它以保持便宜）；`HInk` 网点半径令牌；`HalftonePaperCache`（每色调×像素比一次 160px 无缝贴图，固定种子，ui.Image 缓存，计数可测）+ `HalftonePaper`（main.dart builder 叠在 HalftoneThemeWipe 外，IgnorePointer + ExcludeSemantics + RepaintBoundary，pref theme.paper_texture 默认开，设置 → 主题 → 显示“纸张质感”）；`HalftonePress`（Listener，不抢手势，按下 short/standard 下沉 + 3×3 墨点，松开 medium/settle；树结构不变）用于 HalftoneRow（.985）与 HPressScale；`HalftoneImageFade`（_photo.dart 加载完成淡入，同步命中缓存不淡入）。
- 修整：HalftoneLoading 160ms 内不显示、之后淡入，往返改正弦缓动；HalftoneDialogMotion 结束时不再改树（之前会重建对话框状态，打开 300ms 内输入丢失——上游 restore_backup_test 抓到）；HFlash/HDrawCheck 树结构稳定；HRise、HalftoneDoodle 延迟改可取消 Timer；主题切换 themeAnimationDuration=medium、curve=standard；查看器网点改用深色令牌。
- 测试：新增 test/halftone/halftone_round12_test.dart（见下方计数），覆盖令牌一致性、源码无自定义时长/曲线、回弹上限、墨点固定与套印偏移、纸纹只生成一次且滚动不重绘、三色调各一张、关闭时无图层、读屏/触摸隐藏、按压下沉/复位/不抢点击/滚动取消/关闭动画静止、加载条不闪、图片淡入、对话框打开中输入保留、关闭动画全静止、甩动时间线后无按压 Ticker 且纸纹 0 重绘、halftone.4 → 34 版 Cookie 迁移、截图 68–76。
- 截图：68_feed_paper_light、69_feed_paper_dark、70_feed_paper_black、71_press_row_sink、72_misregistration_closeup、73_backup_password_dialog、74_restore_password_dark、75_theme_settings_paper、76_feed_limit_confirm。
- 构建：InstaBox，脚本副本 /workspace/work/qx12/（pre12：pub get + licenses + intl；all12：analyze → 全量 test + 截图 → `flutter build apk --release --no-tree-shake-icons --build-name=4.24.1+halftone.5 --build-number=400001066`）；APK 30MB 分片拉回 md5 校验，sign12.sh 本地签名。
- 验证（最终）：flutter analyze “No issues found”；全量 flutter test 1548 个全部通过（含 halftone_round12_test 29 个、上游 v4.24 新增测试）；APK com.teskann.quax.halftone / versionName 4.24.1+halftone.5 / versionCode 400001066 / minSdk 24 / targetSdk 37；证书 SHA-256 58:2A:78:7F:…:99:96（与 halftone.4 相同，可覆盖升级）；15 个 .so 未压缩且 16K 对齐；build-tools 37 `zipalign -c -P 16 -v 4` 通过、`apksigner verify` 通过（v2+v3）。
- 未做 / 留待下轮：真机 profile 帧时间（本轮只做了 widget test 级的重绘/Ticker 检查）；时间线推文行与底栏按钮未加按压墨点（推文行有自己的点按/长按逻辑，避免和点赞等动画叠加）；平板双栏、长按推文菜单、图片查看器手势调优；StatusCard 警告色仍为上游的琥珀色。

## 第十三轮（2026-11-26）合并 v4.24.2（请求签名修复），4.24.2+halftone.6 / 400001067
- 上游：GitHub releases/tags 核对，最新正式版 v4.24.2（2026-11-26 07:21 UTC），master 无更新提交。`git merge v4.24.2`，合并提交 476e487f。上游 versionCode 400001065，本版 400001067。
- 上游改动：`client_transaction.dart` `_get2dArray` 改为 `getElementById('loading-x-anim-${keyBytes[5] % 4}')`（X 首页新增同前缀的 style/div，旧的前缀查询取错帧 → transaction id 错 → 请求失败，#435/#438）；`chrome.dart` Chrome 158.0.8127.42；test/fixtures/XClientTransactionId 重新录制；tool/record/transaction_id.dart。
- 冲突：仅 pubspec.yaml 版本行（→ 4.24.2+400001067）。
- 签名保留确认：`git diff v4.24.2` 在 lib/client、test/client、test/fixtures、android kotlin 中只有 login_webview.dart（Halftone 外观，不涉及请求头/UA）；签名相关 13 个文件与上游逐字节一致。4.24.x 反封号（Chrome UA + sec-ch-ua、feed limit）与 Cookie 加密迁移（DB v34）原样保留，第十二轮 halftone.4→34 迁移测试仍在。
- 新测试 test/halftone/halftone_round13_test.dart：13 个文件 SHA-256 固定为上游 v4.24.2（以后合并上游需同步更新哈希）；lib/halftone 不导入 package:quax/client/、不出现 x-client-transaction-id；lib/client 以外不写该请求头；在录制首页 `<body>` 后插入 `loading-x-anim-decoy` div 与 `loading-x-anim-extra` style，所有 expected.json 用例签名仍一致；截图 77_feed_v4242_light、78_feed_v4242_dark。
- 构建：脚本副本 /workspace/work/qx13/（pre13、t13、b13、sync13、sign13），InstaBox 构建，本地 quax-halftone.jks 签名。
- 验证：flutter analyze “No issues found”；全量 flutter test 1567 个全部通过（第十二轮 1548 + 本轮 19：13 个哈希、2 个源码边界、2 个诱饵签名、2 张截图；上游 v4.24.2 更新的 client_transaction_test 签名用例全部通过）。APK 用本轮最终提交构建，com.teskann.quax.halftone / versionName 4.24.2+halftone.6 / versionCode 400001067；证书与 halftone.5 相同（58:2A:78:7F:…:99:96），可覆盖升级。
- 未做 / 留待下轮：同第十二轮（真机 profile 帧时间、推文行/底栏按压墨点、平板双栏、长按推文菜单、图片查看器手势、StatusCard 琥珀色）。
