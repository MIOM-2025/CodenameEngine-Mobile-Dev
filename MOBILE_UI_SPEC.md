# 移动端触控 UI —— 制作经验与规格

> 这份文档记录踩过的坑和最终确定的做法，避免重复试错。

## 一、素材渲染（最关键）

### 必须遵守

1. **渲染分辨率和显示尺寸的关系**
   - 素材按 **2x** 渲染（`deviceScaleFactor: 2`），代码里统一 `scale.set(0.5, 0.5)` 显示
   - 不要用 4x：缩到 1/4 会因纹理过滤丢细节，反而更糊
   - 不要用 1x：游戏画面在 2340 宽的屏幕上会被放大 1.5x 以上，1x 素材直接放大必糊

2. **截图必须隔离元素**
   - 页面里多个元素都用 `position:absolute; left:0; top:0` 时，`page.screenshot({clip})` 会把它们一起截进去
   - 每次截图前执行：`document.querySelectorAll("*").forEach(e => e.style.visibility = 只留目标) `
   - 否则面板 PNG 右上角会出现别的按钮的残影

3. **阴影必须留足裁剪区**
   - `box-shadow: 0 18px 44px` 需要四周至少 **60px** 余量
   - 面板 340×490 → 裁剪区 460×640
   - 否则阴影会在边缘被切断成一条直线，看起来像描边

4. **图标必须烘焙进按钮**
   - 不要用「按钮底 + 图标 sprite 叠加」——两套坐标系统必然错位
   - 正确做法：把图标直接画进按钮 PNG，游戏里只贴一张图
   - 图标占按钮约 **42%**（15px / 34px），太大显拥挤，太小看不清

5. **精灵图减少文件数**
   - 7~11 个按钮合成一张横向条 `btn_strip.png`（238×34 或 374×34）
   - 游戏里 `loadGraphic(path, true, 68, 68)` 自动切帧（2x 素材用 68）
   - 对齐由格子尺寸保证，不依赖运行时计算

## 二、九宫格（9-slice）

**如果非要用九宫格拉伸面板，必须**：

```haxe
sp.origin.set(0, 0);   // 关键！FlxSprite.scale 默认以中心为原点
sp.scale.set(w / sp.width, h / sp.height);
```

不设 origin 会导致九块全部错位拼不上，看起来像「面板崩坏」。

**但更推荐**：直接用两张固定尺寸 PNG（展开 / 折叠），不做拉伸，最简单可靠。

## 三、滑条

### 三段式（圆头不变形）

```
[fill_l 4px] [fill_m 拉伸] [fill_r 4px]
```

- 左圆头 `x` 必须严格等于轨道 `x`
- 中段从 `左圆头.x + 4` 开始
- 右圆头在 `左圆头.x + 4 + 中段宽度`
- 中段 scale：`目标宽 / 224`（2x 素材宽度），`scale.y = 0.25`（16 → 4？不，8/16/0.5）
- 数值 ≤ 8 时只显示圆头，隐藏中段

### 常见错误

| 症状 | 原因 |
|---|---|
| 滑条从中间向两边长 | `scale` 以中心为原点，没设 `origin(0,0)` |
| 填充比轨道粗 | `scale.y = 1`，没按 `8/frameHeight` 换算 |
| 圆头被拉成椭圆 | 中段拉伸时把圆头也算进去了 |

## 四、文字

### 竖直居中必须动态算

```haxe
function centerTextIn(t:FlxText, container:FlxSprite):Void {
    t.y = container.y + (container.height - t.height) * 0.5;
    t.x = container.x;
    t.fieldWidth = container.width;
}
```

**不要硬编码偏移**（如 `+13`）——换字体后行高变化就会偏。

### 字号（面板宽 340）

| 元素 | 字号 |
|---|---|
| 标题 | 13 |
| 选项名 | 17 |
| SIZE 数值 | 14 |
| SCREEN / STYLE | 12 |
| SAVE/RESET/EXIT | 12 |
| POSITION | 10 |
| IDLE/PRESSED ALPHA | 9 |

## 五、Flixel API 坑

| 坑 | 说明 |
|---|---|
| `FlxTypedGroup` 没有 `x/y/setPosition` | 必须给每个成员单独设坐标 |
| `FlxSprite.loadGraphic` 后直接 `scale` | 会以中心缩放，必须先 `origin.set(0,0)` |
| `FlxText` 的 `y` 是文本框顶部 | 不是视觉中心，要按 `height` 算 |
| 字段声明 `FlxSprite` 但赋值 `FlxText` | 调 `setFormat` 会编译失败，类型要写准 |
| `FlxText.bold` 对无粗体字形的字体无效 | 需要字体本身有 Bold 字重，或用 `borderStyle` 描边模拟 |

## 六、面板结构

### 展开态（340×490）

```
y=0    标题栏 44
y=52   类型行 34（‹  ‹ Hitbox ›  ›）
y=96   方向键行 34（← ↓ ↑ →，4×34 + 3×8 间隔）
y=140  SIZE 行 34
y=186  IDLE ALPHA 22
y=214  PRESSED ALPHA 22
y=246  SCREEN 条 34
y=290  SAVE/RESET/EXIT 38
y=476  内边距 14
```

### 折叠态（340×214）

```
y=0    标题栏 44
y=52   类型行 34
y=100  SAVE/RESET/EXIT 38
y=200  内边距 14
```

## 七、动画

| 项 | 时长 | 曲线 |
|---|---|---|
| 面板折叠/展开 | 0.15s | 指数插值 elapsed×22 |
| 其它 | 0.15s | quartOut |

## 八、测试开关

创建文件即可让游戏启动后自动进编辑器：

```bash
touch /sdcard/codename_test_ui.flag
```

删除该文件恢复正常流程。

## 九、已知未解决

1. **按钮拖出黑边**：Flixel sprite 无法渲染到 backBuffer 外，需要用 OpenFL 层（`MobileTouchOverlay`），目前未验证成功
2. **文字渲染与浏览器差异**：引擎用纹理采样，浏览器用矢量扫描，无法完全一致；除非把文字也预渲染成 PNG