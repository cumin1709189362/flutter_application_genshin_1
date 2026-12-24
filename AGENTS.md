# AGENTS.md
> 本文件是本仓库的**唯一事实来源**。改代码前先读完 §6 硬性规则；若文档与代码不一致，以代码为准并顺手修正。
> 改了架构、约定或构建配置后，请同步更新这里。

---

## 0. 摘要
- **离线 Flutter Android 应用**：展示《原神》角色故事与语音，内容全部为本地 Markdown。
- **零第三方运行时依赖**：`pubspec.yaml` 的 dependencies 只有 `flutter`；无后端、无网络、无数据库。
- **数据规模**：8 国 124 位角色 + 4 组特殊角色 22 条（4 条与国家列表重复）= 146 条目 / 142 个名字；
  对应 `assets/stories` 132 篇、`assets/voices` 125 篇、`assets/elements` 11 张 PNG。
- **界面与注释全中文**；视觉为「暗色星空 + 极光 + 半透明玻璃卡片」。
- **仅 Android、仅竖屏**。质量门槛：`flutter analyze` 0 issue、`flutter test` 全绿（当前 32 个用例）。

## 1. 环境与命令

| 项 | 值 |
|---|---|
| 仓库根 / 包名 / 应用 ID | `flutter_application_genshin_1/`；`com.projectgenshin.characters` |
| Flutter / Dart | `D:\FlutterSDK\flutter`（3.47.9 / 3.13.7） |
| JDK（签名） | `D:\Android_Studio\jbr`（`bin/keytool.exe`） |
| Android SDK | `C:\Users\17091\AppData\Local\Android\sdk`（见 `android/local.properties`） |
| 目标平台 | **仅 Android**（无 `ios/`、`web/`、`windows/`） |

```text
flutter pub get
flutter analyze     # 必须 0 issue
flutter test        # 必须全绿
flutter run
flutter build apk --release   # 仅由用户发布时执行；AI 禁止执行
```

> 本机 `flutter.bat` 可能长时间无响应，可改用直接调用（二选一）：
> - bash：`"/d/FlutterSDK/flutter/bin/cache/dart-sdk/bin/dart.exe" "/d/FlutterSDK/flutter/bin/cache/flutter_tools.snapshot" <子命令>`
> - PowerShell：`& 'D:\FlutterSDK\flutter\bin\cache\dart-sdk\bin\dart.exe' 'D:\FlutterSDK\flutter\bin\cache\flutter_tools.snapshot' <子命令>`
>
> 沙箱下 analyze / test / build 需写 `.dart_tool/`、`build/` 与 Gradle 缓存。

## 2. 目录与职责

```
lib/
├─ main.dart                    入口：主题 / 状态栏 / 锁竖屏 / 字号夹取 0.8~1.4
├─ models/character.dart        角色值对象：storyAssetPath、voiceAssetPath、isTraveler、文件名特例
├─ models/character_text_document.dart  Markdown → CharacterTextBlock（纯数据，仅 import foundation）
├─ screens/
│  ├─ home_page.dart            首页：发光标题 + 箭头；pushReplacement 进目录
│  ├─ catalog_page.dart         8 国黄金比例网格 + 特殊角色入口；_Nation 在此
│  ├─ character_list_page.dart  8 组 const List<Character>（124 位；角色数据在此）+ 悬浮表头
│  ├─ other_list_page.dart      4 组特殊角色（22 条；数据在此）+ 悬浮表头
│  ├─ character_detail_page.dart 故事页壳 + 「角色语音→」入口
│  └─ character_voice_page.dart 语音页壳 + 说话人姓名配色
├─ widgets/
│  ├─ aurora_background.dart    极光背景（CustomPainter）
│  ├─ solid_gradient_button.dart 统一玻璃按钮：按压反馈 / 防连点 / 语义标签
│  ├─ character_text_page.dart  长文页骨架：读资源、延迟解析、加载 / 空态、返回键、AssetManifest 诊断
│  └─ character_text_view.dart  长文渲染：ListView.builder 按块懒加载
└─ utils/page_routes.dart       详情 / 语音共用转场

assets/stories/   132 个 <角色名>.md
assets/voices/    125 个 <角色名>_语音.md
assets/elements/  11 张 PNG：7 元素 + moon_wheel + stellar_linchpin + empty + triquetra
assets/fonts/     Genshin_Impact_Font.ttf（约 6.9 MB，family = GenshinFont）
assets/icon/      仅供 flutter_launcher_icons，不参与运行时
test/             解析器单测 14 + 界面测试 18；android/ 包名、签名、清单
build/ .dart_tool/ 构建产物，勿手改；.widget_preview/ 与本项目无关，勿改
pubspec.yaml      依赖 / 字体 / 资源声明；analysis_options.yaml 用 flutter_lints
```

- **没有 JSON / 数据库**：角色数据写在各页面的 `const List` 里，新增角色必须改 Dart。
- 资源缺失时页面显示「未收录」，属预期降级，不是崩溃。

## 3. 架构与导航

```
L0 入口      main.dart
L1 基础件    aurora_background / solid_gradient_button / page_routes
L2 业务组件  character_text_page / character_text_view
L3 页面      home / catalog / character_list / other_list / detail / voice
L4 数据      models/character.dart / models/character_text_document.dart
```

- 依赖**只能向下**：`screens` 可 import `widgets`/`models`/`utils`；`widgets` 不得 import `screens`；
  `character_text_document.dart` 只依赖 `foundation`，不得 import material。
- 无全局状态 / 状态管理库：`StatefulWidget` + `setState`，跨页靠构造参数。
- 无路由表：跳转全用 `Navigator.push(PageRouteBuilder(...))`，`main.dart` 只声明 `home:`。

```
HomePage ──pushReplacement 620ms（背景固定；首页内容左滑出 / 目录内容右滑入）──► CatalogPage    # 首页不可返回
CatalogPage ──push 650 / pop 420ms（列表淡入；目录放大 1.18 并淡出）──► CharacterListPage / OtherListPage
   └── characterPageRoute 620 / 420ms（淡入 + 0.92→1.0）──► CharacterDetailPage ──► CharacterVoicePage
```

- 首页 / 目录页都把「极光背景」与「内容」分成两层：自定义转场里背景不进任何 `SlideTransition`，
  只有文字与图标滑动；目录页背景仅在入场时淡入（掩盖两个极光实例的相位差）。
- 防重复入栈两道：路由侧 `ModalRoute.isCurrent`；按钮侧 `_busy` 350ms。
- 解析延后 **650ms**（> 620ms 转场）；`_deferParsingDuration` 必须 ≥ 进入该页的转场时长。

## 4. 数据流与解析

```
Character.zhName ──(_resolveAssetBaseName 特例)──► assets/stories|voices/<name>.md
   ├─ rootBundle.loadString → 等待 650ms（转场先跑完）→ parseCharacterTextDocument(raw)
   └─ FutureBuilder（加载 / 空态 / 正文）→ CharacterTextView（ListView.builder 只为视口附近的块建 Widget）
```

解析规则（细节以 `character_text_document.dart` 与 14 个解析器单测为准）：

- `#` → 角色名大标题；`##` 及以下 → 「分隔线 + 章节标题」合并为一块。
- `角色故事N` 自动转中文数字（0–10），其后紧跟的 `解锁条件` 之间不插空行。
- `解锁条件…` → 14px 白 70%；`来源页面…` / `来源：…` → 11px 白 35%；其余为正文。
- 行首「姓名：」记录 `speaker`（2–4 个汉字 + 全角冒号）；只有传入 `speakerColors` 时才给姓名染色，
  正文中间的同名文字不受影响。
- 引用、列表、`---`、代码围栏、图片、链接、`<br>`、HTML 标签、强调符、HTML 实体都会被清洗。
- 空行只让下一块带上一次 16px 间距；文档首块无间距、末尾不留间距。

## 5. 设计系统（**必须复用，禁止自创**）

### 5.1 颜色

| 用途 | 值 |
|---|---|
| 极光底色 / 主题（dark） | `#050B1E → #0A1A3A(55%) → #020409`；primary `#9CC4FF`、secondary `#7FE6D0`、surface `#0A1A3A` |
| 风 / 岩 / 雷 / 草 | `#359697` / `#CC9046` / `#6957C2` / `#64A038` |
| 水 / 火 / 冰 | `#498FCC` / `#EC4923` / `#35AACC` |
| 挪德卡莱（目录页专用，非元素色） | `#C7B8E8` |
| 正文 / 次要 / 弱化 / 分隔线 | 白 90% / 70% / 52%·45%·35%；`Colors.grey` 50% |

> ⚠️ **一个颜色只能有一个来源**：元素色取 `Character.elementColor`，目录国家色取 `catalog_page.dart` 的 `_nations`。
> **不要硬编码元素色值**；两处不一致时（历史上须弥曾出现 `#66AD16` 与 `#64A038`）以元素色为准。
> 例外：语音页说话人姓名色集中在 `character_voice_page.dart`——旅行者 / 长生固定岩色，派蒙 / 奥兹固定冰色；
> 白术 / 菲谢尔本人仍取各自元素色（草 / 雷）。本节编号被其注释引用（「AGENTS.md 5.1」），调整章节时请保留。

### 5.2 字号阶梯

| 字号 | 用途 |
|---|---|
| 28–44（屏宽 × 0.082 夹取） | 首页主标题（w300） |
| 30 / 25 | 故事页角色名（w400, ls4, 辉光 24）/ 列表页表头国家名（w500, ls4） |
| 22–24 | 首页箭头 24；目录卡中文名 23（w400, ls2.5）；目录顶部标题 / 空态 22（w300） |
| 20 / 18 / 17 | 章节标题（w700, ls2）/ 特殊分组标题（w700）/ 角色英文名 / 中文名（w500） |
| 16 | 正文（h1.8, ls0.5）；「角色语音→」按钮 |
| 15 / 14 / 13 | 空态说明 / 解锁条件 / 加载文案 |
| 11 / 10 | 来源行·表头「N 位」·席位称号 / 卡片英文小字·表头副标题 |

### 5.3 间距与圆角
- 间距只用：**4 / 7 / 8 / 10 / 12 / 16 / 20 / 24 / 32 / 42 / 48 / 96**。
  16 = 正文块间距；20 = 按钮内边距；24 = 页面左右边距；96 = 长文顶部避让；32 = 特殊分组间距。
- 圆角：列表 / 卡片按钮 **22**，返回键 **24**，首页箭头 **26**，语音入口 **20**。
- 长文 padding：左右 24、上 `safe.top + 96`、下 `safe.bottom + 48`；列表页：左右 `16 + safe`、
  上 `safe.top + 64 + 8`、下 `16 + safe.bottom`（表头高 64）。

### 5.4 材质与阴影
- 玻璃按钮 = 35% 元素色填充 + 1px 60% 元素色描边 + 黑色 16% 投影（blur 12 / offset 0,4）。
  `backgroundColor == Colors.black` 为特例：固定 60% 黑色，用于返回键。
- 按压：缩放到 0.97（110ms `easeOutCubic`），松开 160ms `easeOutCubic`（不用 `elasticOut`，避免过冲回弹）；
  最短按压 110ms，`_busy` 350ms 防连点。列表页自绘的表头返回键同样用 0.97。
- 悬浮表头 = 黑色 60% + 底部 1px 白 12% + 黑色 18% 投影。图标 = 24×24，白色 20% 柔光（blur 4 / spread 0.5），`cacheWidth: 96`。
- **禁止** `BackdropFilter` / `ImageFiltered` / 大面积 `Opacity`：全项目 0 处实时模糊，靠透明度模拟磨砂。

## 6. 硬性规则

### 6.1 必须
1. 任何可点击卡片 / 按钮 → 复用 `SolidGradientButton`（自带按压缩放、防连点、语义标签）。
2. 任何长文渲染 → `parseCharacterTextDocument()` + `CharacterTextView`；**禁止**在 `build()` 里解析、正则清洗或 `split`。
3. 新页面必须有返回入口，返回按钮用唯一 Key，命名沿用 `xxx-back-button`。
4. 资源路径一律走 `Character.storyAssetPath` / `voiceAssetPath`，**禁止**手拼字符串。
5. 新增资源目录必须在 `pubspec.yaml` 的 `flutter.assets` 声明（漏声明 → 直接显示「未收录」）。
6. 颜色透明度用 `withValues(alpha: x)`；`withOpacity` 已废弃，不要用。
7. 布局必须能在 **1.4 倍系统字号**下不溢出（见 6.3）。
8. 注释用中文解释「为什么」；文件头写清职责。

### 6.2 禁止
1. **不要**引入状态管理、路由库、代码生成、第三方 UI / Markdown 库（如 Provider、go_router、freezed）；「零依赖」已验证足够。
2. **不要**用 `InkWell` / `ElevatedButton` / `Card` 等 Material 默认组件替换自绘样式（水波纹已全局关闭）。
3. **不要**改实测过的性能参数（极光 30fps、静态暗角分层、650ms 延迟解析、`addAutomaticKeepAlives: false`、
   `cacheWidth: 96`），除非有 profiling 数据；原因见 §9。
4. **不要**为了「更现代」重写能正常工作的代码；改动应尽量小、可回滚。
5. **不要**一次改多个页面；一次只做一件事，改完跑测试。
6. **不要**删除或弱化 `test/` 的既有断言（它们锁定字号、颜色、Key、排序与懒加载行为）。

### 6.3 无障碍约定
- `main.dart` 把 `textScaler` 夹在 `0.8~1.4`，防止 64 高表头、黄金比例卡片、40 高语音按钮被撑破。
- 两个列表页表头的主标题列包在 `FittedBox(fit: scaleDown, alignment: centerLeft)` 里，字号再大也只等比缩小。
- 新写的固定高度容器必须假设 `textScaler = 1.4`；能换成 `minHeight` + `FittedBox` 就别写死高度。

## 7. 常见任务

### 7.1 新增一个国家
1. `catalog_page.dart` 的 `_nations` 追加 `_Nation(nameZh, nameEn, color)`（顺序即网格位置）。
2. `character_list_page.dart` 追加 `const List<Character>`（**按英文名 A–Z 升序**），并在 `_charactersByCountry` 注册。
3. 放好资源（见 7.2），并同步 `widget_test.dart` 中「八个国家均显示正确的角色数量」的期望值。

### 7.2 新增一个角色
1. 放资源：`assets/stories/<中文名>.md`、`assets/voices/<中文名>_语音.md`
   （文件名必须与 `zhName` 完全一致，除非在 7.6 登记映射）。
2. 在对应国家的 `const List<Character>` 里按英文名顺序插入：
   ```dart
   Character(enName: 'Albedo', zhName: '阿贝多',
       elementColor: Color(0xFFCC9046),  // 元素标准色，见 5.1
       elementIconPath: 'assets/elements/geo.png'),
   ```
3. 需要「月轮 / 始基力」图标时，在 `character_list_page.dart` 的 `_extraIcons` 按中文名登记。
4. 跑 `flutter test`；再用真实资源 `flutter run` 点开验证（缺资源会显示「未收录」）。

### 7.3 新增一个特殊角色分组

在 `other_list_page.dart` 的 `_sections` 追加 `_OtherSection(title, entries)`；表头「N 位」按 `_totalCount` 自动求和。

### 7.4 只改故事 / 语音内容

**只改 `.md` 文件，不要动 Dart。** 支持 `#`/`##` 标题、`解锁条件`、`来源页面`、`---`、引用与列表（会被清洗）。
改完需重新构建（资源在打包时复制）；新增文件要确认目录已在 `pubspec.yaml` 声明。

### 7.5 新增图标

放进 `assets/elements/`（目录已声明），文件名小写 + 下划线；引用时写完整相对路径。
原图 130–250 KB/张，显示时必须给 `width/height` 并设 `cacheWidth`（当前为 4 倍密度）。

### 7.6 文件名映射（`zhName` 与文件不同名）

`character.dart` 的 `_resolveAssetBaseName` 目前有三条例外，新增特例加在这里并补注释：
`「散兵」斯卡拉姆齐` → `流浪者`；`空` / `荧` → `旅行者`。

## 8. 测试规范
- 共 **32 个用例**（解析器 14 + 界面 18），只有两个测试文件；视口统一 `1170×2532 @3.0`（`_usePhoneViewport`），
  否则目录页会在默认 800×600 横屏下溢出。
- **点击按钮后必须两段 pump**：`SolidGradientButton` 有 110ms 最短按压 + 620/650ms 转场。
  用现成的 `_tapSolidButton`，或 `pump()` → `pump(150ms)` → `pump(900ms)`。
- 测试依赖的 Key（改名会挂）：`character-text-list`、`character-detail-back-button`、
  `character-voice-back-button`、`character-voice-entry-button`、`other-list-back-button`。
- **`>50KB` 资源在 `AssetBundle.loadString` 里会走 isolate**，widget 测试的假时钟等不到它完成。
  页面级用例只能选 50KB 以内的资源（现用 `爱可菲_语音.md`，约 17KB）；极限规模用合成 2000 块文档覆盖。
- 断言包含具体样式数值（字号 / 字重 / 颜色），改设计就是改测试；**这是有意为之**，别放宽。
  不要写依赖真实时间的测试，所有等待都用 `pump(Duration)`。

## 9. 性能取舍（已做的取舍，别推翻）

| 位置 | 做法 | 原因 |
|---|---|---|
| 极光背景 | 进度量化 ~30fps；静态暗角独立 `DecoratedBox`；周期取 2π 整数倍；`RepaintBoundary` + `willChange` | 每帧 4 个全屏径向渐变 + 96 星点，和正文抢帧预算；整数倍周期保证无缝循环 |
| 长文渲染 | `ListView.builder` 只构建视口附近块 | 最大语音稿约 1700 块，整篇布局会卡顿 |
| 长文块 | `SizedBox(width: double.infinity)` | 还原旧 `Column(stretch)` 全宽语义（居中分隔线、标题行 `Expanded` 依赖它） |
| 图标 | `cacheWidth: 96` | 原图约 3000px，直接解码会占满 `ImageCache` |
| 转场 | 解析延后 650ms | 避免动画期间做正则清洗 |

已知代价（可接受）：转场期间前后两页各有一个极光 `AnimationController` 在跑（被覆盖路由的
`TickerMode` 会被框架置为 `false`，不会真的重复出帧）。

## 10. 已知缺口 / 待办
- **缺资源**（显示「未收录」，属预期降级）：国家列表缺诺伊（至冬）；
  特殊角色缺皮耶罗、卡皮塔诺、多托雷、普契涅拉、席诺拉、潘塔罗涅、纳贝里士、若娜瓦、
  伊斯塔露、阿斯莫代与坎瑞亚五大罪人（共 15 条）。
- 诺伊暂用 `Colors.grey` + `assets/elements/empty.png` 占位；`README.md` 仍是 Flutter 模板。
- 可读性债：两个列表页表头约 80 行几乎重复；`_GlowIcon` 与 `_ElementIcon` 近乎相同；
  转场代码在 `home_page` / `catalog_page` / `page_routes` 各写一份。
- 竖屏是**硬约束**：目录页是「Column + Spacer + 不可滚动网格」，横屏会溢出，不要移除锁屏。

## 11. 构建与签名（**改动前务必读**）

| 项 | 说明 |
|---|---|
| applicationId | `com.projectgenshin.characters`（`android/app/build.gradle.kts`） |
| namespace | 同上，必须与 `MainActivity.kt` 的 `package` 一致 |
| keystore | `android/app/upload-keystore.jks`（PKCS12，别名 `genshin`，有效期 10000 天） |
| 密码文件 | `android/key.properties`（`storeFile` 相对 `android/app/`） |
| 版本控制 | `android/.gitignore` 忽略 `key.properties` 与 `**/*.jks`——**不入库，必须单独备份** |
| 兜底 | `key.properties` 缺失时自动退回 debug 签名，保证 `flutter run` 可用 |
| 版本号 | `pubspec.yaml` 的 `version: x.y.z+N`；**是否修改、如何修改必须由用户亲自指明，AI 不得自行改动** |

1. **禁止 AI 发布**：AI 修改并完成测试后，**必须交给用户核查**；用户核查后会自行 release，**不需要也不允许 AI 执行发布**。AI 不得自行运行 `flutter build apk --release` 或发布 APK。
2. **版本号等发布相关改动须用户亲自指明**：包括但不限于 `pubspec.yaml` 的 `version`（版本名与构建号 N）、`applicationId`、签名配置，未经用户明确指示，AI 不得自行修改。
3. **改 `applicationId` 等于换了一个 App**（旧包并存、数据不互通）；**换签名必须卸载重装**，同一 keystore 才能覆盖升级。
4. 发布构建（**仅用户执行**）：`flutter build apk --release`，产物 `build/app/outputs/flutter-apk/app-release.apk`。
5. keystore 一旦丢失，就无法再发布「可覆盖安装」的更新，只能让用户卸载重装。

## 12. 代码风格
- `dart format` 默认 80 列；提交前对改动文件跑一次。
- 私有 Widget / 辅助类以 `_` 开头（`_CharacterButton`、`_GlowIcon`）；私有构建方法 `_buildXxx`；
  文件级常量 `_xxx` 或 `class` 内 `static const`。
- 泛型集合字面量显式写类型：`<Widget>[]`、`<Character>[...]`，全项目一致。
- 文件内部顺序：构造函数 → 字段 → 生命周期/方法 → `build()` → 私有构建方法 → 文件级私有 Widget。
- 注释解释取舍与历史原因（“为什么 650ms”“为什么拉伸宽度”），不要复述代码。
- 常量优先 `const`；`StatelessWidget` 优先于 `StatefulWidget`。

## 13. 提交前检查
- [ ] `flutter analyze` 无 issue
- [ ] `flutter test` 全部用例通过
- [ ] 新增资源已落地，目录已在 `pubspec.yaml` 声明
- [ ] 新页面有返回入口 + 唯一 Key
- [ ] 没有引入新依赖、新字号、新颜色值
- [ ] 布局在 1.4 倍系统字号下不溢出
- [ ] 没有破坏 `test/` 既有断言
- [ ] 改了架构 / 约定 / 构建配置 → 已同步本文件
