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
- 只有：IDLE ALPHA 滑条、PRESSED ALPHA 滑条、SCREEN 条（在 STYLE 上方）、STYLE 条、SAVE/RESET/EXIT
- 没有方向键、没有 SIZE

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
- [x] 3. 类别行：‹ Hitbox/Button › 左右切换
- [x] 4. Button 类别才显示三段预设
- [x] 5. 方向键恢复（Button 类别下显示）
- [x] 6. 滑条：左端对齐 + 同高 + 圆角
- [ ] 7. 阴影方向（代码侧）
- [ ] 8. 编译验证
- [ ] 9. 装机验证

## 第五轮 → Haxe 正式版移植（2026-12-17）

- [x] 按 uiPreview.hx 重写 `source/mobile/funkin/backend/system/MobileControlSelectSubState.hx` 现代 UI（第 5 轮视觉/动画/交互）
- [x] 接入真实数据：options 预设、changeSize、hitboxAlpha 滑条、screenMode、hitboxType、nudge、RESET
- [ ] Haxe 编译验证（Haxe 4.3.7 arm64 已装入 /tmp/haxe_arm，neko 在 /tmp/neko，依赖安装后跑 typecheck）
- [ ] 虚拟屏/装机验证正式编辑器
- 详见 UI_DESIGN_DOC.md §13

## 预览迭代方式（铁律）

- 改预览只用**热刷新**：`uiPreview.hx` 每 0.4s 轮询自身 mtime，变化就 `FlxG.resetState()`
- **禁止 force-stop / 重启软件**；改完脚本等一下让游戏自己刷新即可
- 只有首次加载「带热刷新代码」的脚本需要一次重启，之后不再重启

## 已验证的预览迭代流程（2026-12-17）

- 改 `uiPreview.hx` → 用短距 swipe 点左下角热区（显示坐标 60,960，ms≥150）→ `FlxG.resetState()` 重载脚本 → `see` 截图。**全程不重启软件**
- 脚本 `update()` 里用 `FlxG.mouse.justReleased` + `FlxG.mouse.x/y`（逻辑坐标，1280×720）
- 诊断刷新成功的标志：改标题/改位置后热刷新画面立即变化

## 预览已完成的差异与交互（2026-12-17）

- 类别行 ‹ Hitbox / Button › 点击切换：Button 显示三段预设+方向键+SIZE+SCREEN，Hitbox 显示滑条+STYLE: WHITE
- 三段预设点击切换（seg_on 高亮 + 文字变色），带 1px 分隔线
- SIZE − / + 每次 ±5%（50–200%），实时更新百分比
- IDLE / PRESSED 滑条按住拖动改值（0–100），填充与数字实时更新
- SCREEN 条点击在 `WINDOW` / `FULL` 间切换
- 折叠按钮（右上）：展开 = panel_open，折叠 = panel_fold + 只留类别行与三个按钮，图标 ▼/▲ 切换
- RESET 恢复默认值（100% / 70 / 35 / Pad Left / WINDOW）
- 两个类别共用同一张 panel_open（同面板）

## 第二轮改动（折叠/拖动/动画，2026-12-17）

- 折叠态（Button 模式）保留预设条 + 两条滑条：可点预设、可拖滑条；箭头/SIZE/SCREEN/STYLE 淡出隐藏
- 重渲染 `panel_fold.png`（920×736，内容高 248）以容纳折叠态内容
- 三个按钮下边缘距面板内容底恒为 16px：展开 y=330..368，折叠 y=194..232，动画中线性插值（实时一致）
- 悬浮窗可拖动：按住标题栏移动（阈值 4px 与点击区分），所有元素一起移动
- 折叠/展开 0.18s 动画：面板 `scale.y` 0.5→0.3651 纵向收缩（`panel_open`，结束后切 `panel_fold`）、内容 alpha=1-2A 淡出、预设条/滑条/按钮 y 插值、fold 图标 A=0.5 切换 ▼/▲
- 滑条改为锁定拖动：按下轨道后一直跟随手指直到松手，移出轨道也继续跟（实测斜向 drag 70→81）

## 折叠动画修复（2026-12-17 第三轮）

- 折叠态内容全部淡出隐藏（预设条/滑条/STYLE/箭头/SIZE/SCREEN）：alpha=1-2A，A>0.5 时 visible=false；折叠态只剩标题+类别行+三按钮
- 上边缘固定：`PANEL.origin.set(0,0)` + `PANEL.offset.set(0,0)`，只用 `scale.y = 0.5 - 0.19444*ANIM` 控制高度（504→308），**不再调用 `updateHitbox`**（它按中心缩放会导致顶边跳动）
- `panel_fold.png` 恢复 920×616（内容 188）；折叠态按钮 y=134（底边仍距面板底 16）
- 动画 0.1s、ease-out `1-(1-t)²`（先快后慢）；动画中途再点折叠 → 从当前 ANIM 反向，不跳变
- 滑条/预设坐标固定（不再随 ANIM 插值），消除折叠后重叠/错位
- 修复：`layoutAll()` 漏更新 `CAT_TXT.text`（Hitbox 类别名仍显示 Button）

## 紧凑化 + 顶部固定 + 选中框遮挡修复（2026-12-17 第四轮）

- 预设选中框中间格左边缘被 1px 分隔线盖住 → 创建顺序改为 bar → 分隔线 → seg_on → 文字（线在下层）
- 面板按状态选素材并「命中内容高度」：Button 展开 `panel_open`(384)、Hitbox 展开 `panel_hitbox`(252)、折叠 `panel_fold`(144，重新渲染 920×528)
  - 按钮底边永远距面板内容底 16：Button 展开 y=330、Hitbox 展开 y=198、折叠 y=90（动画中按 ANIM 插值）
- 上边缘固定（关键）：**不再缩放面板素材**（缩放会把 60px 阴影边距一起缩，可见上边先上移再在切素材时纠正）。改为 `clipRect` 裁切底部（顶部像素不动），素材保持 scale 0.5、origin/offset=0；ANIM=1 时切对应素材并去掉 clip
  - Button 展开 clip 高 1008 → 528；Hitbox 展开 744 → 528（物理像素）
  - FlxRect 在 hscript 里用 `Type.createInstance(Type.resolveClass("flixel.math.FlxRect"), [...])` 创建
- `bar.png` / `seg_on.png` 同步进了 repo assets（之前只在 mod 目录）

## 第五轮（已验证，2026-12-17 接手）

- 接手修复 `layoutAll()`：恢复动作按钮 y（局部变量 `aim/atx` 取 `ACT_IMG[i]/ACT_TXT[i]`），折叠/切换类别时按钮随高度移动
- 虚拟屏逐项验证：初始 Button/Pad Left（高 340，无方向键）、Free（高 384 + 方向键）、Hitbox（252）、折叠（Button 190/Hitbox 144，按钮 y=136/90）、SCREEN 三模式 + 逐字符动画（临时放慢验证中间态后还原）、SIZE、滑条拖动、RESET、标题拖动
- 未单独截帧验证：按压缩放 0.85↔1.0、0.2s 状态动画中间帧（代码路径已确认）
- 脚本仓库副本：根目录 `uiPreview.hx`（584 行，与设备 mod 一致）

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
10. 改脚本后不要重启软件 → 用 `FlxG.resetState()` 热刷新（见上）
11. `Sys` 在脚本里调静态方法报 `Null Function Pointer`，**不可用于文件轮询**
12. vScreen 的 `tap` 是瞬时按下抬起，Flixel 的 `FlxG.mouse.justPressed` 抓不到 → 用短距 `swipe`（ms≥150）模拟点击，脚本用 `justReleased`
13. vScreen 帧序号随时在变，`see` 后要立刻动作，否则 `STALE_FRAME`（未执行，可重试）
14. `FlxG.mouse.x/y` 已是游戏逻辑坐标；坐标换算用 逻辑×显示比例（1792/1280=1.4）
15. 改脚本后 `FlxG.resetState()` 会重新读取脚本文件；不重启软件也能生效
16. 改 `scale` 前不要手动改 `origin`（会导致整体位移）→ 统一 `scale.set()` 后 `updateHitbox()` 再设 `x/y`
17. 折叠/展开动画若用 `updateHitbox()` 重算会按中心缩放 → 顶边跳动；要顶边固定就用 origin(0,0)+offset(0,0) 直接设 `scale.y` 与 x/y
18. 折叠态内容必须随 alpha 一起 `visible=false`，只靠透明会残留点击判定与错位重叠
19. 动画中途反向要记录 ANIM_START/ANIM_T 从当前进度重新 ease，不能直接跳目标

## 面板下边缘留白修复（2026-12-17）

- [x] 根因：panel_open 本体 384 vs 非 Free 内容高 340 → 按钮底到本体底 60 逻辑（多 44）
- [x] 方案：panel_open 切三段 panel_top/mid/bot，中段按 HH 拉伸，顶固定、底边连续移动
- [x] 删除面板素材选择/clipRect；预览脚本 uiPreview.hx 更新并同步设备 mod
- [x] 虚拟屏验证：Pad Left 340（留白 16）、Free 384、Hitbox 252、Hitbox 折叠 144、Button 折叠 190
- [ ] 动画中间帧单独截帧（放慢时长被热刷新缓存干扰，未成功）
- [ ] 正式版 Haxe 同步三段方案 + 编译验证

## 第七轮：Hitbox 共用 SCREEN 条（2026-12-17，已验证）

- [x] SCREEN bar/文本从 Button 组独立，Hitbox 显示在动作按钮下方（OY+244..278）
- [x] Hitbox 展开高度 252 → 294（留出 SCREEN 条空间）
- [x] hitBtn / 松开判定按类别区分 SCREEN 命中区（Button 282-drop..316-drop；Hitbox 244..278）
- [x] 折叠时 SCREEN 条随 FL 淡出并隐藏
- [x] 虚拟屏验证（1792×1008）：Hitbox 条显示 → 点击 FULLSCREEN → 折叠消失 → 展开 → 切回 Button 正常
- [x] 正式版 Haxe 同步（面板三段 / 四条缓动 / SCREEN 独立脉冲 / SIZE 长按连发）——见 UI_DESIGN_DOC §19
- [ ] CI 编译验证（push 触发 GitHub Actions；需用户同意 push）
- [ ] 真机手测（初始 / SCREEN 三态 / 连点打断 / 长按 200% / Button↔Hitbox / 折叠 / 三段面板 / Hitbox SCREEN 可点）

## 第八轮：平滑过渡 + 底边精确对齐 + Hitbox SCREEN 上移（2026-12-17）

- [x] 状态过渡 0.25s 三次 ease-out（easeS）；动作按钮 / SCREEN 条按 CATK 插值，消除类别切换瞬跳
- [x] HH 去掉独立补间，由 FL/DIR/CATK 推导（下边缘恒 = 按钮底 + 16px，逐像素对齐；上边缘固定）
- [x] Hitbox：SCREEN 移到 STYLE 上方（156..190），STYLE 198..232，动作按钮 240..278
- [x] 虚拟屏验证（Button/Hitbox/Free/折叠/切换）
- [x] 正式版 Haxe 同步
- [ ] CI 编译（push 需用户同意）
