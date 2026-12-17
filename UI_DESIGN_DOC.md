# Codename Engine Mobile UI —— 全量文档

> 本文件汇总「Codename Engine Mobile（FNF HaxeFlixel 移植）」移动端触控 UI 改造项目的全部内容：目标、设计规格、实现原理、素材、操作手册、踩坑记录、版本沿革、当前状态与待办。
> 更新日期：2026-12-17。对应脚本：`uiPreview.hx`（578 行，第 5 轮重写版，已在虚拟屏逐项验证，详见第 10/11 节；仓库副本 `uiPreview.hx`）。

---

## 1. 项目概述

- 起点：fork `QQQEB159/CodenameEngine-Mobile`，对 Codename Engine v0.4.0 beta 的移动端 UI 做全面改造。
- 目标：游戏内触控编辑器（Hitbox / Button 两类悬浮面板）外观与交互 **与 HTML 预览 `/sdcard/DSHBox/ui-preview/mode2.html` 完全一致**，参考 EEP 的触控操作体验。
- 方法（用户要求，铁律）：**不重编译 APK 也能预览** —— 用 HScript MOD 渲染一个纯显示/可交互的 UI 预览，开机自动加载（状态重定向），在虚拟屏上按 `vscreen` 接口操作，每次改脚本走**热刷新**（不要重启软件）。

### 1.1 常用路径速查

| 用途 | 路径 |
|---|---|
| 本地仓库 | `/root/Documents/deepseek-harness/default-workspace/CodenameEngine-Mobile-Dev` |
| 分支 | `mobile-overhaul`，最新提交 `2723c6c`（另有未提交改动，见 §11） |
| 预览 mod（设备） | `/storage/emulated/0/.CodenameEngine/mods/UI-Preview/` |
| 预览脚本 | `.../UI-Preview/data/states/uiPreview.hx`（567 行） |
| mod 配置 | `.../UI-Preview/data/config/modpack.ini` → `[StateRedirects] TitleState="uiPreview"` |
| 自动加载列表 | `/storage/emulated/0/.CodenameEngine/mods/autoload.txt` = `UI-Preview`（原始备份 `autoload.txt.bak` = `VMU`） |
| 字体 | `.../mods/UI-Preview/fonts/uniform-ultra.ttf` |
| 设计基准 HTML | `/sdcard/DSHBox/ui-preview/mode2.html`（另有 mode.html/full.html/gen*.html 等历史原型） |
| 字符动画 HTML 原型 | `/sdcard/DSHBox/ui-preview/textanim.html`，同时拷进仓库为 `preview-textanim.html` |
| 需求/踩坑清单 | 仓库 `UI_TODO.md` |
| Haxe 正式编辑器（待移植） | `source/mobile/funkin/backend/system/MobileControlSelectSubState.hx` |
| 游戏包名 | `com.yoshman29.codenameengine`（已装 versionCode 67 / commit 35d3120） |
| 构建 | `.github/workflows/android.yml`（ubuntu-latest，产物 ~240MB） |

---

## 2. 设计规格（以 mode2.html 为准）

### 2.1 面板
- 逻辑尺寸：宽 340，圆角 16；背景 `rgba(14,20,32,.97)`；边框 1px `#1B2434`
- 阴影**右下偏移**：`box-shadow: 14px 18px 44px rgba(0,0,0,.75)`
- 内容区布局（逻辑坐标，相对内容原点 `OX/OY`，见 §5.2）

### 2.2 配色 / 字体
- 强调 `#22D3EE`，正文 `#E6EDF6`，次要 `#9FB3C8`，数值 `#C9D6E4`，预设未选 `#8CA3BA`
- 滑条 IDLE 填充 `#22D3EE`（素材 `fill_*`），PRESSED 填充 `#6366F1`（素材 `fillp_*`）
- SAVE `#34D399` / 底 `#12351f`；RESET `#FBBF24` / 底 `#3a2a10`；EXIT `#F472B6` / 底 `#3a1219`
- 字体 `uniform-ultra.ttf`；**所有文字必须是 FlxText（抗锯齿 `antialiasing = true`）**，不得烘焙进 PNG

### 2.3 两个类别
- **Button**：类别行 → 三段预设 →（Free 时）方向键 → SIZE → IDLE/PRESSED 滑条 → SCREEN 条 → SAVE/RESET/EXIT
- **Hitbox**：类别行 → IDLE/PRESSED 滑条 → `STYLE: WHITE` 条 → SAVE/RESET/EXIT
- 类别切换：`‹ Hitbox/Button ›`（左侧/右侧 34×34 方块图标，`btn_strip` 帧 1/2）

### 2.4 三段预设
- 一个 312×34 的圆角条分三格（各 104 宽），不是三个独立按钮
- 三格文字 `Pad Left | Pad Right | Free`，各格之间 1px `#1B2434` 分隔线
- 选中格：叠加 `seg_on`（104×34，青色边框+深色底）并文字变 `#22D3EE`
- **创建顺序必须是**：`bar` → 分隔线（下层）→ `seg_on`（上层）→ 文字。若分隔线盖在高亮上，选中间格时左边缘会被遮住（第 4 轮修的 bug）
- **Free 模式才显示方向键**（← ↓ ↑ →，4 个 34×34，帧 9/8/7/10）；非 Free 隐藏方向键，且其下所有内容上移 44px、面板高度减少 44px（第 5 轮需求）

### 2.5 按钮 / 滑条 / 条
- SIZE：−（帧 3）| `100%` | +（帧 4），每次 ±5%，范围 50–200%
- 滑条：label（104 宽，9px）+ 轨道（120×8，2x 图 scale 0.5）+ 值（26 宽右对齐，10px）
  - 填充从左边缘向右，`fill_l/fill_m/fill_r` 三段（左圆头4px + 中段拉伸 + 右圆头4px）
  - IDLE/PRESSED 两套（`fill` / `fillp`）
  - 拖动为**锁定式**：按下轨道后跟手（可移出轨道/换方向），松手才结束
- SCREEN 条 312×34，三模式循环：`WINDOW` / `FULLSCREEN` / `16:9`，文本前缀 `SCREEN: `，点击时**逐字符切换动画**（见 §7.5）
- STYLE 条（Hitbox）：`STYLE: WHITE`，312×34
- 动作按钮：三个 96×38 图（`btn_save/reset/exit`）+ 文字，**下边缘始终距面板内容底 16px**

---

## 3. 预览运行机制

### 3.1 mod 加载
- `modpack.ini` 的 `[StateRedirects] TitleState="uiPreview"` → 游戏启动的 TitleState 被重定向到 `ModState("uiPreview")`，加载 `data/states/uiPreview.hx`
- `autoload.txt` 含 `UI-Preview` → 自动加载该 mod
- 脚本 `create()` 中：黑底、面板、标题、折叠按钮、类别行、预设、方向键、SIZE、滑条、SCREEN、STYLE、三个动作按钮，最后 `layoutAll()`
- `update(elapsed)`：动画推进 + 输入处理 + 热角
- 环境：`FlxG.width=1280`、`FlxG.height=720`（逻辑坐标）
- **静音**：预览 state 不播放任何声音（不需要额外处理；不要加音乐`）

### 3.2 热刷新（不要重启软件）
- 脚本 `update()` 的 `justReleased` 分支里有「热角」：
  ```
  if (mx < 80 && my > FlxG.height - 60) { FlxG.resetState(); return; }
  ```
- 操作：向虚拟屏左下角发送一次短滑（显示坐标 60,960 → 62,960，ms=150）→ `FlxG.resetState()` → ModState 重新读取 `uiPreview.hx`（文件改动立即生效）
- **不能不用 swipe 而用 tap**：桥的 `tap` 是瞬时按下抬起，Flixel 抓不到 `justPressed`（本脚本统一用 `FlxG.mouse.justReleased` 判定点击），swipe 持续多帧才可靠。热角同样要用 swipe
- 重置后状态恢复默认：CAT=Button、SEL=PadLeft、FOLDED=false、面板回初始位置 (PX,PY)

### 3.3 虚拟屏操作手册（DSHA 桥 127.0.0.1:3091）
- 头文件：`/root/.dsh/.bridge_headers`（内容 `X-Token: <token>`）
- 核心接口（详见 `/app/help`）：
  - `GET /app/vscreen/status`
  - `POST /app/vscreen/create?orientation=landscape`（无 Core 时）
  - `POST /app/vscreen/launch?coreInstance=$CORE&package=com.yoshman29.codenameengine`
  - `GET /app/vscreen/see?coreInstance=$CORE` → 返回 `previewB64`（JPEG）、`frameSeq`、`generation`、`package`
  - `POST /app/vscreen/swipe?coreInstance=$CORE&generation=$GEN&frameSeq=$FRAME&x1&y1&x2&y2&ms`
  - `POST /app/vscreen/tap?...&x&y`（瞬时）
- 当前 Core：`coreInstance=8e342d8c-101f-44c6-84ed-a57b934ffdcc`，displayId=7，landscape，1792×1008，density 320，channel=shizuku（Core 每次重建会变，用 `/app/vscreen/status` 现查）
- **坐标换算**：显示 1792×1008 ↔ 游戏逻辑 1280×720，比例 ×1.4（逻辑坐标 × 1.4 = 发给桥的显示坐标）；`FlxG.mouse.x/y` 是逻辑坐标
- `frameSeq` 每次 see 都会变：see 后必须立刻动作，否则 `STALE_FRAME`（明确未执行，可重试）。`/tmp/vs.js` 内部已做 see→立即 swipe 的封装与重试
- 图片查看：`/tmp/vs.js see` 会把 `previewB64` 解码写入 `/sdcard/vscreen.jpg`，然后用 read_image 查看（720×405 预览；`previewWidth=720`）

### 3.4 调试辅助脚本
- `/tmp/vs.js`（自建，本次接手更新）：`node /tmp/vs.js see`（重试抓帧→存图）、`swipe X1 Y1 X2 Y2 MS`（see→立即 swipe，失败重试）；`/tmp/vs2.js` 为同一封装的当前版
- HTTP 里 Core / Token 写死在文件头部，换 Core 时需改（当前 Core 见 §3.3）
- 若虚拟屏黑屏/包名为空：`vscreen launch` 把游戏带回前台，等 6–10 秒再 see（之前遇到过多次）
- 曾出现的系统锁屏：需要 `adb shell input -d <displayId> keyevent 224` + swipe 上滑（当时 adb 可用）；当前 adb 断开
- 错误弹窗 "Ok" 按钮的显示坐标约为 `(896, 555)`（1792×1008 下）
- 重要：设备 adb 目前断开（`adb_devices` 为空，`adb_connect 127.0.0.1:5555` 被拒），无法 `am force-stop` 重启游戏；只能通过 `vscreen launch` 带回前台

---

## 4. 素材

### 4.1 位置
- 仓库：`assets/images/mobile/ui/`（48 个 PNG）
- 设备 mod：`/storage/emulated/0/.CodenameEngine/mods/UI-Preview/images/mobile/ui/`（48 个）
- 注意：`bar.png`、`seg_on.png` 之前只在 mod 目录，第四轮已同步进仓库（`git status` 显示为未跟踪 `??`）

### 4.2 面板 PNG（2x，显示 scale 0.5）
所有面板 PNG 都有 60 逻辑像素（120 物理）的阴影/边距。逻辑尺寸 = 物理尺寸/2。**内容区=物理 (120,120)-(800,总高-120)**。
| 文件 | 物理尺寸 | 内容逻辑高 | 用途 |
|---|---|---|---|
| `panel_open.png` | 920×1008 | 384 | Button 展开（Free 满高） |
| `panel_hitbox.png` | 920×744 | 252 | Hitbox 展开（紧凑，消除留白） |
| `panel_fold.png` | 920×620 | 190 | 折叠态（当前版含预设；内容高 190） |
| `panel.png` | 旧素材 | — | 旧版面板（备用） |

面板生成参数（PIL，逻辑→物理 ×2）：画布宽 920；左/上边距 120；内容矩形 `[120,120] → [800, 120+内容高*2]`；圆角 32 物理；填充 (14,20,32,247)；描边 (27,36,52,255) 宽 2；阴影：同形状偏移 (+28,+36) 纯黑 alpha 191，高斯模糊 44，先画在底层。
生成脚本（当前容器）：`/tmp/mkfold4.py`（panel_fold 620）、`/tmp/mkfold3.py`（旧 528）、`/tmp/mkfold2.py`（旧 616）、`/tmp/mkfold.py`（旧 736）。`/tmp` 重启可能丢！

### 4.3 小图
- `btn_strip.png`：11 帧 68×68，索引 0 空 / 1 ‹ 粗左 / 2 › 粗右 / 3 − / 4 + / 5 ▼折叠 / 6 ▲展开 / 7 ∧上 / 8 ∨下 / 9 ‹左 / 10 ›右
- `bar.png` 312×34×2 的圆角条（预设条/SCREEN 条/STYLE 条底）
- `seg_on.png` 104×34×2（208×68）选中高亮（青边+深底）
- `track.png`、`fill_l/m/r.png`、`fillp_l/m/r.png`
- `btn_save/reset/exit.png`（96×38）
- 其它旧素材（ic_*, nine_*, small_*, sel.png, titlebar.png 等）为历史版本，当前脚本不用

---

## 5. 当前脚本 `uiPreview.hx` 架构（第 5 轮重写版）

### 5.1 全局变量（逻辑）
面板：`PANEL`, `PANELNAME`（当前素材名 open/hitbox/fold）, `PSRC`（动画中兜底素材名）, `CLIP`（FlxRect 裁剪对象）
文本/按钮引用：`FOLD_I`（折叠图标）, `CAT_L/CAT_R/CAT_TXT`, `SEG_ON`, `SEG_TXTS[3]`, `SIZE_TXT`, `SCR_TXT`, `ACT_IMG[3]`, `ACT_TXT[3]`
分组数组：`SEG_GROUP`+`SEG_RY`（预设条元素与其相对 y）, `G_DIR`（4 方向键）, `G_BTNREST`+`GB_BASEY`（SIZE 3 件+SCREEN 2 件及其 base y）, `G_HIT`+`G_HIT_BASE`（STYLE 条+文字）, `IDLE_BTN/PRESS_BTN/IDLE_HIT/PRESS_HIT`（滑条元素组：label/track/l/m/r/val）
`MOVERS`（可拖动的所有元素）
`BTN_IDS/BTN_SPR/BTN_SX/BTN_SY`（按压缩放的按钮 sprite 与基准 scale）

状态：`CAT`(1 Button / 0 Hitbox)、`SEL`(0 PadLeft / 1 PadRight / 2 Free)、`FOLDED`、`SIZEV`(100)、`VIDLE`(70)、`VPRESS`(35)、`SCRMODE`(0/1/2)
字符动画：`SCRNAMES=["WINDOW","FULLSCREEN","16:9"]`、`SCRFULL`（当前完整串）、`SCROLDTXT`、`SCROLDLEN`、`SCRANIM`(0..1, 1=完成)

动画 tween（当前值 / 起点 / 目标 / 进度）：
| 变量 | 含义 | 目标 |
|---|---|---|
| `FL`(FLs,FLt,FLp) | 折叠度 | 1 展开，0 折叠 |
| `DIR`(DIRs,DIRt,DIRp) | Free 方向键度 | 1 = Button 且展开且 SEL==2，否则 0 |
| `CATK`(CATKs,CATKt,CATKp) | 类别内容度 | 1 Button，0 Hitbox |
| `HH`(HHs,HHt,HHp) | 面板内容高 | `targetH()`，见 §5.3 |

按压反馈：`PRESSID`、`PSCALE/PSCS/PSCT/PSCP`（按下 0.85，松开 1.0，0.12s）
拖动：`PREVP`、`DRAGC/DRAG`、`DOX/DOY`、`DSX/DSY`、`SLIDE`(1/2 滑条)

### 5.2 坐标表（逻辑坐标，相对内容原点）
`PX=(1280-460)/2=410`, `PY=(720-504)/2=108`, `OX=PX+60=470`, `OY=PY+60=168`
`SEG_X=OX+14`, `SEG_Y=OY+94`, `SEG_W=104`
| 元素 | x | y（相对 OY） | 尺寸/字号 |
|---|---|---|---|
| 标题 | OX+16 | 14 | 13px 左对齐 |
| 折叠图标 | OX+296 | 10 | 24（帧 5 ▼/6 ▲） |
| 类别左/右 | OX+14 / OX+292 | 52 | 30（帧1/2） |
| 类别文字 | OX+48（宽244） | 58 | 17px 居中 |
| 预设条 bar | OX+14 | 94 | 312×34；三格文字 y=103, 11px |
| 分隔线 | OX+118 / OX+222 | 94 | 1×34 #1B2434 |
| 方向键（4） | OX+90+i*42 | 136 | 34，帧 9/8/7/10 |
| SIZE − / + | OX+14 / OX+292 | 178（非Free 134） | 34（帧 3/4） |
| SIZE 文本 | OX+48 宽244 | 184（非Free 140） | 14px |
| 滑条轨道 | OX+130 | 220 / 248（非Free 176/204） | 120×8 |
| 滑条 label | OX+14 宽104 | 同轨道 | 9px |
| 滑条值 | OX+256 宽26 右对齐 | 同轨道 | 10px |
| SCREEN 条 | OX+14 | 282（非Free 238） | 312×34 |
| SCREEN 文本 | OX+14 宽312 | 292（非Free 248） | 12px |
| STYLE 条 / 文本 | OX+14 | 156 / 166 | 312×34 |
| Hitbox 滑条 | OX+130 | 94 / 122 | 120×8 |
| 动作按钮 | OX+18+i*104 | 330（Button 高384）；198（Hitbox 高252）；折叠 136（Button 190）/ 90（Hitbox 144）；非Free 286 | 96×38 图 + 文字 +11 |

### 5.3 状态高度表（`targetH()`）
| 状态 | 内容高 |
|---|---|
| Button 展开 Free | 384 |
| Button 展开 非 Free（Pad Left/Right） | 340 |
| Hitbox 展开 | 252 |
| Button 折叠（含预设三格） | 190 |
| Hitbox 折叠 | 144 |

### 5.4 主要函数
- `eo(t)`：ease-out 指数，`1 - Math.pow(2, -10*t)`（先极快后极慢）
- `strip/img/txt/vline`：创建 sprite/text 并 add + push `MOVERS`（`img` 用原图 2x → 按目标 w/h 设 `scale` 后 `updateHitbox()`；`strip` 用 68×68 帧；`txt` 用 `FlxText.setFormat(Paths.font("uniform-ultra.ttf"), size, color, align)`）
- `regBtn(id, sp)` / `scaleBtn(id, k)`：按压缩放注册与缩放
- `setGroup(arr, alpha)`：统一设 visible(alpha>0.001) 与 alpha
- `updSlider(own, y, val)`：更新滑条 6 个元素的位置/宽度（`setGraphicSize(w-8,8)`，最小 w=10）/文本
- `makeSlider(x,y,val,pre,name,own)`：创建滑条（6 元素 push own）
- `setVals()`：滑条 y（Button 用 `OY+220/248 - drop`，Hitbox 固定 `OY+94/122`）+ 各自 alpha（Button=`FL*CATK`，Hitbox=`FL*(1-CATK)`）
- `setScrText()`：SCREEN 文本逐字符动画
- `layoutAll()`：每帧调用（见 §5.5）
- `syncAnim()`：状态变更时设置 4 组 tween 的目标并重置起点/进度；HH 变更时 `PSRC=PANELNAME`
- `shiftAll(dx,dy)`：拖动面板时平移所有 `MOVERS`
- `hitSlider(mx,my)` / `hitBtn(mx,my)`：命中测试（返回 id 字符串）
- `doReset()`：RESET 按钮（SIZE 100, VIDLE 70, VPRESS 35, SEL 0, SCREEN WINDOW）
- `create()` / `update(elapsed)`

### 5.5 `layoutAll()` 关键逻辑
1. 目标素材：`FOLDED→"fold"` ; `CAT==0→"hitbox"` ; 否则 `"open"`
2. `needH = (HH+120)*2`（物理裁剪高）；若 `needH > 目标素材物理高` → 用 `PSRC`（动画缩放中兜底）
3. 素材切换：`PANEL.loadGraphic(Paths.image("mobile/ui/panel_"+useName))`；设置 `origin(0,0)`、`offset(0,0)`、`scale(0.5,0.5)`、`x=PX,y=PY`
4. 顶部固定裁剪：`needH >= mh` → `PANEL.clipRect=null`；否则 `CLIP.height=needH; PANEL.clipRect=CLIP`（素材不缩放，只从底部裁；**上边缘绝对不动**）
5. alpha：`actB = FL*CATK`（Button 内容）、`actH = FL*(1-CATK)`（Hitbox 内容）、`aDir = actB*DIR`（方向键）、`CATK`（预设，折叠时仍显示）
6. 位置：`drop = 44*(1-DIR)`；`G_BTNREST[i].y = OY+GB_BASEY[i]-drop`；`G_HIT[i].y = OY+G_HIT_BASE[i]`；`SEG_GROUP[i].y = OY+94+SEG_RY[i]`
7. 按钮 y：`expY = 330-drop`（Hitbox:198），`foldY=136`（Hitbox:90），`ay = OY+foldY+(expY-foldY)*FL`
8. `FOLD_I.animation.frameIndex = (FL<0.5)?6:5`；`CAT_TXT.text = CAT==1?"Button":"Hitbox"`；`setVals()`；`SIZE_TXT.text`
（第 5 轮「按钮 y 循环」已恢复：在 `layoutAll()` 里用局部变量 `aim/atx` 取 `ACT_IMG[i]/ACT_TXT[i]` 再设 y（`actY = OY+foldY+(expY-foldY)*FL`，文字 +11），避免 hscript 直接对数组元素字段赋值报 `Invalid access to field y`）

### 5.6 输入逻辑（`update`）
1. 推进 tween（FL/DIR/CATK/HH，`dz=elapsed/0.2`；PSCALE 0.12s；SCRANIM 0.3s）
2. `layoutAll(); setScrText();`
3. 按下开始（`pressed && !PREVP`）：
   - 标题栏（`my∈[PY+60,PY+104] && mx∈[PX,PX+460]`）→ `DRAGC=true`（拖动候选，移动>4px 才真正拖动）
   - 否则 `SLIDE = hitSlider(mx,my)`；若 ≤0 → `hid=hitBtn(mx,my)`，非空则 `PRESSID=hid; PSCS=PSCALE; PSCT=0.85; PSCP=0`
4. 拖动：`shiftAll` 平移全部并更新 `PX/PY/OX/OY` + `layoutAll()`
5. 滑条拖动（锁定）：`SLIDE>0` 时按 `mx` 设 IDLE/PRESSED 值（0..100，x 相对 OX+130 / 120）
6. `justReleased`：
   - 恢复按压缩放（PSCALE→1）
   - 拖动结束直接 return
   - 热角 → `FlxG.resetState()`
   - 折叠 `(OX+290..326, OY+6..42)` → `FOLDED=!FOLDED; syncAnim()`
   - 类别左 `(OX+8..50, OY+46..88)` / 右 `(OX+286..328,...)` → `CAT=1-CAT; syncAnim()`
   - 动作按钮（坐标用当前 ay）→ RESET=`doReset()`
   - 预设三格（**任何折叠状态都可点**，只要 CAT==1）→ `SEL=i; SEG_ON.x=segX; syncAnim()`
   - 若 CAT==1 且 FL>0.5：SIZE ±（`OY+178-drop..212-drop`）、SCREEN 条（`OY+282-drop..316-drop`）→ SCREMODE 循环 + 设置字符动画（`SCROLDTXT=SCRFULL; SCROLDLEN=SCRFULL.length; SCRMODE=(SCRMODE+1)%3; SCRFULL="SCREEN: "+SCRNAMES[SCRMODE]; SCRANIM=0`）
7. `PREVP = pressed`

---

## 6. 交互行为（目标）

- 类别 `‹ ›` 切换 Button↔Hitbox（高度动画）
- 预设点击（展开或折叠都可）：切 Free 时方向键淡入且下方内容下移 44px、高度 344→384 动画；切非 Free 反向
- SIZE −/+ 每次 ±5%，范围 50..200，更新文本
- IDLE/PRESSED 滑条按住拖动（锁定到松手），填充与数字实时更新
- SCREEN 条点击循环三模式 + 逐字符切换动画
- 折叠按钮：Button 折叠后只显示 类别行 + 预设三格（可点） + 三按钮；Hitbox 折叠后显示 类别行 + 三按钮；标题栏可拖动整个面板
- 所有按钮点下有缩小动画、松开放大回弹（PSCALE，0.12s ease-out）
- 高度变化（类别切换、预设切 Free、折叠/展开）都有动画（HH + clipRect 裁剪）
- 动作按钮下边缘距面板内容底恒 16px

---

## 7. 动画系统

### 7.1 时长与曲线
- 状态类 tween：**0.2s**（用户指定），ease-out **指数**（`eo(t)=1-2^(-10t)`，非常"先快后慢"）
- 按压缩放：0.12s 同曲线（1 ↔ 0.85）
- SCREEN 字符动画：0.3s 线性两段
- 中途反向：每次 `syncAnim()` 从**当前值**重新出发（起点=当前值，进度清 0），不跳变

### 7.2 为什么用 clipRect（重要坑）
早期用 `scale.y` 压面板素材：因为 PNG 上下 60px 阴影边距也被一起缩，可见上边缘在动画中会往上跑、切素材时又被纠正（用户多次反馈"上边缘总是往上跳"）。
现在：素材 `scale` 固定 0.5、`origin/offset=0`，只设 `PANEL.clipRect.height`（物理像素 `(HH+120)*2`），顶部像素不动；`HH` 达到素材全高时 `clipRect=null`。`FlxRect` 在 hscript 里用：
```
CLIP = Type.createInstance(Type.resolveClass("flixel.math.FlxRect"), [0.0, 0.0, 920.0, 1008.0]);
```
（不能直接 `new FlxRect`，变量表里没有；若 `Type.resolveClass` 失败 CLIP 为 null，则无裁剪）

### 7.3 素材选择规则（`layoutAll`）
- 目标素材 = 目标状态（fold/hitbox/open），若其物理高 < needH（动画增长中），用 `PSRC`（上一次稳定素材）
- 只有窄区间出现（从矮到高增长中途），结束时 needH==目标素材高 → 完整显示
- 动画中途 PSRC 在 `syncAnim()` 的 HH 目标变化时更新为 `PANELNAME`

### 7.4 按压缩放（按钮）
- `hitBtn` 返回 id：fold / catL / catR / save / reset / exit / seg0..2 / dir0..3 / sizeM / sizeP / screen
- `regBtn(id, sp)` 在创建时登记各按钮的 sprite 与其基准 scale（`BTN_SX/BTN_SY`）
- press start 时 `PRESSID=id` 并 tween PSCALE→0.85；release 时→1.0；PSCALE 到位后清 PRESSID 并复位
- 目前这些按钮可缩放：fold、类别左右、动作按钮（图+文字）、预设文字、方向键、SIZE 加减、SCREEN 文字（滑条/标题不缩放）

### 7.5 SCREEN 逐字符文本动画（`SCRANIM` 0..1，0.3s）
- 0 ≤ t < 0.45：旧文本取前缀 `SCROLDTXT.substr(0, oldLen*(1-t/0.45))`（逐字符从右删掉）
- 0.45 ≤ t ≤ 1：新文本取前缀 `SCRFULL.substr(0, newLen*(t-0.45)/0.55)`（从左逐字符展开）
- t≥1：显示完整 `SCRFULL`
- 文本居中（FlxText align center）所以视觉上文字向中间收/放；未做逐字符的 scaleX 压缩
- **HTML 原型**：`preview-textanim.html`（=/sdcard/DSHBox/ui-preview/textanim.html）用 per-char `<span>` + `transform:scaleX(0)` + 逐字符 delay 实现「旧字符逐个缩到左边消失 → 新字符从左逐个展开」，总时长约 0.09s×字符数 + 延迟；点击 `NEXT SCREEN MODE` 循环三模式。用户原话要求"先在网站上做一下，然后再尝试仿在这上面"

---

## 8. 操作/复现步骤（改 UI 的标准流程）

1. 改 `/storage/emulated/0/.CodenameEngine/mods/UI-Preview/data/states/uiPreview.hx`
2. `node /tmp/vs2.js swipe 60 960 62 960 150`（左下角热角 swipe → resetState 重载脚本；`/tmp/vs.js` 同用）
3. `sleep 1.5; node /tmp/vs.js see` → 读 `/sdcard/vscreen.jpg`（read_image）
4. 点某个控件：显示坐标 = 逻辑坐标 × 1.4；`node /tmp/vs.js swipe <x> <y> <x+2> <y> 150`（每次自动 see→动作，处理 STALE_FRAME 重试）
5. 若黑屏：等 2–3 秒再 see；若 package 为空：`vscreen launch` 后等 6–10 秒
6. 若出现 HSCRIPT ERROR 弹窗：读错误行号 → 改脚本 → 点 Ok（896,555）→ 若不能恢复，需要重启游戏进程（当前 adb 不可用，只能请用户手动或重新连接 adb）

参考命令：
```bash
# 状态 / 抓屏
curl -s -H @/root/.dsh/.bridge_headers "http://127.0.0.1:3091/app/vscreen/status" | head -c 400
node /tmp/vs.js see
# 工具脚本内容
cat /tmp/vs.js
```

---

## 9. 已验证的坑（踩坑记录汇总）

1. hscript **没有 try/catch**（Unexpected token: ")"）；`Sys` 的静态方法（`Sys.exists/Sys.stat`）在脚本里调用报 **Null Function Pointer** → 不能用文件 mtime 做自动热刷新
2. 热刷新只能用 `FlxG.resetState()`（ModState 会重新读取脚本）；不要重启软件；脚本热角在 update 的 justReleased 分支
3. **vscreen 的 tap 太快**，`FlxG.mouse.justPressed` 抓不到 → 用短距 swipe（ms≥150）；脚本用 `justReleased` 判断点击
4. `FlxG.mouse.x/y` 是**游戏逻辑坐标**（1280×720）；发给桥的坐标是显示坐标（1792×1008），×1.4 换算
5. vScreen `tap/swipe` 需要最新 `frameSeq`（来自同一 see）；否则 STALE_FRAME（未执行，可重试）
6. **面板素材用 `scale.y` 做高度动画会导致「上边缘跳」**（阴影边距也被缩放）→ 改用 `clipRect` 裁剪底部 + `origin/offset=0`
7. 改 `scale` 前不要手动改 `origin`（FlxSprite 渲染会整体位移）；统一 scale 后 updateHitbox 或手动 origin(0,0)+offset(0,0)
8. `updateHitbox()` 会按中心重算 → 动画中不要每帧调（除非用标准做法）
9. `FlxSprite.scale` 默认围绕中心 → 设置 scale 后 `updateHitbox()` 或手动 origin
10. `FlxTypedGroup` 没有 x/y/setPosition → 逐个成员设置
11. hscript 中 **函数参数个数必须匹配**（调用 6 个参数、定义 7 个 → "Invalid number of parameters. Got 6, required 7"）
12. hscript 对数组元素字段访问报 `Invalid access to field y` 时（本轮第 5 轮遇到），改成先取局部变量或检查数组是否真的被填充；旧错误实例残留会导致后续错误（SCR_TXT null）
13. 元素创建顺序决定 z-order：分隔线要在 seg_on 下面（先 add 线再 add 高亮）
14. 折叠后内容必须 alpha 淡出并 `visible=false`（否则残留命中/重叠）
15. 动画中途反向：记录 start/current，重置进度，不能直接跳到目标
16. 按钮下边缘恒定 = 内容高 - 16 - 38；各状态内容高不同（384/340/252/190/144）
17. 面板 PNG 都是 2x → 显示 scale 0.5；内容区边距 60 逻辑（阴影）
18. 设备上虚拟屏常失效：package 为空/黑屏 → `vscreen launch` 重新带回，等待 6-10s
19. `bar.png`、`seg_on.png` 一度只在设备 mod 里，仓库缺 → 已同步
20. 纯文本（FlxText）抗锯齿用 `antialiasing = true`；**文字不能烘焙进 PNG**
21. 用户偏好：改完脚本不要"重启软件"；一切在虚拟屏操作；改脚本 → 热刷新 → 截图迭代；清单记为 UI_TODO.md

---

## 10. 历史版本沿革（git）

- `cc9259a` 类别切换行（‹ Hitbox/Button ›）+ 三段预设 + 实施清单 md
- `cdc5f31` 面板重渲染（384 高，右下阴影）+ foldTxt 定位 + 方向键下移 + 折叠隐藏预设
- `68741dc` 折叠态也显示预设三段（三按钮下移 188 高）+ 文本居中
- `35d3120` Hitbox 类别独立矮面板（252 高）+ 滑条 94/122 STYLE150 三按钮 200
- `2723c6c` 改回统一面板（panel_open）：Hitbox/Button 同一张图 → 之后第 4 轮又重新用 panel_hitbox 做紧凑（当前脚本按状态选素材：open/hitbox/fold）
- 未提交改动（工作区）：`UI_TODO.md`、`assets/images/mobile/ui/panel_fold.png`（当前 920×620）、新增 `bar.png`、`seg_on.png`、`preview-textanim.html`

### 第 4 轮（已验证）：紧凑 + 顶部固定 + 选中框遮挡修复
- 预设选中框中间格左边缘被 1px 分隔线盖住 → 创建顺序改为 bar → 分隔线 → seg_on → 文字
- 紧凑：Button 展开 panel_open(384)、Hitbox 展开 panel_hitbox(252)、折叠 panel_fold(144，后来改 190)、按钮 y 330/198/90（当时）
- 顶部固定：clipRect 裁底（当时用 scale 0.5，origin/offset 0）；Button clip 1008→528、Hitbox 744→528 物理
- 动画 0.1s ease-out；折叠隐藏内容

### 第 5 轮（已验证，2026-12-17 接手）
需求：整体更精细；按钮按压缩放动画；折叠态也显示预设三格；非 Free 模式不显示方向键；所有高度变化有流畅动画；0.2s 更极端的先快后慢；SCREEN 三模式（WINDOW/FULLSCREEN/16:9）+ 逐字符文本切换动画；先在网站做出原型再仿到游戏。
已做并验证：
- HTML 字符动画原型 `preview-textanim.html`
- 重写 `uiPreview.hx`（578 行）：4 组 tween（FL/DIR/CATK/HH）+ ease-out 指数 0.2s；按压缩放（PSCALE）；方向键仅 Free；折叠态显示预设；高度状态表；clipRect 顶边固定；SCREEN 三模式 + 逐字符文本动画
- 重新渲染 `panel_fold.png` 为 920×620（内容 190）
- 接手修复：`layoutAll()` 恢复动作按钮 y（局部变量 `aim/atx` 取 `ACT_IMG[i]/ACT_TXT[i]` 再设 y，避免 hscript 数组字段赋值报错）—— 此前折叠后按钮漂在面板外/不跟高度
- 接手时游戏已能正常启动（无 HSCRIPT ERROR 弹窗）；新建虚拟屏 Core `8e342d8c-101f-44c6-84ed-a57b934ffdcc`（displayId 7）
- 虚拟屏逐项验证（截图确认）：
  - 初始 Button / Pad Left：无方向键、内容高 340、按钮在底部 16px
  - 点 Free：方向键淡入、高度→384、下方内容与按钮下移
  - 切 Hitbox：高 252，滑条 94/122、STYLE 条、按钮 y=198
  - 折叠：Button 高 190 保留预设三段、Hitbox 高 144 只留类别行，按钮 y=136/90；展开恢复
  - SCREEN：WINDOW→FULLSCREEN→16:9 循环；逐字符动画中间态（临时把 0.3s 放慢到 3s 后截到旧串删字 `SCRE`、新串展开 `SC`，已还原 0.3s）
  - SIZE + →105%；IDLE 滑条拖动 70→81；RESET 恢复 100/70/35/Pad Left/WINDOW；标题栏拖动可移动面板
- 未单独验证：按压缩放（0.85↔1.0）与 0.2s 状态动画的中间帧（代码路径已确认，终态正确）；见 §11

---

## 11. 后续待办

### 立即（第 5 轮收尾，2026-12-17 接手已完成大半）
- [x] 重载/重启游戏 → 确认第 5 轮脚本无脚本错误（虚拟屏重建后启动正常）
- [x] `layoutAll()` 按钮 y 恢复（局部变量写法）
- [x] 虚拟屏验证：初始非 Free、Free、折叠、Hitbox、类别切换终态、SCREEN 三模式 + 逐字符动画、拖动、滑条、SIZE、RESET
- [ ] 按压缩放（0.85↔1.0）与 0.2s 状态动画中间帧的视觉确认（代码路径已确认，终态正确）
- [ ] 确认 SCREEN 三模式的中文名/英文显示名（当前 WINDOW/FULLSCREEN/16:9）
- [ ] 若 `Type.createInstance(FlxRect)` 在某些设备失效 → 用替代裁剪方案

### 稍后（用户早前要求，尚未验证/尚未做）
- [x] 把定稿的 UI/交互/动画移植回 Haxe：`MobileControlSelectSubState.hx`（2026-12-17 按 uiPreview.hx 重写现代 UI；legacy UI 保留）
- [ ] 编译验证（本机无 Android NDK/SDK，拟在 GitHub Actions 或装齐环境后跑 `lime build android`）
- [ ] 编译 APK（GitHub Actions），装机验证（`tools.adb_install`）
- [ ] 真正接入游戏：按钮可在游戏窗口外/黑边渲染（OpenFL MobileTouchOverlay）、Hitbox 三种屏幕尺寸模式、hitbox style 切换等
- [ ] HTML 原型的逐字符动画效果评审（用户在网页上看）

---

## 12. 附：HTML 原型 `preview-textanim.html` 说明
- 页面：黑底、312×34 圆角条、文本居中
- 按钮 NEXT SCREEN MODE 循环 `SCREEN: WINDOW` → `SCREEN: FULLSCREEN` → `SCREEN: 16:9`
- 每个字符一个 `<span>`，旧串字符逐个（delay 40ms）`scaleX(0) translateX(-6px)` 向左压缩消失（0.09s ease-out），全部消失后新串字符从左逐个（delay 40ms）展开
- 游戏内等价实现：`SCRANIM` 0..1 两段 substring（0.45 前删旧前缀、之后展开新前缀），0.3s；
- 若想要更接近网页的逐字符压缩（scaleX），可在 FlxText 上用多个文本对象或字幕裁剪实现（未做）

---

*文档整理完毕。若需扩写某节（如逐行解释 `uiPreview.hx`），可继续补充。*

---

## 13. Haxe 正式版移植记录（2026-12-17 接手）

文件：`source/mobile/funkin/backend/system/MobileControlSelectSubState.hx`（现代 UI 分支；`MODERN_UI=false` 的 legacy UI 原样保留）。

### 13.1 与预览脚本的对应
- 字段名、坐标表、状态高度表、tween（FL/DIR/CATK/HH）、按压反馈（pressId/psScale）、字符动画（SCRANIM）、clipRect 顶部固定裁剪 → 与 `uiPreview.hx` 一致。
- 元素创建顺序/坐标/尺寸完全照 §5.2 与脚本 `create()`；素材 `panel_open/panel_hitbox/panel_fold/bar/seg_on/track/fill*/btn_*` 走 `Paths.getPath('images/mobile/ui/...')`。
- 面板初始位置居中：`panelX=(FlxG.width-460)/2`、`panelY=(FlxG.height-504)/2`；标题栏拖动阈值 4px。
- 输入用 `TouchUtil`（pressed/justReleased + touch 坐标），不复用预览脚本的 `FlxG.mouse` 热角（热角仅用于预览热刷新）。

### 13.2 与预览的差异（正式版需要接真实数据）
- CAT/SEL 由 `options[curOption]` 推导：Button 类别 = Pad-Left/Pad-Right/Pad-Custom，Hitbox 类别 = Hitbox；切类别记住上次 Button 预设。
- SIZE 走 `changeSize()`（预设改全部按钮、Free 改选中按钮；范围由 30–200% 收窄为 50–200% 与预览一致）；按钮尺寸因子作为显示百分比。
- IDLE/PRESSED 滑条直接改 `Options.hitboxAlphaIdle/Pressed` 并 `applyCurrentAlpha()`。
- SCREEN 循环显示顺序为预览的 WINDOW → FULLSCREEN → 16:9，映射到真实 `MobileData.screenMode`（0 → 2 → 1）。
- STYLE 条在 Hitbox 类别可点击循环 `Options.hitboxType`（white → gradient → noGradient → hidden），文本随之更新；预览里仅显示。
- 方向键（Free）点击调用 `nudge()` 微调选中按钮；预览里仅按压缩放。
- RESET（`doReset()`）：SIZE 100%、alpha 70/35、SCREEN WINDOW、Button 类别回到 Pad-Left、按钮布局恢复模板；保留当前类别（预览中 CAT 不变）。
- SAVE/EXIT 仍走 `exitAndSave()`；点按钮选中/拖动/点空白取消沿用原 `handleButtonEditing()`（仅 Free 模式）。
- 背景：现代 UI 为纯黑（`bgTint`），不再画旧网格动画；legacy 保留原网格。

### 13.3 验证状态
- 静态核对：无重复字段/函数、无旧现代字段残留引用、括号平衡。
- 未完成：Haxe 编译（本机仅容器环境，需安装 Haxe 4.3.7 arm64 + 全部 cne 库；正在尝试）与虚拟机/装机验证——待编译通过后补。

---

## 14. 面板下边缘留白修复（2026-12-17）

### 14.1 根因（为什么之前下边缘空这么大）
- panel_open.png 的本体高是 384 逻辑（为 Free 展开准备），而 Button 非 Free（Pad Left/Right）的内容高是 340（targetH()）。
- 旧实现只把素材底部裁掉/保留阴影（clipRect + PSRC），面板本体高度无法缩短：非 Free 时按钮按 340 上移 44，但本体底边仍在 384 → 按钮底到面板本体底 = 16 + 44 = 60 逻辑 px（截图实测与计算一致）。不是设计留白，是素材高度与状态高度表不匹配；同理 Hitbox 折叠（内容 144 vs fold 本体 190）也有 46 逻辑多余留白。

### 14.2 方案：面板改三段九宫格（中段随 HH 拉伸）
- 由 panel_open.png 切出三张素材（物理像素，宽均 920）：panel_top.png 920×184（顶阴影 120 + 本体顶圆角/直边 64）→ 显示 460×92；panel_mid.png 920×640（纯色中段 + 左右描边/阴影）→ 按需竖直拉伸；panel_bot.png 920×184（本体底圆角 64 + 底部阴影 120）→ 显示 460×92
- layoutAll()：midH = HH - 64（逻辑），mid.scale.y = midH / 640；top.y = PY，mid.y = PY + 92，bot.y = PY + 92 + midH。总可见高 = HH + 120，顶边固定、底边随 HH 连续移动，圆角/阴影始终保留。
- 不再按状态选 panel_open/panel_hitbox/panel_fold、不再用 clipRect/PSRC（这两者只裁阴影，裁不到本体）；面板本体高 = 内容高 HH，动作按钮底边始终距本体底 16。
- 正式版 Haxe 移植需同步此方案（当前移植初稿仍是旧素材选择，待更新并编译验证）。

### 14.3 虚拟屏验证（2026-12-17）
- Button/Pad Left 展开：本体 340，按钮底距本体底 16（修复前 60）
- Free 展开：384，方向键出现、内容下移；放大截图检查三段拼接处无接缝
- Hitbox 展开 252；Hitbox 折叠 144（修复前本体 190 留白 62）；Button 折叠 190
- 放慢动画抓中间帧因热刷新缓存未截到，未单独验证（公式为连续拉伸，终态与公式一致）
- 预览脚本（仓库与设备 mod 一致）：uiPreview.hx 557 行；新素材已同步 assets/images/mobile/ui/ 与设备 mod images/mobile/ui/

---

## 15. SCREEN / SIZE 新动画（2026-12-17，覆盖 §7.5 逐字符方案）

### 15.1 SCREEN 模式切换（SCRANIM，0.22s）
- 旧文本 SCR_OLD（新增文本）：前 45% 向左滑出 26px 并淡出（alpha 1→0）。
- 新文本 SCR_TXT：直接置为新串，用 FlxText.clipRect 从左向右快速揭示（w = (textWidth+6)·t^0.55），起始 18% 闪白一下再回青色。
- 前沿青色半圆光点 SCR_DOT（fill_l 素材放大到 12×14 逻辑，左半圆头）：跟随揭示右边缘从左扫到右，后 30% 淡出。
- 不再逐字符删旧/展开；动画结束清 clipRect / 恢复青色 / 隐藏旧文本和光点。

### 15.2 SIZE 数值缩放（SIZP，0.18s）
- 点击 ± 时记 SIZEFROM=旧值、SIZEV=新值、SIZP=0；数字在动画中滚动（round(lerp(from,to,ease-out-cubic))）。
- 数字文本用 clipRect 从左快速揭示（t^0.55，起步极快），起源是青色半圆光点 SIZE_DOT（fill_l 12×14）扫过；起始闪白，后 30% 光点淡出。
- 结束恢复 clipRect=null、原色、隐藏光点；RESET 同时重置 SIZEV/SIZEFROM/SIZP。
- 实现要点：FlxText.clipRect 与 textWidth 在 hscript 中可用（放慢倍率抓中间帧确认：数字被裁到左端、光点显示）。

### 15.3 验证
- 虚拟屏终态：SCREEN WINDOW→FULLSCREEN→16:9 正确；SIZE 100%→105% 正确，无脚本报错。
- 中间帧：临时把时长改为 /22（SCREEN）与 /18（SIZE）后抓帧，确认揭示+光点生效；已恢复 0.22/0.18 并热刷新，仓库与设备脚本一致。
- 正式版 Haxe 的 SCREEN/SIZE 动画仍需同步本节（当前正式版初稿还是旧逐字符/无 SIZE 动画）。

---

## 16. 动画简化：SCREEN 逐字符淡出淡入 + SIZE 长按连发（覆盖 §15）

### 16.1 SCREEN 模式切换（可打断）
- 去掉揭示/半圆光点/闪白/旧文本滑出。
- 旧串：字符从左到右逐个向上移 10px 并淡出（每字符延迟 8ms，时长 90ms）；随后新串字符从左到右逐个从下方 10px 上浮并淡入。
- 固定 24 个字符 FlxText 复用，触发时只重置计时器并重新 layout，不新建对象；动画中再点即从当前目标串重新开始（打断安全，不累积状态）。
- 字符等宽 11px 居中（SCR_CHW）；每帧只改 y/alpha（x 由 layoutScr 一次性设置，面板拖动走 shiftAll）。
- 静态显示由 updateScr 每帧维持 alpha=FL*CATK、y 跟随 drop。

### 16.2 SIZE 长按连发（无动画）
- 去掉数字滚动与揭示动画，SIZE_TXT 直接显示 SIZEV%。
- 按下 sizeM/sizeP 立即 -5/+5；按住 0.3s 后开始连发，间隔 0.12s 起每次 ×0.82 递减、最低 0.045s；松开停止（HOLD_BTN 清零）；clamp 50..200。
- 释放分支不再改 SIZE。

### 16.3 hscript 踩坑记录
- Array 索引赋值 a[i]=v 不可靠（SCR_RX 写入后读回无效），改存到对象自身属性。
- 单字符 FlxText 的 textWidth 在 hscript 读到 null/0（f40 tnull w40），不能用于测宽；改固定等宽步长。
- 每帧访问不存在的属性会抛错导致整帧 update 中断（黑屏），调试文本已全部移除。

### 16.4 验证
- 初始/SCREEN 切换终态（WINDOW→FULLSCREEN）完整居中；连续快速两次点击可打断并落到 WINDOW，无残留无报错。
- 长按 SIZE+ 1.2s 到 200% 上限；短按 +5 正常。
- 设备脚本与仓库一致（热刷新加载）。

---

## 17. SCREEN 最终简化：直接切换 + 缩放脉冲 + 快速透明度（覆盖 §15 §16.1）
- 移除逐字符对象与逐字符动画，恢复单一 SCR_TXT 文本。
- 点击 SCREEN：立即改文本与 SCRFULL；SCRP=0 触发 0.16s 动画：scale = 1 + 0.10*sin(pi*t)（缩放脉冲）；alpha = (0.15 + 0.85*min(1, t/0.55))*actB（约 0.09s 内快速回到 1）。
- origin 设为 (156, 8)（文本条中心），缩放不偏移；动画结束 scale=1。
- 打断/连点：每次点击直接改文本并重设 SCRP=0，无对象累积。
- SIZE 保持 §16.2：无动画，按下 ±5，长按 0.3s 后连发加速（0.12s 起 ×0.82，最低 0.045s）。
- 验证：初始 WINDOW；点击→FULLSCREEN；0.08s 连点两次→WINDOW 完整居中；长按 1s 到 170%（到 200 上限）。

---

## 18. Hitbox 类别共用 SCREEN 条（2026-12-17，最终状态，已验证）
- SCREEN 条（bar + 文本）从 Button 元素组（G_BTNREST / btnRest）独立出来，不再随 Button 类别隐藏：Button 类别位置 `OY+282-drop`，Hitbox 类别固定在 `OY+244`；`alpha=FL`，折叠（FL<0.001）时隐藏。
- Hitbox 展开内容高由 252 改为 **294**，为动作按钮下方的 SCREEN 条留出空间；Button 各状态高度不变（340 / Free 384 / 折叠 190；Hitbox 折叠 144）。
- 点击判定：hitBtn 与松开分支按类别取命中区（Button `282-drop..316-drop`，Hitbox `244..278`）；Hitbox 下同样循环 WINDOW→FULLSCREEN→16:9 并写回 `MobileData.screenMode`。
- SCREEN 条按压缩放不登记 regBtn（仅用自身的 0.16s 缩放脉冲/透明度动画）。

### 18.1 虚拟屏验证（displayId 3 / 1792×1008，2026-12-17）
- Button(Pad Left) → 点类别右箭头 → Hitbox：IDLE/PRESSED ALPHA、STYLE: WHITE、动作按钮，SCREEN: WINDOW 出现在动作按钮下方。
- 点 Hitbox 的 SCREEN 条：文本 → FULLSCREEN，无报错。
- 点折叠：面板收到 Hitbox 折叠高度（144），SCREEN 条隐藏；再展开 → 点箭头切回 Button：SCREEN 条回到滑条与动作按钮之间，仍显示 FULLSCREEN。
- 结论：交接文档 §9 的未验证项通过。预览脚本（仓库 = 设备 mod）无后续未提交改动。

---

## 19. 正式版 Haxe 同步（2026-12-17，待 CI 编译）

文件 `source/mobile/funkin/backend/system/MobileControlSelectSubState.hx`；legacy（MODERN_UI=false）路径未改。

- 面板：删除 panelImg/PANELNAME/PSRC/CLIP 与整图+clipRect；改为 panelTop/Mid/Bot 三张，layoutAll 中顶/底固定 92，中段 scale.y=(HH-64)/640。
- SCREEN：删除 SCROLDTXT/SCROLDLEN/SCRANIM/setScrText；scrBar + 单 FlxText（origin 156,8）脱离 btnRest；位置按 CAT（Button `OY+282-drop` / Hitbox `OY+244`），alpha=FL、折叠隐藏；点击立即切文本，SCRP 0.16s 缩放脉冲 + alpha 0.15→1；hitBtn / 松开分支两类别都能命中（命中区同预览）。
- HH：Hitbox 展开 294（原 252），其余不变（340 / Free 384 / 折叠 190、144）。
- SIZE：删除“松开才 changeSize”的旧逻辑；改为按下立即 ±5，长按 0.30s 后连发（0.12s 起步 ×0.82，下限 0.045s）；changeSize 新增 silent 参数（连发不重复播声音，首按仍播放）；SIZE 文本 y 随 drop 由 btnRest 处理。
- 选中取消判定：overlapsUI(panelImg) → isOnPanel() 几何判定（panelX..+460 / panelY..+HH+120）；legacy 返回 false，保持旧行为。
- 其他：RESET 时 SCRP=1、文本恢复、holdBtn 清零；SCRANIM 相关字段全部移除。

状态：代码已同步并本地提交；**未编译**（按约定不用本地 Haxe，等 GitHub Actions；push 需用户同意），未真机验证。手测清单见 §8.8。

---

## 20. 平滑过渡 / 面板底边精确对齐 / Hitbox 顺序调整（2026-12-17，第二轮）

- 过渡时长 0.2s → **0.25s**，状态缓动由指数 ease-out 改为**三次 ease-out**（`easeS`）；按压反馈仍 0.12s 指数 ease-out。
- 消除类别切换时的瞬跳：动作按钮与 SCREEN 条的位置改为在 Button / Hitbox 两套布局间按 CATK 插值（CATK 同时驱动类别内容淡入淡出）。
- 面板高度不再单独补间：`HH` 每帧由 FL / DIR / CATK 推导（含 DIR 的 drop），下边缘恒为动作按钮底 + 16px、上边缘固定不动，任意一帧都不会滞后或超调（逐像素一致）；折叠、Free、Button↔Hitbox 任意组合都成立。
- Hitbox 新布局：IDLE 94 / PRESSED 122 / **SCREEN 156–190** / **STYLE 198–232** / 动作按钮 240–278；展开 HH 294、折叠 144。Button 不变（折叠 190；展开 340 / Free 384），SCREEN 仍在 282-drop。
- 命中区同步：SCREEN 用 `screenTop()`、动作按钮用 `actionY()`，Hitbox STYLE 点击区 198–232；SIZE 不变。
- 虚拟屏验证：Button→Hitbox（SCREEN 在 STYLE 上方）✓；Hitbox 点 SCREEN → FULLSCREEN ✓；折叠/展开 ✓；Free → Hitbox ✓；折叠态切 Button ✓；慢放 10 倍抓中间帧：面板连续收缩、两套内容交叉淡入淡出、无瞬跳（底部间距公式恒为 16px）。
- 正式版 Haxe 已同步（easeS/actionY/screenTop、派生 HH、Hitbox 新布局与命中区）；待 CI 编译。
