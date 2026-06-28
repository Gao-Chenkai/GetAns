# CODE_WIKI_CN — 项目技术参考（中文）

本文件是 GetAns watchOS 方程求解项目的内部技术参考文档，面向开发者。涵盖架构、数据模型、求解算法、图表绘制、键盘与震动反馈，以及开发约定。

---

## 1. 项目概述

GetAns 是一个运行在 Apple Watch 上的 SwiftUI 应用，提供 5 个功能模块：

| 模块 | 功能 | UI 文件 | 核心算法 |
|------|------|---------|---------|
| 一元二次方程 | 求解 ax²+bx+c=0，展示抛物线并标注根/顶点 | [QuadraticEquationView.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/QuadraticEquationView.swift) | 判别式法（见 4.1） |
| 二元一次方程组 | 求解 a₁x+b₁y=c₁, a₂x+b₂y=c₂，展示两条直线与交点 | [LinearSystemView.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/LinearSystemView.swift) | 克莱姆法则（见 4.2） |
| 分式方程 | 求解 (ax+b)/(x+d)=c，绘制双曲线与渐近线 | [FractionalEquationView.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/FractionalEquationView.swift) | 去分母 → 移项合并 → 验根（见 4.3） |
| 自由模式 | 自定义左/右表达式，逗号分隔未知数，数值求解 | [FreeEquationView.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/FreeEquationView.swift) | Shunting-Yard 解析 + Newton/Bisection/Gradient-Descent（见 4.4） |
| 因式分解 | 多元多项式因式分解，输出因子列表+流程图 | [FactorizationView.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/FactorizationView.swift) | 7 策略链式尝试（见 4.5） |

所有模块统一采用 **MVVM** 架构：View 仅负责展示与用户交互；ViewModel 持有输入、计算状态及图表数据；纯数学函数/算法集中在 Model 层（`EquationSolver.swift`, `Polynomial.swift`, `MathExpression.swift`, `Fraction.swift`, `FreeModeSolver.swift`）。

---

## 2. 架构（MVVM）

```
┌──────────────────────────────────────────────┐
│                View (SwiftUI)                │
│  QuadraticEquationView, LinearSystemView, …  │
│  - 通过 @StateObject 绑定 ViewModel           │
│  - 内嵌 PolylineChartView / FlowChartView     │
│  - 内嵌 SymbolKeyboard / PolyKeyboard         │
└────────────────┬─────────────────────────────┘
                 │ $vm.text 绑定 + 按钮 @IBAction
                 ▼
┌──────────────────────────────────────────────┐
│             ViewModel (MainActor)            │
│  QuadraticViewModel, LinearSystemViewModel,  │
│  FractionalViewModel, FreeModeViewModel,     │
│  FactorizationViewModel                      │
│  - 持有输入字符串 @Published                  │
│  - 生成 ChartPoint / MarkedPoint 序列        │
│  - 组装 steps: [String]                       │
└────────────────┬─────────────────────────────┘
                 │ 调用纯函数
                 ▼
┌──────────────────────────────────────────────┐
│            Model / Algorithm 层              │
│  EquationSolver · Polynomial · MathExpr ·    │
│  Fraction · FreeModeSolver · ChartModels ·   │
│  KeyboardHelpers (Haptic + KeyButton)        │
│  - 无状态，纯函数                             │
└──────────────────────────────────────────────┘
```

### 2.1 ViewModel 约定（新增模块请遵循）

- 必须标注 `@MainActor final class XxxViewModel: ObservableObject`，确保所有 `@Published` 写入在主线程。
- 用 `@Published var xxxText: String = ""` 表达输入文本，避免在 View 中使用 `@State` 持有数学数据。
- 计算结果：`@Published var solution: XxxSolution? = nil`（由 Model 层的 struct 定义）。
- 图表数据：`@Published var curvePoints: [ChartPoint] = []`，`@Published var markers: [MarkedPoint]?`。
- 只暴露一个触发方法，一般命名为 `func solve()` 或 `func factorize()`，内部调用 Model 层，并填充所有 `@Published` 字段。

### 2.2 View 约定

- `@StateObject private var vm = XxxViewModel()` —— 每个屏幕一个 ViewModel。
- 每个输入字段通过 `$vm.xxxText` 绑定。
- 展示区严格按顺序：**结果 → 图表 → 解题步骤**。
- 所有组件高度 ≤ 120 pt，以确保 watchOS 屏幕完全可见。

---

## 3. 通用数据模型

### 3.1 `Fraction` — 精确分数类型

**文件：** [Fraction.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/Fraction.swift)

```swift
struct Fraction: Equatable {
    let numerator: Int64      // 分子（约分后）
    let denominator: Int64    // 分母（正数）
}
```

**核心方法：**
- `Fraction.fromDouble(_:maxDenominator:10000)` — 连分数算法，将浮点结果转为有理数，误差在 1/10000 内。
- `display` — 输出 "2/3" 或 "5"（分母为 1 时只输出分子）。
- `+ - * /` 运算符重载 —— 所有运算自动再约分。

**注意事项：** `Int64` 溢出风险；内部计算应避免嵌套 4 层以上乘法，必要时先调用 `Fraction.gcd(_:_:)` 预约分。

### 3.2 图表模型

**文件：** [ChartModels.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/ChartModels.swift)

```swift
struct ChartPoint: Identifiable { let x, y: Double }
struct MarkedPoint: Identifiable { let x, y: Double; let label: String; let color: Color }
struct ChartDataSet: Identifiable { let points: [ChartPoint]; let color: Color; let lineWidth: CGFloat }
```

ViewModel 负责将数学结果（如 "y=x²-5x+6"）采样为 `[ChartPoint]`，View 只负责绘制。

---

## 4. 算法详解

### 4.1 一元二次方程

**文件：** [EquationSolver.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/EquationSolver.swift) → `solveQuadratic`

Δ = b² − 4ac：
- Δ > 0：两个不同实根 x = (−b ± √Δ) / 2a
- Δ = 0：重根 x = −b / 2a
- Δ < 0：实域无解

**抛物线绘制（在 ViewModel 中）：** 自动以根/顶点为中心扩展 `±2` 单位，采样 80 个点。当方程退化为一次（a=0）时不绘图。

### 4.2 二元一次方程组（克莱姆法则）

**文件：** `solveLinearSystem`

输入：`(a1, b1, c1, a2, b2, c2)`
```
D = a1·b2 − a2·b1
Dx = c1·b2 − c2·b1
Dy = a1·c2 − a2·c1
x = Dx / D    y = Dy / D
```
特例：D = 0 时检查 `a1·c2 − a2·c1`，为零则无穷多解，否则无解。

**直线绘制：** 将每个方程变形为 `y = (c − a·x) / b`，在交点附近 ±span 范围采样 40 个点；若 b=0（竖直线），则改为对 y 采样。

### 4.3 分式方程

**文件：** `solveFractional`

输入：`(ax + b) / (x + d) = c`

算法：
1. **去分母**：a·x + b = c·(x + d)
2. **展开**：a·x + b = c·x + c·d
3. **移项**：(a − c)·x = c·d − b
4. **讨论**：
   - 若 a = c 且 c·d − b = 0：对任意 x ≠ −d 成立，解为所有不等于 −d 的数
   - 若 a = c 但 c·d − b ≠ 0：无解
   - 否则 x = (c·d − b) / (a − c)
5. **验根**：必须验证 x + d ≠ 0，否则为增根
6. **验算**：回代原方程并输出左边值 vs 右边常数 c

**双曲线绘制：** 在 x = −d 的两侧各采样 60 个点，避免连线穿过渐近线。同时画一条水平直线 y = c 以显示交点。

### 4.4 自由模式

#### 表达式解析（Shunting-Yard）

**文件：** [MathExpression.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/MathExpression.swift)

支持运算符：`+ − * / ^`（右结合），一元 `−` 自动识别。
支持函数：`sin cos tan log ln sqrt exp abs`（log=常用对数, ln=自然对数）。另外支持常数 `π` 和 `e`（可在键盘的"函数"布局中直接输入）。
变量以位置索引存储，eval 时按顺序填入 `[Double]` 值，零分配，O(1) 每次 token。

**使用方式：**
```swift
if let expr = MathExpression(expression: "x^2 + sin(x) - 2", variables: ["x"]) {
    let y = expr.evaluate(values: [1.5])
}
```

#### 数值求解

**文件：** [FreeModeSolver.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/FreeModeSolver.swift)

目标：f(x₁…xₙ) = leftExpr(…) − rightExpr(…) = 0

| 变量数 | 策略 |
|--------|------|
| n = 1 | (1) [−50,50] 网格扫描 → 发现符号变化用**二分法**；(2) 否则在最接近零点处启动 **Newton–Raphson**（用中心差分估计导数 h=10⁻⁷，最多 100 迭代）；(3) 再退化为二分法 |
| n = 2 | [−20,20]² 20×20 网格 → 最优点起**梯度下降**，自适应 lr（步长有效 ×1.05，失败 ×0.5，最多 500 迭代） |
| n ≥ 3 | 初值集 {0, ±1, ±0.5, 2}ⁿ 的梯度下降 |

**收敛判据：** `|f(x)| < 10⁻⁸` 或相邻步长变化 < 10⁻⁸。

### 4.5 多项式因式分解

**文件：** [Polynomial.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/Polynomial.swift) + [PolynomialParser.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/PolynomialParser.swift)

**数据结构：**
```swift
struct PolyItem: Equatable {
    let coefficient: Fraction
    let powers: [String: Int]      // 变量名 → 次数
}
struct MultiVarPolynomial {
    var items: [PolyItem]
    var variables: [String]        // 收集到的所有变量名
}
```

**平方差检测（在 `checkDifferenceOfSquaresWithSteps()` 中）：** 允许 `b²` 为纯常数（如 `x^2-4`）—— 之前要求两项都是变量平方，现已放宽。两项异号后分别做开方：`x^2 → x`，`4 → 2`，得到 `(x+2)(x-2)`。

**单变量特例：** `mainVariable` 仅在 `variables.count >= 2` 时才启动"主元法"分支，避免单变量多项式误入主元法。

**分解策略链**（在 `factorizeWithSteps()` 中按顺序尝试，每步成功都记录到 steps 中）：

1. **提取公因式**：所有系数的 GCD × 所有变量的最低公共幂
2. **公式法**：检测 `a² − b²`（平方差，允许常数项 b²）、`a³ ± b³`（立方和/差）、`a² ± 2ab + b²`（完全平方）
3. **十字相乘**：针对二次三项式 `ax²+bx+c` 试除因子
4. **主元法**（仅多变量）：选定最高总次数的变量作为主元，递归对系数多项式作分解
5. **分组分解**：尝试将项两两分组使每组具有公共因子，剩余 cofactor 再递归
6. **换元法**：若多个项具有相同的子表达式 `Y(x,y,…)`，用 `Y → t` 换元后分解再代回
7. **添项法**（后备）：少量 `+k·x −k·x` 扰动，使前面方法可被触发

**流程图：** ViewModel 额外维护 `flowNodes: [FlowNode]`，每个节点带 `isActive` 标志——通过 `keywordMap` 将 steps 中的中文策略标签（如"公式法：平方差"）精确映射到节点。单变量多项式不会点亮"主元法"节点。

**多项式字符串解析：**
- 按 `+/−` 切分各项，允许首项前带符号
- 项的系数可写为 `3`、`-2`、`1/2`、隐式 `1x^2` → `x^2`
- 变量部分支持 `xy`、`x^2`、`a^2b^(-3)`、`x^(2)`

解析入口：`PolynomialParser.parse("x^2 - y^2") → MultiVarPolynomial?`

---

## 5. 图表绘制（SwiftUI 原生，无第三方依赖）

### 5.1 `PolylineChartView`

**文件：** [PolylineChartView.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/PolylineChartView.swift)

- 绘制多条折线（多条 `ChartDataSet`），支持不同颜色/线宽
- 自动计算 x/y 轴范围，留 5% 边距；若包含原点则将其纳入视图
- **坐标轴参考线：** x = 0、y = 0 画为灰色虚线
- **标记点（MarkedPoint）：** 每个点画为彩色小圆，旁边放置 `label`（如 "x₁"、"顶点"）

内部使用 `GeometryReader` 将 `(x,y)` 投影到像素坐标：

```
pixel.x = 8 + (x − xMin) / (xMax − xMin) × (width − 16)
pixel.y = 8 + (1 − (y − yMin) / (yMax − yMin)) × (height − 16)   // y轴反向
```

### 5.2 `FlowChartView`

**文件：** [FlowChartView.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/FlowChartView.swift)

垂直流程链，每个节点：
- 左侧序号圆圈（蓝色或灰色）
- 中央圆角矩形（激活为蓝色，未激活为灰色），内写策略名
- 节点间使用 `arrowtriangle.down.fill` SF Symbol 作为箭头

在因式分解模块中，用于展示"提公因式 → 公式 → 十字 → 主元 → 分组 → 换元 → 添项 → 输出结果"的策略链及命中节点。

---

## 6. 自定义键盘 + 震动反馈

### 6.1 震动反馈（Haptic）

**文件：** [KeyboardHelpers.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/KeyboardHelpers.swift)

```swift
enum Haptic {
    static func tap()       // 普通按键点击: WKInterfaceDevice.play(.click)
    static func success()   // 求解/因式分解按钮: .success
    static func warning()   // 删除/退格: .directionUp
    static func error()     // 清空/输入校验失败: .retry
}
```

所有 `KeyButton` 在按下时调用 `Haptic.tap()`；求解按钮、因式分解按钮调用 `Haptic.success()`；删除键调用 `Haptic.warning()`；清空键调用 `Haptic.error()`。

### 6.2 `KeyButton` — 按键视觉编码

```swift
struct KeyButton: View {
    let label: String
    let role: KeyRole       // .number / .letter / .operator / .bracket /
                            // .function / .action / .variable
    let action: () -> Void
}
```

颜色映射：

| 角色 | 背景 | 文字 | 示例 |
|------|------|------|------|
| `.number` | white 0.15 | primary | `7`, `.` |
| `.letter` | teal 0.25 | primary | `a`, `x` |
| `.operator` | blue 0.35 | primary | `+`, `*`, `^` |
| `.bracket` | purple 0.3 | primary | `(`, `)` |
| `.function` | orange 0.3 | primary | `sin`, `√` |
| `.action` | red 0.4 | white | Delete, Clear |
| `.variable` | indigo 0.35 | primary | 因式分解模式下的 `x`, `y` |

### 6.3 SymbolKeyboard（自由模式，三布局）

- **数字：** 5×4 网格。`7 8 9 + (` / `4 5 6 - )` / `1 2 3 * ^` / `. 0 / = ,`
- **字母：** 5×5 网格 a–z；最后一行为 `z` + 占位 + 橙色删除键
- **函数：** 3 行。`sin cos tan √ (` / `ln log exp abs )` / `π e x y z`

所有布局底部都有一行独立的删除（橙色）+ 清空（红色）按钮（字母布局除外，删除键已在行内）。

### 6.4 PolyKeyboard（因式分解）

- **数字：** 5×4 网格混合数字、运算符、`(`、`)`、右下为变量快捷 `x`、`y`
- **字母：** 5×5 网格 a–z

底部一行删除+清空。无函数布局——多项式不支持三角函数/对数。

### 6.5 ModeToggle — 布局切换

药丸形切换按钮，当前布局填蓝色、其它为灰色；点击时触发 `Haptic.tap()`。

---

## 7. 新增一个求解模块的标准模板

> 若要新增"一元三次方程""指数方程"等功能，请按以下模板实施：

1. 在 `EquationSolver.swift`（或新文件）添加 `static func solveCubic(...) -> CubicSolution`，并保证返回值包含 `steps: [String]`
2. 新建 `CubicViewModel.swift`，声明 `@MainActor final class CubicViewModel: ObservableObject`，含：输入 `text`、输出 `solution`、图表 `curvePoints / markers`，并实现 `func solve()`
3. 新建 `CubicEquationView.swift`：`@StateObject private var vm = CubicViewModel()`，绑定输入字段+求解按钮+图表+步骤列表
4. 在 `ContentView.swift` 中增加一个 `NavigationLink` 条目
5. 在 `CODE_WIKI.md` 与本文件第 4 节追加一个算法小节
6. 运行 `xcodebuild -scheme "GetAns Watch App" -destination 'platform=watchOS Simulator,name=Apple Watch Series 11 (46mm)' build`

---

## 8. watchOS 约束与工作区约定

### 8.1 不可用 API（历史踩坑记录）

| 常见写法 | watchOS 状态 | 替代方案 |
|----------|-------------|----------|
| `TextField.keyboardType(.decimalPad)` | 不支持 | 自建数字键盘（见 SymbolKeyboard / PolyKeyboard） |
| `.textFieldStyle(.roundedBorder)` | 不支持 | `.textFieldStyle(.plain)` + 灰色 background + cornerRadius |
| `Darwin.sin / Darwin.abs` | 命名空间缺失 | `Foundation.sin(x)` / `Swift.abs(x)` |
| SwiftUI `sensoryFeedback` modifier | watchOS 不可用 | `WKInterfaceDevice.current().play(.click/.success/.directionUp/.retry)` |
| `UIKit` / `WatchKit` storyboards | 纯 SwiftUI 项目 | 全量使用 `NavigationStack`, `List`, `ForEach` |

### 8.2 屏幕空间

- Series 9 45mm 表盘有效区域约 396 × 484 逻辑像素。
- 所有内容必须包裹在 `ScrollView` 中，避免硬编码高度。
- 图表组件固定 `frame(height: 120)`，避免占满整屏。

### 8.3 字体约定

- 标题：`.font(.headline)`
- 说明文字：`.font(.caption)` `.foregroundColor(.secondary)`
- 数学公式：`.font(.system(.body, design: .monospaced))`
- 步骤编号：`.font(.caption2)` `.foregroundColor(.blue)`

### 8.4 结果色板

| 语义 | 颜色 |
|------|------|
| 解 / 因子 | `.green` |
| 步骤编号 / 图表标题 | `.blue` |
| 辅助说明 | `.secondary` |
| 错误 / 增根 | `.red` |

---

## 9. 测试与验证建议

项目不含单元测试（watchOS 目标极简），推荐人工覆盖以下典型用例：

### 9.1 一元二次方程

| 输入 | 期望 |
|------|------|
| a=1, b=−5, c=6 | x₁=2, x₂=3, 顶点在 (2.5, −0.25) |
| a=1, b=2, c=1 | Δ=0，x₁=x₂=−1（重根） |
| a=1, b=0, c=1 | Δ<0，实域无解 |
| a=0, b=2, c=−4 | 退化检测：提示 a 不能为 0 |

### 9.2 二元一次方程组

| 输入 | 期望 |
|------|------|
| a₁=1, b₁=1, c₁=5; a₂=1, b₂=−1, c₂=1 | x=3, y=2 |
| a₁=2, b₁=4, c₁=6; a₂=1, b₂=2, c₂=3 | D=0，无穷多解 |
| a₁=1, b₁=1, c₁=1; a₂=1, b₂=1, c₂=2 | D=0，无解 |

### 9.3 分式方程

| 输入 | 期望 |
|------|------|
| a=1, b=0, d=−2, c=3 | x=3；验根 x+d=1≠0，有效 |
| a=1, b=2, d=−2, c=1 | 去分母后 0x=0，对任意 x≠2 成立 |
| a=2, b=−4, d=−2, c=2 | x=0；验根 x+d=−2≠0，有效 |

### 9.4 自由模式

| 表达式 | 未知数 | 期望 |
|--------|--------|------|
| `x^2 − 5 = 0` | `x` | x ≈ ±2.236 |
| `sin(x) = 0.5` | `x` | 应能收敛到一个解（如 0.5236） |
| `x + y = 5, x − y = 1` | `x,y` | (3, 2) |

### 9.5 因式分解

| 输入 | 期望 |
|------|------|
| `x^2 - 1` | `(x+1)(x-1)`；流程图仅"公式法/平方差"节点高亮 |
| `x^2 - 4` | `(x-2)(x+2)`；流程图同上 |
| `a^2 + 2ab + b^2` | `(a+b)^2`；"完全平方"节点高亮 |
| `x^3 - 1` | `(x-1)(x^2+x+1)` |
| `6x^2 + x - 12` | `(2x+3)(3x-4)`（十字相乘路径） |

### 9.6 键盘与震动

- **数字/字母切换**：三布局中任一按键可触发 `Haptic.tap()`；删除键为橙色 `warning`；清空键为红色 `error`。
- **自由模式 → 函数布局**：检查 `sin`、`cos`、`π`、`e`、`√` 都能正确解析到 `MathExpression`。

---

## 10. 构建命令

```bash
cd /Users/chenkaigao/Documents/Program/Swift/GetAns

# 编译（推荐）
xcodebuild -scheme "GetAns Watch App" \
  -destination 'platform=watchOS Simulator,name=Apple Watch Series 11 (46mm)' build

# 清空中间产物后重新编译
xcodebuild -scheme "GetAns Watch App" \
  -destination 'platform=watchOS Simulator,name=Apple Watch Series 11 (46mm)' clean build
```

Xcode 打开：双击 `GetAns.xcodeproj`，选择 scheme `GetAns Watch App`。

---

## 11. 代码风格

- **缩进**：4 空格，不混用 Tab。
- **行宽**：建议 120 字符，超长表达式允许换行并对齐主运算符。
- **注释**：`// 章节说明` 允许，行间内联注释仅保留数学关键处（如"Δ = b² − 4ac"），避免叙述性注释。
- **命名**：Swift API Design Guidelines 风格。ViewModel 类型后缀 `ViewModel`，UI 组件后缀 `View`。
- **错误处理**：用户输入错误不 `fatalError`，用 `@Published var errorMessage: String = ""` 展示到屏幕。
- **主线程**：所有 ViewModel 标注 `@MainActor`，所有 `@Published` 写入在主线程。

---

## 12. 文件清单（快速定位）

```
GetAns Watch App/
├── GetAnsApp.swift                ← @main 入口
├── ContentView.swift              ← 主导航（5 个 NavigationLink）
├── EquationSolver.swift           ← 三个确定性方程求解器 + steps
├── QuadraticEquationView.swift    ← UI（绑定 QuadraticViewModel）
├── LinearSystemView.swift         ← UI（绑定 LinearSystemViewModel）
├── FractionalEquationView.swift   ← UI（绑定 FractionalViewModel）
├── FreeEquationView.swift         ← UI（绑定 FreeModeViewModel + SymbolKeyboard）
├── FactorizationView.swift        ← UI（绑定 FactorizationViewModel + PolyKeyboard）
├── Polynomial.swift               ← MultiVarPolynomial + 因子分解
├── PolynomialParser.swift         ← 字符串 → 多项式
├── MathExpression.swift           ← Shunting-Yard 解析与数值求值
├── FreeModeSolver.swift           ← 自由模式数值求解（网格+NR+梯度下降）
├── Fraction.swift                 ← 精确分数类型
│
├── QuadraticViewModel.swift       ← MVVM
├── LinearSystemViewModel.swift    ← MVVM
├── FractionalViewModel.swift      ← MVVM
├── FreeModeViewModel.swift        ← MVVM
├── FactorizationViewModel.swift   ← MVVM（含 flowchart 节点激活逻辑）
│
├── ChartModels.swift              ← 图表组件：共享模型
├── PolylineChartView.swift        ← 图表组件：折线 + 标记点
├── FlowChartView.swift            ← 图表组件：策略流程图
└── KeyboardHelpers.swift          ← 键盘组件：Haptic + KeyButton + ModeToggle
```
