## Miuix Flow

面向 Flutter 的 HyperOS 风格组件库，提供动态主题、可变字重图标、弹性滚动和液态玻璃组件。

[![Flutter](https://img.shields.io/badge/Flutter-3.50.1%2B-02569B?logo=flutter)](https://flutter.dev/)
[![Dart](https://img.shields.io/badge/Dart-3.14%2B-0175C2?logo=dart)](https://dart.dev/)
[![License](https://img.shields.io/badge/License-Apache%202.0-2088FF)](LICENSE)

### 组件预览

| 设置 · 浅色 | 设置 · 深色 | 天气 · 浅色 | 天气 · 深色 |
| :---: | :---: | :---: | :---: |
| [![浅色设置](assets/controls_light.png)](assets/controls_light.png) | [![深色设置](assets/controls_dark.png)](assets/controls_dark.png) | [![浅色玻璃面板](assets/glass_light.png)](assets/glass_light.png) | [![深色玻璃面板](assets/glass_dark.png)](assets/glass_dark.png) |

### 模块

通过 `package:miuix_flow/miuix_flow.dart` 导入全部组件，也可以按需导入下列模块。

| 入口 | 用途 |
| --- | --- |
| `theme.dart` · `color.dart` | 浅色与深色主题、动态配色（通过 `colorSpec` 选择 2021、2025 或 2026，2026 自动使用 CMF，2025 支持 Tonal Spot、Neutral、Vibrant 和 Expressive）、字体和动效 |
| `foundation.dart` · `layout.dart` | 连续圆角、卡片、进度条、滚动条、回弹与下拉刷新 |
| `controls.dart` · `pickers.dart` | 按钮、开关、滑块、日期和颜色选择器 |
| `navigation.dart` | 折叠顶栏、标签页、分页、底部与侧边导航 |
| `preferences.dart` | 设置项和偏好控件 |
| `overlays.dart` | 菜单、对话框、底部抽屉和提示 |
| `icons.dart` | 矢量图标与可变字重符号 |
| `blur.dart` · `glass.dart` | 背景采样、模糊、玻璃材质和交互组件 |

### 快速开始

需要 Flutter 3.50.1 或更高版本，Dart 版本范围为 `^3.14.0`。在应用的 `pubspec.yaml` 中添加 Git 依赖。

```yaml
dependencies:
  miuix_flow:
    git:
      url: https://github.com/Zencok/miuix-flow.git
      ref: main
```

运行 `flutter pub get`。应用项目应提交 `pubspec.lock`，让不同环境使用相同的依赖版本。

### 使用

将以下代码放入 `lib/main.dart`，运行 `flutter run`。点击按钮可切换明暗主题。把 `MiuixTheme` 放在应用根部，页面和浮层便能共享配色。

```dart
import 'package:flutter/material.dart';
import 'package:miuix_flow/miuix_flow.dart';

void main() {
  final dark = ValueNotifier(false);
  runApp(
    ValueListenableBuilder<bool>(
      valueListenable: dark,
      builder: (context, isDark, child) => MiuixTheme(
        data: isDark ? MiuixThemeData.dark() : MiuixThemeData.light(),
        child: MaterialApp(
          theme: isDark ? ThemeData.dark() : ThemeData.light(),
          home: Scaffold(
            body: Center(
              child: MiuixButton(
                onPressed: () => dark.value = !isDark,
                child: Text(isDark ? '切换到浅色' : '切换到深色'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
```

#### 液态玻璃

用 `MiuixLayerBackdropCapture` 包裹背景内容，把玻璃组件放在它上方的独立图层中。两者共用一个 `MiuixLayerBackdrop`，由创建它的页面在 `dispose()` 中释放。

如果玻璃只显示纯色，请检查背景是否已经绘制，以及玻璃组件是否被包在自己的捕获层内。需要预加载着色器时，在 Flutter 初始化后调用 `await MiuixGlassRendering.load()`，可通过 `MiuixGlassRendering.loadError` 检查加载错误。

仅供弹窗或抽屉使用的背景可选用 `MiuixLayerBackdrop.onDemand()`。首个监听者订阅后，快照在下一次绘制结束时可用。直接读取快照时使用默认构造函数。

#### 滚动与分页

- 用 `MiuixOverscroll` 包裹滚动视图。横向列表需将两者的方向都设为 `Axis.horizontal`。保留列表默认的滚动物理，避免重复回弹。
- 需要下拉刷新时，将 `MiuixPullToRefresh` 放在 `MiuixOverscroll` 外层。
- `MiuixPager` 支持触摸、横向滚轮和 Shift 加滚轮翻页。传入自己的 `PageController` 时，在页面完成布局后调用 `springAnimateToPage(index)`，并在页面销毁时释放控制器。

#### 可变字重图标

`MiuixIcons.symbol.names` 列出可用名称。通过 `weight` 设置 150 至 700 的字重，或通过 `weightAnimation` 让笔画随交互变化。

```dart
MiuixSymbol(
  symbol: MiuixIcons.symbol.infoFill,
  weight: MiuixSymbolWeights.medium,
  tint: const Color(0xff3482ff),
  contentDescription: '信息',
)
```

### 许可与致谢

Miuix Flow 基于 [ChuxinNeko/flutter_miuix](https://github.com/ChuxinNeko/flutter_miuix) 开发，组件设计与交互移植自 [Miuix](https://github.com/compose-miuix-ui/miuix)。项目采用 [Apache License 2.0](LICENSE)，版权和来源声明见 [NOTICE](NOTICE)。
