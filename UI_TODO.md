# 移动端触控 UI —— 落实清单

> 每完成一项就勾掉；发现错误追加到「踩坑记录」。
> 每次动手前先读这份文件。

## 目标效果（以网页预览为准）

预览文件：`/sdcard/DSHBox/ui-preview/mode2.html`
本地访问：`http://192.168.2.168:8102/mode2.html`

### 面板
- 宽 340，圆角 16，边框 #1B2434
- 背景 rgba(14,20,32,.97)
- 阴影 **右下偏移**：`box-shadow: 14px 18px 44px rgba(0,0,0,.75)`
  - 光从左上方照下来 → 右下阴影明显，左上基本没有

### 类别行（顶部）
- `‹   Hitbox   ›` —— 左右箭头切换类别
- 类别只有两个：**Hitbox** / **Button**

### Hitbox 类别
- 只有：IDLE ALPHA 滑条、PRESSED ALPHA 滑条、STYLE 条、SAVE/RESET/EXIT
- 没有方向键、没有 SIZE、没有 SCREEN

### Button 类别
- 三段预设：`Pad Left | Pad Right | Free`（一个大框分三格）
- 方向键 ← ↓ ↑ →（微调偏移）
- SIZE − 100% +
- IDLE ALPHA / PRESSED ALPHA 滑条
- SCREEN: WINDOW
- SAVE/RESET/EXIT

### 滑条
- 从**左边缘**向右延伸（不是从中间）
- 填充与轨道**同高 8px**，都是 4px 圆角
- 左端 4px 圆头固定 + 中段拉伸 + 右端 4px 圆头固定

### 交互
- 预设模式下改大小 = 改**全部**按钮
- 自由（Free）模式只改**选中**按钮
- 点按钮选中，点空白取消，点悬浮窗不取消
- 折叠态只显示类别行 + 三个按钮

## 落实步骤

- [ ] 1. 面板 PNG 重渲染：加入类别行 + 三段预设的尺寸
- [ ] 2. 阴影改为右下偏移（重新渲染面板 PNG）
- [ ] 3. 类别行：‹ Hitbox/Button › 左右切换
- [ ] 4. Button 类别才显示三段预设
- [ ] 5. 方向键恢复（Button 类别下显示）
- [ ] 6. 滑条：左端对齐 + 同高 + 圆角
- [ ] 7. 阴影方向（代码侧）
- [ ] 8. 编译验证
- [ ] 9. 装机验证

## 踩坑记录

（每发现一个错误追加一条）

### 已知踩过的坑
1. `FlxSprite.scale` 默认以**中心**为原点 → 必须先 `origin.set(0,0)`
2. `FlxTypedGroup` **没有 x/y/setPosition** → 逐个成员设置
3. 创建代码不能放 `layoutPanel`（每次布局都会新建对象 → 内存泄漏）
4. `font` 只在 `buildModernUI` 作用域内
5. 面板素材 2x → 显示要 `scale 0.5`
6. 阴影边距 60 物理 = 30 逻辑（素材里 panel 在 left:60）
7. 截图必须隔离元素（visibility 隐藏其它）
8. `scale.y = 0.25` 会让 16px 素材显示成 4px（应为 0.5）
9. `legend` / `font` 等局部变量跨函数不可见
