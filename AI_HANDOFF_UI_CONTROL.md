# AI 交接文档：Codename Engine 移动端「控制选择 UI」改造与移植

> 更新时间：2026-12-17（第二轮）。当前进度：**预览改为 0.25s 三次 ease-out，动作按钮/SCREEN 条随 CATK 平滑过渡；面板上边缘固定、下边缘由内容实时推导（恒 = 按钮底 + 16px，无独立 HH 补间）；Hitbox 的 SCREEN 条移到 STYLE 上方（156..190）。虚拟屏验证通过并提交。正式版 Haxe 已同步，已 push 触发 CI（run 50268837289，编译中）。**
> 用户要求的所有“动画设计”以预览脚本为准，正式版按 1:1 移植。

---

## 1. 仓库与关键文件

项目根：/root/Documents/deepseek-harness/default-workspace/CodenameEngine-Mobile-Dev

| 文件 | 作用 |
|---|---|
| uiPreview.hx（约 577 行） | 预览原型（hscript，ModState 脚本状态；全局变量/函数，无 class） |
| source/mobile/funkin/backend/system/MobileControlSelectSubState.hx（约 1514 行） | 正式版 Haxe 实现（现代 UI 初稿；三段面板、新 SCREEN/SIZE 都还没同步） |
| UI_DESIGN_DOC.md | 设计文档；§14 面板留白修复、§15–§17 动画迭代、§11 有未完成验证项 |
| UI_TODO.md | 待办清单 |
| assets/images/mobile/ui/ | 素材：panel_top.png(920×184)、panel_mid.png(920×640)、panel_bot.png(920×184)、fill_l/fill_r/fill_m、btn_strip(68×68 帧)、bar、seg_on、track 等 |
| .github/workflows/android.yml | CI：Haxe 4.3.7，lime build android -ONLY_ARM64 -final -DCOMPILE_EXPERIMENTAL |
| AI_HANDOFF_UI_CONTROL.md | 本文件 |

设备 Mod 位置（预览运行处，需与仓库同步）：
/storage/emulated/0/.CodenameEngine/mods/UI-Preview/data/states/uiPreview.hx
/storage/emulated/0/.CodenameEngine/mods/UI-Preview/images/mobile/ui/

### 1.1 源码地图（正式版与依赖）

主改文件：
- source/mobile/funkin/backend/system/MobileControlSelectSubState.hx（唯一要改的主文件）。
  结构：MODERN_UI 静态开关（51 行；true=现代扁平 UI，false=legacy 旧彩色网格 UI，旧代码保留可回退）；buildModernUI()、updateModern(elapsed)、makeSlider/updSlider、layoutAll()、doReset()、cycleScreenMode/cycleHitboxStyle/switchCategory/selectPreset、handleButtonEditing()（约 1209 行，按钮本体拖拽/缩放/编辑，沿用）；legacy 组件 bg/leftArrow/rightArrow/itemText/reset 等勿删。
  当前仍未同步今天的要求：panelImg/PANELNAME 整图+clipRect（旧面板方案）、SCRANIM/SCROLDTXT/SCROLDLEN 逐字符旧 SCREEN 动画、SIZE 无长按连发、HH Hitbox 还是 252、SCREEN 条仍在 G_BTNREST 内（Hitbox 不可用）。

关联类（读代码时用）：
- source/mobile/objects/MobileControls.hx —— 触控控件集合 FlxTypedSpriteGroup<MobileInputManager>，持有按钮/hitbox/触控状态。
- source/mobile/objects/Hitbox.hx —— Hitbox 对象（IMobileControls，热区）。
- source/mobile/objects/TouchPad.hx —— 方向 Pad（D-Pad，布局/方向）。
- source/mobile/objects/TouchButton.hx —— 触控按钮对象（位置/图形/颜色/大小/透明度等按钮编辑目标的字段）。
- source/mobile/objects/IMobileControls.hx、source/mobile/import.hx —— 接口与全局 import。
- source/mobile/funkin/backend/system/input/MobileInputManager.hx、MobileInputID.hx —— 输入管理与输入 ID。
- source/mobile/funkin/backend/system/MobileUIStyle.hx —— 圆角矩形等扁平风 BitmapData 生成工具（旧现代 UI 可能用）。
- source/mobile/funkin/backend/system/MobileTouchOverlay.hx —— 触控覆盖层。
- source/mobile/funkin/backend/utils/MobileData.hx —— 存档：save.data.mobileScreenMode / mobileControlsMode / buttons 等；screenMode 枚举 0=WINDOW 2=FULLSCREEN 1=16:9；mode 枚举 0=Pad-Right 1=Pad-Left 2=Pad-Custom 3=Hitbox（options = ['Pad-Right','Pad-Left','Pad-Custom','Hitbox']）；designToScreenX/Y、screenToDesignX/Y 坐标换算（保存用设计坐标）。
- source/mobile/funkin/backend/utils/StorageUtil.hx、TouchUtil.hx、CodenameJNI.hx、CopyState.hx —— 存档/触控/平台工具。
- source/funkin/backend/MusicBeatState.hx、MusicBeatSubstate.hx —— addMobileControls()/removeMobileControls()。
- source/funkin/game/PlayState.hx:987 —— addMobileControls() 使用处。
- source/funkin/options/OptionsMenu.hx:69、:137；source/funkin/options/categories/MobileOptions.hx:37 —— 打开本 SubState 的入口。

移植映射（别踩）：
- 预览 SEL 0=Pad Left / 1=Pad Right / 2=Free ↔ 正式版 options 顺序 ['Pad-Right','Pad-Left','Pad-Custom','Hitbox']（syncOption 在 391–394 行；SelectPreset/switchCategory 处）。
- 正式版 SCREEN 显示顺序 [WINDOW, FULLSCREEN, 16:9] 对应 SCREEN_ORDER = [0,2,1] 映射到 MobileData.screenMode。
- 坐标：预览用 1280×720 逻辑坐标（显示×1.4）；正式版用 MobileData.designToScreenX/Y 换算，保存时用 screenToDesignX/Y。

### 1.2 素材（仓库 assets/images/mobile/ui/，共 51 个；设备 mod 53 个）

- 当前使用：panel_top.png(920×184)、panel_mid.png(920×640)、panel_bot.png(920×184)、btn_strip.png（68×68 帧：0 plain、1 左箭头、2 右箭头、3 减、4 加、5 折叠、6 展开、7 上、8 下、9 左、10 右）、bar.png、seg_on.png、track.png、fill_l/fill_m/fill_r.png、fillp_l/fill_m/fill_r.png、fill.png、fillp.png。
- 旧方案（保留不用）：panel_open.png、panel_hitbox.png、panel_fold.png、panel.png、body.png、titlebar.png、nine_*.png（九宫格）、btn_save/reset/exit.png、small_*.png、ic_*.png、sel.png。
- 设备素材路径：/storage/emulated/0/.CodenameEngine/mods/UI-Preview/images/mobile/ui/（53 个，含 panel_top/mid/bot）。
- 素材制作规范见根目录 MOBILE_UI_SPEC.md（2x 渲染、阴影裁剪余量、图标烘焙进按钮、sprite sheet 等）——加新图前必读。

### 1.3 预览 mod 与运行配置（设备）

- 预览脚本（改完仓库需 cp 到这里）：/storage/emulated/0/.CodenameEngine/mods/UI-Preview/data/states/uiPreview.hx
- mod 配置：/storage/emulated/0/.CodenameEngine/mods/UI-Preview/data/config/modpack.ini → [StateRedirects] TitleState="uiPreview"（启动即进预览）
- 自动加载：/storage/emulated/0/.CodenameEngine/mods/autoload.txt = UI-Preview（备份 autoload.txt.bak = VMU）
- 字体：/storage/emulated/0/.CodenameEngine/mods/UI-Preview/fonts/uniform-ultra.ttf（仓库 assets/fonts/uniform-ultra.ttf）
- 热刷新：脚本第 519 行 FlxG.resetState()，由左下角热区触发（mx < 80 && my > FlxG.height - 60）。UI_TODO 里写的“每 0.4s 轮询 mtime”已过时，当前脚本没有轮询，以本文件 §4 的热角点击为准。

### 1.4 文档与 CI

- AI_HANDOFF_UI_CONTROL.md（本文件，优先读）
- UI_DESIGN_DOC.md（完整设计与迭代记录：§1–§17）
- UI_TODO.md（历史待办/验证记录；部分已过时）
- MOBILE_UI_SPEC.md（素材/渲染经验，做新素材或改 UI 前必读）
- IMPLEMENTATION_PLAN.md（Haxe 实施清单；原目标来自 ui-preview/mode2.html，该 HTML 原型目录已不在仓库）
- .github/workflows/android.yml（CI：Haxe 4.3.7；lime build android -ONLY_ARM64 -final -DCOMPILE_EXPERIMENTAL）
- README.md / CHANGELOG.md / CONTRIBUTING.md（仓库级）

### 1.5 临时工具（容器 /tmp）

- /tmp/vs4.js（vScreen 帧抓取/滑动脚本，推荐）、/tmp/vs.js（旧，swipe 失败分支有 bug）
- /tmp/mkpanel.py、/tmp/mkfold4.py（PIL 切/生成面板素材）
- /tmp/haxe_arm、/tmp/neko（曾经本地编译的尝试，已放弃，勿依赖）

---

## 2. 用户偏好与硬约束（必须遵守）

- 用中文交流；语气简洁直接。
- 动画“好不好看”由用户本人验收；不要花精力抓中间帧刷屏（但可用放慢法自检实现是否生效）。
- **不要本地安装 Haxe 工具链做编译**（用户明确反对）；编译验证走 GitHub Actions / CI。
- **不要 force-stop / 重启应用**；预览迭代只用热刷新（脚本内的热角触发 FlxG.resetState）。
- 不 push 远端 / 不发布，除非用户明确要求。
- 设备锁屏/需要密码时：停止，请用户本人解锁，不做绕过。
- 实现风格：用户多次要求“简单做一下快一点，不要想太多”；不要过度设计。
- 所有修改先在预览脚本验证，再同步正式版 Haxe。
- 独立工作、自主判断；只有真卡住才问。

---

## 3. 设备操作与 vScreen 工具链

> **2026-12-17 当前环境更新**：本会话没有 `mcp__dsha-vscreen__*`，3091 旧脚本也不在了；实际使用的是 DSHA 3090 桥的 `/app/vscreen/*`（见 §14）。下文 vScreen MCP/3091 段落是历史记录。新辅助脚本在 `/tmp/vs.js`（若丢失，见 `/storage/emulated/0/Documents/UI_CONTROL_HANDOFF/scripts/vscreen.js`，已换成 3090 版）。

有两种调用方式（优先 MCP 工具）：
- MCP：mcp__dsha-vscreen__android_vscreen_status / create / launch / see / swipe / tap / key / tree 等（每次传 status 返回的 coreInstance）。
- HTTP 桥（自制脚本，容器内 node）：127.0.0.1:3091/app/vscreen/see?coreInstance=…、/app/vscreen/swipe?coreInstance=…&generation=…&frameSeq=…&x1=…&y1=…&x2=…&y2=…&ms=…；凭据从 /root/.dsh/.bridge_headers 读取（不要写进文档/URL/argv）。

现有临时脚本：/tmp/vs4.js（**推荐**）、/tmp/vs.js
- node /tmp/vs4.js see：抓帧，写 /tmp/vscreen.jpg 与 /sdcard/vscreen.jpg，并打印状态 JSON。
- node /tmp/vs4.js swipe x1 y1 x2 y2 ms：内部先 see 拿 frameSeq 再 swipe，最多重试 20 次，失败时打印错误。
- 查看截图：read_image /tmp/vscreen.jpg（720×405 缩略）。
- 旧 /tmp/vs.js 的 swipe 失败分支有 “o is not defined” 的 bug；vs4.js 已修。

当前状态（最近一次）：
- 包名：com.yoshman29.codenameengine
- vScreen core：d10c3ca7-7ade-4b33-9bbd-439fa262e155（displayId 10，landscape 1792×1008，logicalWidth 896×504）
- 脚本内 CORE 常量需要与当前 core 一致（vs4.js 已更新）；换 core 后要重新 sed 替换。
- **设备当前是系统锁屏（时间 04:33）**：上滑试过没解开；vScreen 会显示锁屏、swipe 返回 SCREEN_TARGET_CHANGED 或黑帧。需用户解锁。

核心重建流程（core STOPPED 时）：
1. MCP status → 若 VSCREEN_NOT_RUNNING / STOPPED：create({orientation:"landscape"}) 拿新 coreInstance（displayId 会变）。
2. 更新 /tmp/vs4.js 的 CORE 常量。
3. launch({coreInstance, package:"com.yoshman29.codenameengine"})，等 8–10 秒。
4. 若 launch 后仍运行旧脚本（内存缓存），再热刷新一次。

输入惯例：
- 点按：用同点短 swipe（150ms），例 node /tmp/vs4.js swipe 896 592 898 592 150（直接 tap 不一定被 FlxG.mouse 识别）。
- 长按：同点 swipe 长 ms（1000–1600ms）会形成按住状态，可触发长按连发。
- 坐标换算：显示坐标 = 逻辑坐标 × 1.4（逻辑 1280×720 → 显示 1792×1008）；截图 720×405 = 逻辑 × 0.5625。
- 每个动作后先 see 再决定下一步；不要凭记忆连点。

常见错误码：STALE_FRAME（只读失败，重试安全）、SCREEN_TARGET_CHANGED（app 不在前台/被锁屏盖住 → 解锁或 launch）、VSCREEN_NOT_RUNNING（重建 core）、no_frame（core 刚建/无窗口 → launch）。

---

## 4. 预览热刷新流程

1. 改仓库 uiPreview.hx 后 cp 到设备 mod 的 data/states/uiPreview.hx（diff 确认一致）。
2. 热刷新：点击屏幕左下角热区（脚本判定 mx < 80 && my > FlxG.height - 60 → FlxG.resetState()）。实测：node /tmp/vs4.js swipe 60 960 62 960 150，然后 sleep 2.5。
3. 热刷新后脚本重新读取（注意：launch 恢复的旧内存状态可能还是旧脚本，必须热刷新）。
4. 修改素材：新增图片要提前放设备 mod 的 images/mobile/ui/；热刷新不会重新读取新 PNG（素材已缓存时需重启应用/launch，慎用）。面板三段图 panel_top/mid/bot 已加载过。
5. 调试技巧：
   - 放慢动画：临时 sed 把 elapsed / 0.16 改成 / 16.0 等，热刷新后截图看中间态，再改回。
   - 屏幕调试文字：临时把 CAT_TXT.text 改成 “n…” 等显示变量值（诊断完务必删掉！）。
   - 放大裁剪：用 PIL 把 /tmp/vscreen.jpg 局部放大（NEAREST）查看字形/像素。

---

## 5. 坐标与布局常量（逻辑 1280×720；显示 = ×1.4）

- 面板：PX=(W-460)/2=410，PY=(H-504)/2=108；面板宽 460；OX=PX+60=470，OY=PY+60=168。
- HH（内容高）：Button 展开 340（Free 384）；Hitbox 展开 294；折叠 Button 190 / Hitbox 144。
- 三段面板：顶片 460×92 固定；中片 scale (0.5, midH/640)，midH=HH-64；底片 460×92；顶 y=PY，中 y=PY+92，底 y=PY+92+midH。
- drop = 44*(1-DIR)；Button 元素 y = OY + GB_BASEY - drop。
- 折叠按钮：逻辑 OX+290..326, OY+6..42（显示中心约 1089,269）→ 折叠/展开。
- 类别左右箭头：OX+8..50 / OX+286..328, OY+46..88（显示中心 699,329 / 1088,329）。
- 分段 Pad Left/Pad Right/Free：OX+14..326，y OY+94..128，每段 104（显示：Pad Left 750,391；Free 1042,391）。
- 方向键（仅 Button 且 Free，DIR>0.5）：x=OX+90+i*42，y=OY+136..170。
- SIZE 按钮：左 OX+14..48、右 OX+292..326，y=OY+178..212 - drop（非 Free 显示中心：右 1091,447）。SIZE 文本 x=OX+48 w=244 y=OY+184 - drop，14 号。
- 滑条：x OX+130..250，高 8；Button：IDLE y=OY+220-drop、PRESSED y=OY+248-drop；Hitbox：IDLE y=OY+94、PRESSED y=OY+122。
- SCREEN 条：bar x OX+14..326，高 34，文本 +10；Button：y=OY+282-drop..316-drop（非 Free 显示中心 896,592）；Hitbox：y=OY+156..190（STYLE 上方，显示中心 896,477）；位置随 CATK 在两套布局间插值。文本 12 号青色居中。
- STYLE 条（仅 Hitbox）：y=OY+198..232（文本 208），命中区同；在 SCREEN 与动作按钮之间。
- 动作按钮（SAVE/RESET/EXIT）：x=OX+18+i*104，宽 96，高 38；actY 由 actionY() 按 CATK 在 Button（foldY=136、expY=330-drop）与 Hitbox（foldY=90、expY=240）之间插值；文本 y=actY+11。
- 热角：显示 (60,960)→(62,960) 150ms。

---

## 6. UI 设计规范与当前实现

### 6.1 面板三段拉伸（§14）
- 旧版用整张 panel_open + clipRect，固定 body 384，导致 Button/Hitbox/折叠时底部留白 40–60px。
- 现改为三段图拉伸：顶/底固定高度 92，中段按内容高 HH 纵向拉伸（scale.y = midH/640）。底边 = PY + 92 + midH 连续移动，动作按钮与底部保持 16px。
- 已用截图验证过 Button 展开/Free/Hitbox 展开/折叠。

### 6.2 动画通道（预览脚本 update）
- 三个缓动：FL（展开/折叠目标 0/1）、DIR（方向键下落目标 0/1：CAT==1 && !FOLDED && SEL==2）、CATK（Button=1 / Hitbox=0）；HH 不再单独缓动，每帧由 FL/DIR/CATK 推导（下边缘恒 = 按钮底 + 16px）。
- 时长 0.25s，三次 ease-out：easeS(t)=1-(1-t)^3，每帧 p+=elapsed/0.25，值 = s+(t-s)*easeS(p)；按压反馈仍 0.12s 指数 ease-out。
- 压缩放反馈：PRESSID + PSCALE（0.12s，0.85 ↔ 1.0）；用 regBtn 登记（SIZE/箭头/分段/动作按钮等）。
- 折叠时 SCREEN 条与相关元素 alpha 淡出（FL 控制）。

### 6.3 SCREEN 条（当前最终版，§17 + 本次 Hitbox 改动）
- 全局：SCRMODE 0/1/2 → SCRNAMES [“WINDOW”,“FULLSCREEN”,“16:9”]；SCRFULL = “SCREEN: ” + SCRNAMES[SCRMODE]。
- 点击立即切换文本（不再逐字符动画），仅保留：
  - 缩放脉冲 0.16s：scale = 1 + 0.10*sin(π*t)（t=SCRP 0..1，每帧 += dt/0.16）；
  - 快速透明度：alpha = (0.15 + 0.85*min(1, t/0.55)) * FL（约 0.09s 回到 1）。
- SCR_TXT 单个 FlxText：x=OX+14，w=312，y=SCR_Y+10，字号 12 色 0xFF22D3EE，居中；origin=(156,8)（围绕条中心缩放）。
- SCREEN 条（bar + 文本）已从 G_BTNREST 移出：位置由 screenTop() 在 Button（OY+282-drop）与 Hitbox（OY+156..190，STYLE 上方）间按 CATK 插值，alpha=FL、visible=FL>0.001；hitBtn 与 release 分支都用 screenTop() 命中。
- Hitbox 展开 HH=294；新布局 IDLE 94 / PRESSED 122 / SCREEN 156–190 / STYLE 198–232 / 动作按钮 240–278；Button 不变。
- 折叠时 SCREEN 条与文本淡出（不显示）。

### 6.4 SIZE（当前最终版，§16.2）
- 无动画；SIZEV 50..200，步进 5，SIZE_TXT.text = “” + SIZEV + “%”。
- 按下 sizeM/sizeP 立即 bumpSize(±1)（±5%）；按住：HOLD_T 累加，超过 HOLD_NEXT=0.30s 后开始连发，HOLD_INT 从 0.12s 每次 ×0.82，下限 0.045s，每次连发重建 HOLD_NEXT=HOLD_T+HOLD_INT；松开（!pressed）或按下其它按钮时 HOLD_BTN=0。
- SIZE 只存在于 Button 类别且 FL>0.5。

### 6.5 颜色 / 字体 / 字号
- 青（强调/SCREEN/选中）：0xFF22D3EE；白字 0xFFE6EDF6；灰蓝 0xFF8CA3BA / 0xFF9FB3C8；条暗色 0xFF1B2434；背景纯黑 0xFF000000。
- 字体：Paths.font(“uniform-ultra.ttf”)。
- 字号：标题 13、类别 17、分段 11、SIZE 14、SCREEN 12、滑条标签 9、滑条值 10。

### 6.6 素材命名
- img(name,x,y,w,h) 加载 mobile/ui/name 并按 w/h 缩放；strip(x,y,frame,size) 用 btn_strip（68×68 帧；帧 1/2 类别箭头、3/4 SIZE 减加、5/6 折叠、7–10 方向等）。
- fill_l/fill_r/fill_m、track 用于滑条（makeSlider）。
- 面板三段：panel_top.png / panel_mid.png / panel_bot.png（由旧 panel_open 920×1008 切出）。

---

## 7. hscript 环境踩坑（重要，已验证）

1. **Array 索引赋值 a[i]=v 不可靠**：写进去读回不是预期值 → 不要把每字符 x 存数组；改成存对象自身属性（如 sprite.x）或在 layout 时直接写。
2. **单字符 FlxText 的 textWidth / frameWidth 读不到真实值**（读出 null/0；例如显示 f40 tnull w40）→ 不能靠它测宽；逐字符布局要用固定等宽步长（当前 SCR_CHW=11）或整串文本。
3. **访问不存在的属性会抛错中断整帧 update** → 画面黑/卡住（例如给 CAT_TXT 写访问 frameWidth 等 diagnostic 时）。调试文本用完必须删。
4. FlxText.clipRect 可赋值（与 FlxSprite 相同，曾用于揭示实验；现已不用）。
5. 全局变量未 var 声明也能被隐式创建（曾用 SCR_TXT），但最好声明。
6. for (i in 0...n) 可多次复用 i；Math.pow/round/sin 可用（Math.PI 没测试过，用 3.14159265 更稳）。颜色用 0xAARRGGBB 字面量。
7. FlxG.mouse.pressed/justReleased 靠输入事件；vScreen 短 swipe 150ms 有效；同点长 swipe 产生按住。
8. Type.createInstance(Type.resolveClass(“flixel.math.FlxRect”), [x,y,w,h]) 可建 FlxRect（clip 实验用）。
9. 鼠标坐标 mx/my 为逻辑坐标；vScreen 的显示坐标要 /1.4。

---

## 8. 正式版 Haxe 同步清单（MobileControlSelectSubState.hx）—— 2026-12-17 已按清单同步，待 CI 编译

1. 面板三段拉伸（panel_top/mid/bot，中段 scale.y=midH/640；删整图+clipRect 方案）。
2. 四条缓动通道 FL/DIR/CATK/HH（0.2s eo）与 HH 目标（Button340/Free384/Hitbox294/折叠190、144）。
3. SCREEN 条：单 FlxText + bar，从类别组独立（alpha=FL）；点击立即切换（SCRMODE 循环）；0.16s 缩放脉冲 + alpha 0.15→1；origin 居中；命中区用 screenTop()（Button 282-drop..316-drop、Hitbox 156..190）；Hitbox 展开 HH=294；折叠隐藏。
4. SIZE：删除滚动/揭示动画；按下立即 ±5，长按 0.30s 后连发，间隔 0.12s×0.82 最低 0.045s，clamp 50..200；SIZE 文本 y 随 drop。
5. 滑条 makeSlider/updSlider 与按压反馈沿用；移除旧 SCREEN 逐字符/旧动画残留字段（SCRANIM/SIZP/SIZEFROM/SCR_OLD/SCR_DOT/SCR_CLIP/SIZE_DOT/SIZE_CLIP 等），保证打断安全。
6. 旧 UI（MODERN_UI=false 的 legacy 路径）保留不动。
7. 编译用 CI（.github/workflows/android.yml），不要本地装 Haxe；推送需用户同意。
8. 真机手测清单：初始、SCREEN 三态循环、0.08s 连点打断、长按到 200%、Button/Hitbox 切换、折叠、三段面板无留白、Hitbox 下 SCREEN 可点。

---

## 9. 已验证的记录（预览）

- 三段面板：Button 展开/Free/Hitbox 展开/折叠截图均正常，底部 16px。
- SCREEN 旧版各方案均验证过终态；最终版：初始 WINDOW；点击→FULLSCREEN；0.08s 连点两次→WINDOW 完整居中；无报错。
- SIZE：短按 ±5；长按 1s → 170%，1.2s+ → 200% 上限；连发加速生效。
- 面板拖动、类别切换、折叠切换（早期轮次验证过）。
- **已通过（2026-12-17，虚拟屏 1792×1008 / displayId 3）**：Hitbox 类别 SCREEN 条——最终版在 STYLE 上方（OY+156..190）；点击 → FULLSCREEN；折叠 → 条隐藏（HH=144）；Button 显示在滑条与动作按钮之间。记录见 UI_DESIGN_DOC §18/§20。

---

## 10. 提交历史与未提交改动

本地 git 最近提交：
- 047406d 修复面板底部留白：改三段拉伸；预览脚本+素材+文档；附第5轮UI移植初稿
- 15ed583 重做 SCREEN 切换与 SIZE 缩放动画（已废弃）
- 592308a SCREEN 改逐字符向上淡出淡入(可打断)，SIZE 去动画加长按连发加速（已废弃）
- ff9744f SCREEN 改直接切换：0.16s 缩放脉冲 + 快速透明度回升；删逐字符动画
- 5f00291（sdcard 仓库 930a32c）Hitbox 类别共用 SCREEN 条（uiPreview.hx 中 SCR_BAR/SCR_Y/SCR_TXT 独立、HH 294、hitBtn/release 命中区按 CAT 区分）+ §18 文档；虚拟屏验证通过。
- c9baae2（sdcard 仓库 01a8e8e）正式版 Haxe 按预览同步（见 UI_DESIGN_DOC §19），待 CI 编译。
- 975b7c5（sdcard 仓库 f3f41be）第二轮：0.25s 三次缓动、面板底边推导（精确 16px）、CATK 过渡、Hitbox SCREEN 移到 STYLE 上方（见 §20）；虚拟屏验证通过。
- 已 push 到 origin/mobile-overhaul（29d48ac，含此前 15 个本地提交）；GitHub Actions run 50268837289：https://github.com/MIOM-2025/CodenameEngine-Mobile-Dev/actions/runs/50268837289 （2026-12-18，编译验证中）。

---

## 11. 素材生成 / 旧工具

- /tmp/mkpanel.py（make_panel(w,h) 生成 2x 面板）、/tmp/mkfold4.py（PIL 生成折叠图）等；
- 曾经下载过 Haxe 4.3.7 arm64 到 /tmp/haxe_arm、neko 到 /tmp/neko 并尝试本地编译（已放弃，用户反对；请勿再走本地编译）。
- 仓库 .haxelib/ 有未完成的 haxelib 安装（hxcpp/openfl/lime 部分）——不要依赖。

---

## 12. 故障处理速查

- 截图全黑 / swipe 返回 SCREEN_TARGET_CHANGED：先看 vScreen 是否是锁屏（时间+锁图标）→ 是则请用户解锁；否则 launch 应用（sleep 8-10），若显示旧脚本再热刷新。
- VSCREEN_NOT_RUNNING：status → create(landscape) → 更新脚本 CORE → launch。
- see no_frame：等 0.5-1s 重试；新 core 需先 launch。
- 点不动：确认用同点 swipe 150ms；确认坐标是显示坐标（逻辑×1.4）；确认 Hitbox/Button 当前的 y 偏移（drop）。
- 热刷新后仍旧画面：等 2.5s 再 see；或检查设备脚本与仓库是否一致（diff）。

---

## 13. 文档索引

- UI_DESIGN_DOC.md §14（面板留白修复与三段方案）、§15（已废弃的揭示动画）、§16（逐字符/长按，含 hscript 坑）、§17（SCREEN 最终简化）；§11 有“编译/装机验证”未勾。
- UI_TODO.md 有留白修复与移植待办。
- 已补：UI_DESIGN_DOC §18（Hitbox SCREEN 条 + 虚拟屏验证）、§19（正式版 Haxe 同步）、UI_TODO 勾选、预览 commit。下一步：push 触发 CI（需用户同意）、下载 artifact 真机手测 §8.8。

---

## 14. 给下一个 AI 的第一步

1. 读 UI_DESIGN_DOC.md §18–§19、UI_TODO.md、uiPreview.hx、MobileControlSelectSubState.hx。
2. 虚拟屏（当前环境没有 mcp__dsha-vscreen__*，用 DSHA 3090 桥）：`curl -s -H @/root/.dsh/.bridge_headers 'http://127.0.0.1:3090/app/vscreen/status'`；若 VSCREEN_NOT_RUNNING 则 GET `/app/vscreen/create?orientation=landscape` 并让用户在弹窗点允许；然后 `/app/vscreen/launch?package=com.yoshman29.codenameengine`，等 8–10s，用 `/tmp/vs.js see` 看画面（脚本自动带 frameSeq/generation，重试 STALE_FRAME）。当前虚拟屏：displayId 3，generation 941c09f5-15fc-4397-80f7-f54c1dcda78d，1792×1008，channel=shizuku。
3. 预览验证已完成（§9）。待办：push 触发 GitHub Actions（先征得用户同意）→ 下载 APK artifact → 真机手测 §8 清单（初始/SCREEN 三态/连点打断/长按 200%/Button↔Hitbox/折叠/三段面板/Hitbox SCREEN 可点）。
4. 如果再改预览：改 uiPreview.hx → cp 到设备 mod → 点左下角热区（显示 60,960；逻辑×1.4）热刷新 → 虚拟屏验证 → 再同步正式版。
