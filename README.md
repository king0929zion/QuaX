# QuaX Halftone

> 基于 [QuaX](https://github.com/teskann/quax)（MIT）的界面重绘版本：只改界面，不改行为。
> A UI-only redesign of QuaX in the "Halftone" visual language. Behaviour, data and network code are QuaX's own.

## 这是什么

- **上游**：QuaX 4.24.2（`com.teskann.quax`；逐版合入至 v4.24.2：v4.21 的 Spaces 与 sign module 修复、v4.22 的订阅页与分组编辑器、v4.23 的 X 列表与录音下载、v4.24.0/4.24.1 的降低封号风险与 Cookie 加密、v4.24.2 的请求签名修复），作者与贡献者见下方原 README 与 `LICENSE`。本版本保留原 MIT `LICENSE` 文件与全部版权署名，未删改任何上游许可文本。
- **本版改动**：新增 `lib/halftone/`（设计令牌、主题、动效、组件、线性图标），并将主框架、时间线、推文行与详情、资料页、搜索/趋势、已保存、订阅、设置、媒体查看、Articles 阅读、登录/账号、首次引导等页面改为 Halftone 风格。测试（含 `test/halftone/` 截图测试）全部通过。
- **独立安装**：applicationId 改为 `com.teskann.quax.halftone`，应用名 “QuaX Halftone”，可与原版 QuaX 并存；签名配置通过环境变量 `QUAX_KEYSTORE_PROPERTIES` 指向仓库外的 properties 文件（仓库内不含任何密钥库）。
- **不含其他项目代码**：本仓库只包含 QuaX 上游代码与本次 Halftone 重绘代码，不包含 “To 收藏夹（ToFavorites）” 或任何其他项目的代码、资源与签名文件。

## Halftone 设计来源

- 视觉语言来自 Halftone 原型（`Halftone.html`）：瑞士海报网格——一条硬左轴、平面色块、发丝分隔线、唯一的红色强调色、零圆角、零阴影。
- 颜色、字号、时长与缓动曲线按原型 `:root` 变量 1:1 移植，见 `lib/halftone/tokens.dart`；动效（页面推入、上浮淡入、点赞弹跳、计数滚动、标签下划线滑动、底栏弹簧指示条等）见 `lib/halftone/motion.dart`，并遵循系统“移除动画”与 QuaX 的“禁用动画”设置。

## 字体许可

| 字体 | 用途 | 许可 | 许可文本 |
| --- | --- | --- | --- |
| Archivo | 标题与正文 | SIL Open Font License 1.1 | `assets/fonts/halftone/OFL-Archivo.txt` |
| IBM Plex Mono | 数字、时间戳、标签 | SIL Open Font License 1.1 | `assets/fonts/halftone/OFL-IBMPlexMono.txt` |

两种字体随应用打包，许可文本同时注册到应用内“开源许可”页面（`registerHalftoneFontLicenses()`）。中文与 Emoji 使用设备系统字体回退，未打包。

## 图标许可

| 图标集 | 用途 | 许可 | 许可文本 |
| --- | --- | --- | --- |
| [Lucide](https://lucide.dev)（lucide-static 1.62.0） | 全部线性图标（160 个字形，1.75 线宽重绘） | ISC License，Copyright (c) 2026 Lucide Icons and Contributors | `assets/licenses/LUCIDE-LICENSE.txt` |

字形路径由生成脚本从 Lucide 的 `icon-nodes.json` 转写为 `lib/halftone/lucide_glyphs.dart`（文件头保留 ISC 版权声明），由 `HIcon` 用 Flutter `Path` 绘制，不打包图标字体。ISC 许可全文随应用打包，并注册到应用内“开源许可”页面（`registerLucideLicense()`）。

## 设置页（第四轮）

设置主页与全部子页统一为 `lib/halftone/settings.dart` 的组件：`HalftoneSettingsGroup`（IBM Plex Mono 小号大写分组标题 + 红色编号 01/02…）、`HalftoneSettingsTile`（Lucide 图标列 + 标题/副标题 + 右侧当前值/箭头，硬左轴：图标在 16px、文字在 56px，发丝线内缩到文字轴；危险操作红色），`HalftonePrefSwitch`（继承 pref 包 `PrefSwitch`，重写 State 绘制直角红色开关 `HalftoneSwitch`），`HalftonePrefChoice`（右侧显示当前值，点开底部面板，直角红色单选），`HalftonePrefSlider`（直角红色滑块）。

## Spaces（v4.21 合并）

上游 v4.21.0 新增的 Spaces（语音空间）界面按 Halftone 改写：推文中的 Space 卡片为发丝线方框 + 顶部 2px 墨线（直播时为红色），mono 小标签 “SPACE”、方形头像、方形“主持人”框、直角收听按钮（直播红色 / 录音墨色 / 无录音灰色）；Space 页使用 `HalftoneAppBar`、Archivo 大标题 + 2px 墨线、mono 状态行（直播为红色方块而非圆点）、`HalftoneSection` 分组标题；播放器为直角墨色播放键、细轨道直角滑块、mono 时间与倍速。图标均映射到 Lucide（audio-lines、mic、mic-off、calendar-clock、undo-dot/redo-dot 等）。

## 订阅页、分组编辑器、X 列表与 Spaces 下载（v4.22 / v4.23 合并）

- 订阅页（v4.22.0 重做）：顶部为 Halftone 大标题 + mono 计数（“N 订阅”），右上角搜索 / 导入 / 设置为 Lucide 图标；“分组”“关注”两段以 2px 墨线 + 大写 mono 标签开头；分组网格为直角平面方块，带分组颜色的 3px 顶条、Lucide 图标与名称，“新建分组”为发丝框 + 红色加号；订阅行为发丝线分隔的平面行（方形头像、Archivo 名称、mono 账号/类型、方形分组标签）；类型筛选为 `HalftoneChip`（选中为墨色平面）；排序为 mono 当前值 + 红色箭头；多选时顶栏变为墨色平面 + 红色底线，选中行为按压色平面 + 左侧红色竖线、头像换成红色方块对勾。
- 分组编辑器（v4.22.0 新增）：直角“颜色和图标”按钮（墨框 + 右下墨色小方块铅笔）、方形名称输入框、`HalftoneSection` 分组（“在分组中”/“其他订阅”）、直角复选框行；颜色与图标面板为 Halftone 底部面板（`HalftoneSheetHeader`），色块为方形（分组色底条 + 选中墨框），图标格为方形；完整图标选择器也改为直角墨框。分组颜色在 Halftone 中只作淡色平面 + 可读的深/浅色字形，不再走 Material You 取色。
- 加入分组面板：Halftone 面板标题 + 大写 mono 摘要，方形分组色块，底部发丝线上“新建分组”（红色）与墨色“完成”。
- X 列表（v4.23.0 新增）与社区：共用横幅页头——有图时为图片，无图时为 Halftone 横幅（墨色平面 + 红色圆 + 发丝线）；返回键在纸色方块上，横幅滚走后标题与发丝线出现；名称为 Archivo 26 + 2px 墨线，成员/关注者计数数字为 mono（可点时为红色），头像串为方形；搜索新增的“列表”页签与列表行为方形横幅缩略 + mono 计数。
- Spaces 录音下载（v4.23.0 新增）：Space 页顶栏的 Lucide 下载键；下载中显示为 2px 红色方头圆环 + mono 百分比数字。
- 新图标映射（生成脚本 gen.py，共 173 个字形）：arrow_downward→arrow-down、swap_vert→arrow-up-down、inbox_outlined→inbox、input→import、list_alt→list、playlist_add/remove→list-plus/list-minus、group_remove/person_remove_outlined→user-minus、visibility_off_outlined→eye-off，以及分组快捷图标 memory→cpu、sports_soccer→volleyball、photo_camera→camera、science→flask-conical、music_note→eighth-note、sports_esports→gamepad-2、restaurant→utensils。

## 第八轮：实用功能与全局打磨（4.23.0+halftone.1）

新功能（全部只在本机生效，不改动任何 X 接口与签名逻辑）：
- 静音过滤：设置 → 推文 → “静音过滤”，按关键词（全文匹配、不区分大小写，含转推与引用的内容）或 @账号 隐藏推文；被静音的推文在时间线、分组、列表、社区里折叠成一行 mono 提示（“已静音 · 关键词”），点一下展开。搜索结果不过滤。
- 新推文提示与回到顶部：刷新后若新推文出现在正在阅读位置的上方，顶部浮出墨色方块“↑ N 条新推文”（左侧红色竖线）；在长列表里往上回滑时浮出“↑ 回到顶部”。点一下回到最新。
- 图片长按菜单：全屏看图时长按图片 → 保存图片 / 分享图片 / 复制图片链接 / 在浏览器中打开。
- 深色模式定时：设置 → 主题 → 主题模式新增“定时”，可选深色开始与结束的整点（默认 22:00–07:00，可跨午夜），到点自动切换。
- 正文行距：设置 → 无障碍 → “正文行距”（紧凑 / 标准 / 宽松），与已有的文字缩放配合使用。

界面打磨：
- 统一加载态 `HalftoneLoading`：48×2 发丝轨道上滑动的红色方块（关闭动画时静止，读屏播报“加载中”），替换全应用 17 处圆形转圈。
- 时间线首屏改为骨架屏 `HalftoneTweetSkeleton`（方形头像平面 + 闪烁条 + 发丝线），加载完成时布局不跳动。
- 时间线空状态改用 `HalftoneEmpty`；整页空/错误提示（`EmojiErrorWidget`，如敏感账号、无推文）改为发丝方框符号 + Archivo 标题 + 灰色说明 + 直角按钮（返回为描边、重试为墨色实心）。
- 错误卡片 `StatusCard` 顶部加 2px 级别色线、标题改 Archivo；行内错误改红色图标 + mono 文字，长错误信息可换行不再溢出；整页错误的顶栏改 `HalftoneAppBar`。
- 轻触感反馈（可在“无障碍 → 触感反馈”关闭）：点赞、收藏、切换底部页签、开关、单选、下拉刷新、长按菜单。
- Halftone 开关触控区域从 44×40 扩到 48×48。
- 新增 Lucide 映射：arrow-up-to-line、image-down、message-square-off、user-x、vibrate、moon-star、sunset、sunrise、unfold-vertical、loader（共 183 个字形）。
- 版本号带 `+halftone.N` 后缀；检查更新时只比较上游部分，不会误报“有新版本”。

## 第九轮：合并 v4.23.1、动效统一与 SVG 动画（4.23.1+halftone.2）

上游 v4.23.1（Flutter 3.50.0 / Dart 3.14、AGP 9.3.3、Gradle 9.5.0、Kotlin 2.4.21 内置）已合并：
- “保存到文件夹”列表按自定义顺序排列；新增“下载全部媒体”操作按钮（默认关闭，设置 → 推文 → 自定义操作栏开启），在 Halftone 中映射为 Lucide `folder-down`；多图查看器顶栏同样出现。
- `dart_twitter_api` 新导出的 `Size` 与 Flutter 的 `Size` 冲突，已改为 `show Media` 导入。

动效统一（克制、利落；系统“移除动画”与应用内“关闭动画”时全部静止）：
- 新增时长刻度 `HalftoneDurations.quick 150 / snap 200 / expand 250 / dialogIn 220 / dialogOut 160 / sheetOut 320`，曲线统一为 Halftone ease（`cubic-bezier(.2,.8,.2,1)`）与回弹曲线；`Halftone.duration(context, d)` 在关闭动画时返回 0。
- `lib/halftone/motion_kit.dart`：所有底部面板（8 处）统一 `HalftoneMotionStyles.sheet`（进 500ms、出 320ms），弹出菜单 `menu`，全部对话框（12 处）改用 `showHalftoneDialog`：淡入 + 上浮 10px + 98%→100%，220ms 进、160ms 出；关闭动画时第一帧即完成。
- 下拉刷新：6 处 Material 圆形刷新圈换成 `HalftoneRefresh`（保留 RefreshIndicator 的手势与 `show()`，只换外观），见下方网点动画。
- 底部导航：选中图标“落下”——缩到 88% 再回弹（380ms），与红色指示条同步。
- 收藏：书签“落带”小动效 `HTick`（下沉 3px、缩放回弹）；点赞：在原有 pop + 圆环外加 8 颗网点/红方块飞散。
- 统一散落的硬编码时长（分段控件、加载遮罩、正文展开、错误详情展开、引导页主题选择、资料页头部），并让它们尊重关闭动画。

SVG 动画元素（`lib/halftone/doodles.dart`、`lib/halftone/refresh.dart`；由 SVG path 与网点阵列组成，复用图标的 SVG path 解析器，CustomPainter 绘制，不新增依赖、不增加 APK 体积）：
- 下拉刷新网点：9×2 网点随下拉从左到右长出（“下拉刷新”），够距离后中间变成红色方块（“松开刷新”，轻触感），刷新中网点波浪起伏、红块沿网点往返（“正在刷新”），完成后 300ms 收起。只在下拉/刷新时存在，空闲列表零重绘。
- 空状态插画：发丝线框内的网点色调沿对角线流动，红色方块在墨线上跳两下；循环 3 次后静止。
- 离线插画：天线依次亮起三道信号弧，信号断掉化成网点落下，红色方块“禁止”弹出；两次后静止。用于整页错误（SocketException / 超时 / 握手失败），放在错误卡片下方。
- 其他错误插画：网点行左右错位又复位（像套印不准），红块跟着错位。
- Halftone 标志：4×4 网点沿对角线长出，最后一格红色方块落下；用于侧边栏页头。
- 引导页 Logo：Logo 透过一层沿对角线缩小的网点浮现（首次播放，之后直接显示）。
- “回到顶部 / N 条新推文”：箭头上提两次并留下一个渐隐的点。
- 性能与无障碍：每个插画用 RepaintBoundary 隔离，只在播放时重绘，播完停在最后一帧；不放在长列表行里；关闭动画时不启动 Ticker、直接显示最后一帧；装饰性图形对读屏隐藏，刷新状态以文字播报。

实用：
- 推文“更多”菜单一键“静音 @作者”，底部提示可“撤销”；静音后当前列表里该作者的推文立即折叠。“更多”按钮在启用时始终可用（菜单里至少有静音作者）。
- 静音过滤现在也作用于推文详情页的回复（被打开的推文本身与其上文不折叠）和资料页时间线（资料页主人自己的推文不折叠；关键词与其他被静音账号照常折叠）。

## 第十轮：更多网点动画与体验修整（4.23.1+halftone.3）

上游：截至 2026-11-21 最新正式发布仍是 v4.23.1，没有新版本可合并。tag 之后上游 master 有两个提交：只挑入了明确的 bug 修复 `f60d7fdf`（恢复备份时保持收藏推文原有的保存顺序，#409；无冲突）；`81bde368`（把 Flutter 更新流程移出仓库，只动 CI/脚本）不合并。

新的 SVG / 网点动画（`lib/halftone/motion_art.dart`，同样用图标的 SVG path 解析器 + CustomPainter，不新增依赖）：
- 搜索无结果：放大镜在网点上左右扫过，镜片下的网点被放大变黑，找不到后轻轻晃动，红方块落到墨线上；两遍后静止（搜索页与通用结果列表的“没有结果”）。
- 时间线到底：两条发丝线从两侧画向中间，网点逐个变小，红方块落在正中，下方 mono“没有更多了”；只播一次。
- 关注（订阅）：订阅后在图标上画出一个红色勾，长笔画末端弹出三颗网点，勾淡出露出新图标。
- 收藏：书签落下时，从缺口处掉落两颗网点和一个红方块。
- Spaces 直播：红方块旁 6 列网点像声波一样起伏，三遍后停住。
- 统一网点加载：`HalftoneDotLoader`（五颗网点被扫描放大，扫描头是红方块）与 `HalftoneDotRing`（12 点网点环；有进度时按比例点亮，无进度时红方块绕环跑）。替换了视频加载/缓冲、GIF 加载、Space 卡片加载、Space 播放键等待、Space 录音下载进度环、推文翻译中这些剩余的圆形转圈；图片（时间线与查看器）加载中改为柔和底面 + 网点扫描，不再出现 Material 默认紫色圆圈。
- 统一约束：只在播放或加载时重绘、播完停在末帧；关闭动画时不启动 Ticker；装饰图形对读屏隐藏，加载器读“加载中”，下载环读百分比。

体验修整：
- 下拉刷新提示框：下拉一开始底板就不透明，只有其中的网点与文字随下拉淡入，不再透出下面第一行内容。
- 深色模式发丝线：`#2A2927`（对比 1.3:1）→ `#625F5B`（对页面底色 3.0:1，纯黑模式 3.3:1），线宽仍为 1px；媒体查看器底栏同步。
- 平板 / 横屏：时间线推文、骨架屏与结尾插画最大宽度 680dp 并居中，不再横跨整屏。

## 第十一轮：再加 23 处网点动画交互 + 操作栏不再裁切（4.23.1+halftone.4）

上游：上一轮刚核对过（最新正式版仍是 v4.23.1），本轮未再查、未合并。

新的 SVG / 网点动画（`lib/halftone/motion_art_r11.dart`；SVG path + 网点阵列 + CustomPainter，不新增依赖）。新增通用的 `HalftoneCue`：在某个值变化时播放一次（开关、页签、状态），首次显示时停在末帧。

| # | 名称 | 位置 | 触发 | 效果 |
|---|---|---|---|---|
| 1 | 开关网点 | 全部设置开关 `HalftoneSwitch` | 拨动 | 打开时 6 颗红点从滑块喷出淡去；关闭时墨点收回左侧 |
| 2 | 单选脉冲 | 设置单选 `HalftoneRadioMark`（选项面板） | 选中 | 8 颗方点组成的方环从选框向外张开淡去 |
| 3 | 深浅色擦除 | 全局（`main.dart` builder） | 主题浅↔深变化（含定时深色） | 旧底色化作网点沿对角线缩小消失，露出新主题 |
| 4 | 行距预览 | 设置 → 无障碍 → 正文行距 | 改选项 | 三行网点“文字”滑到新行距，末尾红块 |
| 5 | 底栏轨迹 | 底部导航 `HalftoneNavBar` | 切换页签 | 一串网点从旧页签跑到新页签并渐隐，跟随红色指示条 |
| 6 | 页签落点 | 文字页签 `HalftoneTextTabs`（已保存） | 切换 | 三颗网点（中间红色）落到新下划线上 |
| 7 | 展开长推文 | `ExpandableTweetText` | 点“点击显示更多” | 原按钮位置一行网点依次展开后淡去，不留空隙 |
| 8 | 刷新完成 | 全部下拉刷新 `HalftoneRefresh` | 刷新结束 | “已刷新”小框里画出红勾 + 三网点，1.4s 后离开；读屏播报“已刷新” |
| 9 | 投票条 | 文字/图片投票卡片 | 出现 | 比例条从 0 填到占比，前沿留三列渐小网点 |
| 10 | 翻译完成 | 推文翻译按钮 | 翻译到达 | 4 颗网点绕图标一圈后收拢成角上红块，显示译文期间保留 |
| 11 | 查看器打开 | 图片/视频查看器 | 打开 | 舞台色网点从中心向外缩小消失 |
| 12 | 双击脉冲 | 图片查看器 | 双击放大/缩小 | 指尖处 12 颗网点圆环张开（缩小时收拢），中心红块淡去 |
| 13 | 翻页指示 | 多图查看器顶部 | 左右翻页 | 一排网点，红块弹性滑到当前页 |
| 14 | 复制成功 | 复制链接/文字、复制图片链接的提示 | 复制 | 两张纸错开叠好，红勾画上 |
| 15 | 保存成功 | 保存媒体 / 下载全部 / Space 录音保存的提示 | 保存完成 | 箭头落入托盘，红块落底 |
| 16 | 错误提示 | 通用错误提示 `showSnackBar`（原 emoji） | 出错 | 红块左右抖动，掉下三颗网点 |
| 17 | 导入成功 | 设置 → 数据 → 导入 | 导入完成 | 网点逐个落入盒子排成两行，最后一格红块 |
| 18 | 导出成功 | 设置 → 导出 | 导出完成 | 箭头从盒子升起，留下网点轨迹，顶端红块 |
| 19 | 静音提示 | “静音 @作者”的撤销提示 | 静音 | 喇叭的声波网点消失，红色叉画出 |
| 20 | 分享 | 资料页、列表/社区的分享按钮 | 点按 | 三颗网点（末颗红块）从图标弧线飞出淡去 |
| 21 | 收藏空状态 | 已保存（全部/喜欢/文件夹为空） | 出现 | 网点落进书签，红块落在缺口；两遍后静止 |
| 22 | 订阅空状态 | 订阅页空列表/无匹配 | 出现 | 方框沿边自行画出，四角落点（一角红块） |
| 23 | 头像印出 | 资料页头像 | 打开资料页 | 页面色网点从上到下逐行缩小，“印”出头像，红块沿边缘下行 |

统一约束：每个图形 RepaintBoundary 隔离，只在播放时重绘，播完停在末帧（多数末帧为空或静止状态）；没有任何循环动画放进列表行（投票条、翻译标记在行内只播一次）；系统“移除动画”/QuaX“禁用动画”时不启动 Ticker、直接显示末帧，主题擦除、展开网点、刷新完成框、双击脉冲直接不出现；装饰图形对读屏隐藏，提示文字仍是普通 Text（照常播报），刷新完成有“已刷新”实时播报；颜色取自 Halftone 令牌（提示里的图形跟随提示文字色），深色与纯黑模式下同样清晰。

顺带修复：
- 窄屏操作栏：原来整行在最后 28px 统一淡出并裁切，360dp 手机上最右的收藏图标右侧被切掉一截。现在 `HalftoneActionRow` 知道每个按钮的位置：跨过右边缘的那一个按钮从它自己的左边开始整体变淡（35%→0），读作“还可以滑动”，不会再出现半个图标；能放下的按钮都完整绘制。时间线里带计数的按钮左右内边距 8→5，360dp 上“回复 · 转推 · 点赞 · 浏览 · 收藏”可以完整放下；整行左移量 10→5，第一个回复图标左边也不再被削掉 2px。
- 关闭动画时点“点击显示更多”会触发 `RenderAnimatedSize was mutated in its own performLayout`：关闭动画时不再套 AnimatedSize。
- 文字页签的颜色过渡在关闭动画时也立即完成。

## 第十二轮：合并 v4.24.1 + 动效与质感打磨（4.24.1+halftone.5）

### 合并上游 v4.24.1（含 v4.24.0）
- 降低封号风险：登录页与请求使用 Chrome 的 User-Agent 与 `sec-ch-ua*` 元数据（`lib/client/chrome.dart`、`WebViewUserAgentMetadata.kt`）；X 错误的完整细节进入错误报告；信息流暂时只加载第一批订阅，顶部显示“为保护您的账号，信息流已受限”提示，可手动“加载完整信息流”（需确认风险）。
- 登录 Cookie 加密保存：账号从数据库 `accounts` 表移入 `flutter_secure_storage`（Android Keystore 加密，键名为 CSRF 令牌的 SHA-256）；数据库版本 33→34 的迁移把旧的明文账号复制过去后删表（`PRAGMA secure_delete`）；`backup_rules.xml` / `data_extraction_rules.xml` 不备份它们。从 4.23.1+halftone.4 覆盖升级会自动迁移，账号与会话保留（`halftone_round12_test.dart` 用 halftone.4 的 33 版数据库验证）。按上游的安全取舍，若设备 Keystore 损坏导致写入失败，明文仍会被删除，需要重新登录一次。
- 导出备份中的账号用用户设定的密码加密（Argon2id + AES-GCM，`lib/settings/encrypted_accounts.dart`），导入时输入密码，可“跳过账号”；旧的明文备份仍可导入。
- Halftone 化：备份密码的两个对话框（Halftone 对话框动效、Lucide 锁图标、Halftone 加载条替代 Material 进度条、文字与输入框之间留出间距）、信息流受限提示与确认框（Lucide shield / triangle-alert）、登录页（Halftone 顶栏 + Halftone 对话框）、分组页加载态。

### 动效与质感
- **动效令牌**（`lib/halftone/tokens.dart` 的 `HMotion`）：short 160 / medium 300 / long 520 / extraLong 900 毫秒，循环 loop 1200 / ambient 2400，错落 stagger 50，停留 hold 1400；曲线 standard、emphasized（原型 ease）、exit、settle（回弹 ≤4%）、pop（≤8%）。`HalftoneDurations` 的每个名字现在都是其中之一；全部网点动画文件里不再有自定义毫秒数或 `Curves.*`（测试逐文件检查）。原来 1.6 / 1.25 的回弹曲线收敛为 1.32 / 1.12。
- **印刷感**（`lib/halftone/texture.dart`）：所有网点动画的点经 `inkDot` / `inkRect` 落墨——每个点按位置的平滑函数偏离网格 ≤0.28、大小 ±7%（固定、不随帧变化，移动的点平滑滑动不闪烁），红色版整体错开 (0.55, −0.4)，像套印偏差。网点半径统一为 `HInk.dotSmall / dot / dotLarge / glyphDot`。
- **纸张纹理**：`HalftonePaperCache` 按色调（浅 / 深 / 纯黑）和像素比各画一次 160px 无缝颗粒贴图（固定种子），缓存为 `ui.Image`；`HalftonePaper` 在整个应用上叠一层静态平铺，`RepaintBoundary` 隔离、不接收触摸、对读屏隐藏，滚动时不重绘。设置 → 主题 → 显示 中可关闭“纸张质感”。
- **按压反馈** `HalftonePress`：只监听指针、不抢手势；按下 160ms 下沉（行 98.5%、头像/胶囊按钮沿用原比例），手指下 3×3 墨点渐深；松开 300ms 以 settle 回弹。用于设置/列表行 `HalftoneRow` 和所有 `HPressScale`（头像、新推文胶囊、FAB 等）。按压中途变成滚动时立即复位。
- **不再闪 / 不再跳**：`HalftoneLoading` 在 160ms 内结束的加载不显示，之后淡入（读屏仍立即播报“加载中”），往返改为正弦缓动，回程不再顿挫；网络图片加载完成后 300ms 淡入，内存中已有的图片（滚回来）直接显示；主题明暗切换用 300ms standard 曲线（原 Material 200ms 线性）；查看器里的网点颜色改用深色令牌；`HRise` / `HalftoneDoodle` 的延迟改为可取消的 Timer，滚走的行不留悬挂计时器。
- 对话框打开动效修复：`HalftoneDialogMotion` 原来在上浮结束的那一帧去掉变换，导致整个对话框状态被重建——打开后 300ms 内输入的文字、正在校验的备份密码会丢失（合并上游备份密码对话框后由上游测试发现）；现在树结构始终不变，并正确释放 CurvedAnimation。`HFlash`（行高亮）与关注后的画勾同样改为结构不变，被高亮的行不再丢状态。
- 保留：播完停末帧、关闭动画时全部静止（按压不下沉、加载条直接显示、图片不淡入）、装饰对读屏隐藏。

### 性能
- 纸纹每个色调只生成一次（测试断言滚动、重建、切换主题后生成次数不变），纸纹画家 `shouldRepaint` 只在贴图或像素比变化时为真，测试断言甩动整条时间线时纸纹层 0 次重绘。
- 按压控制器静止时不跑 Ticker；甩动时间线后没有一行处于按压动画中。
- 仅做了 widget test 级的重绘/Ticker 检查，未在真机上跑 profile 模式帧时间。

## 第十三轮：合并 v4.24.2（4.24.2+halftone.6）

- 上游 v4.24.2 修复了 X 修改请求签名方式后请求全部失败的问题（#435 / #438）：X 首页里多了一个 `style` 和一个 `div`，id 同样以 `loading-x-anim` 开头，旧代码按前缀取第 N 个动画帧会取错，`x-client-transaction-id` 算错，X 拒绝请求；新代码直接按 `loading-x-anim-<N>` 取元素。同时上游更新了 Chrome 版本号（158.0.8127.42）和录制的 x.com 测试夹具。
- 合并只在 `pubspec.yaml` 版本号上冲突（取 4.24.2+400001067，大于上游 400001065 与 halftone.5 的 400001066）。
- 请求签名、请求头、Chrome UA 元数据相关文件（`lib/client/x_client_transaction_id/*`、`headers.dart`、`chrome.dart`、`client*.dart`、`WebViewUserAgentMetadata.kt`）与上游 v4.24.2 逐字节一致；Halftone 只改了登录页的外观（`login_webview.dart`，不涉及请求头）。
- 新测试 `test/halftone/halftone_round13_test.dart`：把上述 13 个文件的 SHA-256 固定为上游 v4.24.2 的值（以后合并上游时同步更新）；检查 `lib/halftone` 不导入客户端代码、`lib/client` 以外不自行设置签名请求头；在录制的 x.com 首页里再插入同前缀的诱饵元素，签名结果仍与 x.com 一致。另生成截图 77–78。全量 flutter test 1567 个全部通过，flutter analyze 无问题。
- 本轮只做合并，界面、动效、纸纹、按压反馈与第十二轮一致。

## 构建

```bash
flutter pub get
flutter analyze
flutter test                      # 全量测试
HALFTONE_SHOTS=/tmp/shots flutter test test/halftone   # 生成界面截图
QUAX_KEYSTORE_PROPERTIES=/path/to/your.properties \
  flutter build apk --release --no-tree-shake-icons
```

无 keystore 时 release 回退为 debug 签名，可之后用 `apksigner sign --ks <你的.jks>` 重新签名（Flutter 3.50.0，JDK 25）。

---

<div align="center">
<img src="assets/readme/icon.png" height="100">

# QuaX

[![GitHub release](https://img.shields.io/github/v/release/teskann/quax?style=for-the-badge&logo=github&color=2dba4e)](https://github.com/teskann/quax/releases)
[![License: MIT](https://img.shields.io/github/license/teskann/quax?style=for-the-badge&logo=opensourceinitiative&logoColor=FFFFFF&color=750014)](/LICENSE)
[![Build Status](https://img.shields.io/github/actions/workflow/status/teskann/quax/ci.yml?style=for-the-badge&logo=github)](https://github.com/teskann/quax/actions)
![Minimum Android version](https://img.shields.io/badge/Android-7.0+-3DDC84?style=for-the-badge&logo=android&logoColor=white)
[![Downloads](https://img.shields.io/github/downloads/teskann/quax/total?style=for-the-badge&logo=github)](https://github.com/teskann/quax/releases)
![Flutter version](https://img.shields.io/badge/Flutter-3.50.0-54C5F8?style=for-the-badge&logo=flutter&logoColor=white)
![Target SDK](https://img.shields.io/badge/Target%20SDK-37-3DDC84?style=for-the-badge&logo=android&logoColor=white)

**QuaX** is a free, open-source, privacy-focused client for X (formerly Twitter). It is forked
from [Quacker](https://github.com/TheHCJ/Quacker)
and [Fritter](https://github.com/jonjomckay/fritter), and serves as an alternative
to [Squawker](https://github.com/j-fbriere/squawker).

[![Get it on GitHub](assets/readme/get-it-on-github.png)](https://github.com/teskann/quax/releases)
[![Get it on Obtainium](assets/readme/get-it-on-obtainium.png)](https://apps.obtainium.imranr.dev/redirect?r=obtainium://add/https://github.com/Teskann/QuaX)

[![Join us on Discord](assets/discord.png)](https://discord.gg/K7UHuywPWD)

To verify the downloaded APK, use [these signing certificate fingerprints](./certificate-fingerprints.txt).

[Why isn't QuaX available on F-Droid?](./docs/QuaX.md#why-isnt-quax-available-on-f-droid)

</div>

## Features

> [!IMPORTANT]
> An X account is needed to use QuaX. Subscriptions, saved posts, and all other QuaX settings are
> independent from the account you're logged into. Everything is local to the app.

- ✅ Follow anybody
- ✅ Group your subscriptions in feeds to organize your timeline
- ✅ Trending topics from anywhere in the world
- ✅ Search anything on X
- ✅ Save posts offline
- ✅ Download any media (image, gif, video)
- ✅ Read X articles
- ✅ Modern Material 3 design
- ✅ No trackers

## Screenshots

<p float="left">
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/1.png" width="32%"/>
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/2.png" width="32%"/>
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/3.png" width="32%"/>
</p>

## More information

- [FAQ](./docs/QuaX.md)
- [LICENSE](./LICENSE)
- [Contributing](./CONTRIBUTING.md)
- [Changelog](./changelog.md)

## Build locally

Prerequisites:

- Python
- [FVM](https://fvm.app/) (Flutter Version Management)

The Flutter SDK version is pinned in [`.fvmrc`](./.fvmrc) and provisioned by FVM, so every build uses the exact same toolchain.

```bash
# Install the pinned Flutter SDK and activate it for this project
fvm install
fvm use

# Generate the PNG icons from the logo drawable
python -mvenv .venv
bash -c '
  source ./.venv/bin/activate
  pip install -r requirements.txt
  python generate_icons.py
'

# Run all build steps through fvm so the pinned SDK is used
fvm flutter pub get
fvm dart run dart_pubspec_licenses:generate
fvm dart run intl_utils:generate
fvm dart run flutter_iconpicker:generate_packs --packs material
fvm flutter build apk --debug
```

Of course, you can work with this app on Android Studio.

## Star History
<a href="https://www.star-history.com/#teskann/quax&type=date&legend=top-left">
 <picture>
   <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=teskann/quax&type=date&theme=dark&legend=top-left" />
   <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/svg?repos=teskann/quax&type=date&legend=top-left" />
   <img alt="Star History Chart" src="https://api.star-history.com/svg?repos=teskann/quax&type=date&legend=top-left" />
 </picture>
</a>