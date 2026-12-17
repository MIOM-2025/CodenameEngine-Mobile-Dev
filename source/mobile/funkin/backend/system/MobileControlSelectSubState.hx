package mobile.funkin.backend.system;

#if TOUCH_CONTROLS
import flixel.FlxObject;
import openfl.display.BlendMode;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.addons.display.FlxBackdrop;
import flixel.addons.display.FlxGridOverlay;
import flixel.util.FlxGradient;
import mobile.funkin.backend.utils.TouchUtil;
import flixel.input.touch.FlxTouch;
import flixel.ui.FlxButton as UIButton;
import funkin.backend.MusicBeatSubstate;
import flixel.text.FlxText;
import funkin.game.PlayState;
import mobile.objects.Alphabet;

@:access(mobile.objects.TouchButton)
class MobileControlSelectSubState extends MusicBeatSubstate
{
	// ===== 扁平风配色（与预览页一致）=====
	// btn_strip.png 的帧索引（每格 34×34）
	static inline var FR_PLAIN:Int = 0;
	static inline var FR_LEFT:Int = 1;
	static inline var FR_RIGHT:Int = 2;
	static inline var FR_MINUS:Int = 3;
	static inline var FR_PLUS:Int = 4;
	static inline var FR_FOLD_DOWN:Int = 5;
	static inline var FR_FOLD_UP:Int = 6;
	static inline var FR_ARROW_U:Int = 7;
	static inline var FR_ARROW_D:Int = 8;
	static inline var FR_ARROW_L:Int = 9;
	static inline var FR_ARROW_R:Int = 10;

	static inline var C_BG:Int = 0xFF000000;
	static inline var C_PANEL:Int = 0xFF0E1420;
	static inline var C_LINE:Int = 0xFF1B2434;
	static inline var C_CYAN:Int = 0xFF22D3EE;
	static inline var C_PURPLE:Int = 0xFF6366F1;
	static inline var C_PINK:Int = 0xFFF472B6;
	static inline var C_GREEN:Int = 0xFF34D399;
	static inline var C_AMBER:Int = 0xFFFBBF24;
	static inline var C_TEXT:Int = 0xFFE6EDF6;
	static inline var C_MUTED:Int = 0xFF7C8CA3;
	static inline var C_BTN:Int = 0xFF151E2E;
	static inline var C_BTNLINE:Int = 0xFF243044;

	/** true = 现代扁平风；false = 原有彩色网格动画风（原代码保留，可随时回退） */
	public static var MODERN_UI:Bool = true;

	// ===== 数据/相机 =====
	var options:Array<String> = ['Pad-Right', 'Pad-Left', 'Pad-Custom', 'Hitbox'];
	var control:MobileControls;
	var ui:FlxCamera;
	var curOption:Int = MobileData.mode;

	// ===== 原有 components（legacy 保留）=====
	var bg:FlxBackdrop;
	var leftArrow:FlxSprite;
	var rightArrow:FlxSprite;
	var itemText:FlxText;
	var positionText:FlxText;
	var positionTextBg:FlxSprite;
	var reset:UIButton;
	var tweenieShit:Float = 0;
	var dots:Array<FlxSprite> = [];

	// ===== 第 5 轮定稿悬浮面板（自 uiPreview.hx 移植）=====
	// 面板左上角（与 ui 相机同一坐标系）；OX/OY 为内容区原点
	var panelX:Float = 0;
	var panelY:Float = 0;
	var OX:Float = 0;
	var OY:Float = 0;

	// 分类与选择：CAT 1=Button 0=Hitbox；SEL 0=Pad Left 1=Pad Right 2=Free
	var CAT:Int = 1;
	var SEL:Int = 0;
	var FOLDED:Bool = false;
	var VIDLE:Int = 70;
	var VPRESS:Int = 35;
	var SCRMODE:Int = 0;
	var SCRNAMES:Array<String> = ["WINDOW", "FULLSCREEN", "16:9"];
	/** 显示顺序对应的 MobileData.screenMode（0=WINDOW 2=FULLSCREEN 1=16:9） */
	var SCREEN_ORDER:Array<Int> = [0, 2, 1];
	var SCRFULL:String = "SCREEN: WINDOW";
	/** SCREEN 点击反馈：0.16s 缩放脉冲进度（1=静止）；不再有逐字符动画 */
	var SCRP:Float = 1.0;
	var SCR_POP:Float = 0.16;
	// SIZE 长按连发：按下立即 ±5，按住 0.30s 后开始连发，间隔 0.12s 起步，每次 ×0.82，下限 0.045s
	var holdBtn:Int = 0;
	var holdT:Float = 0.0;
	var holdNext:Float = 0.0;
	var holdInt:Float = 0.12;

	// 状态 tween（当前/起点/目标/进度）：FL 折叠度，DIR 方向键度，CATK 类别内容度，HH 内容高
	var FL:Float = 1.0; var FLs:Float = 1.0; var FLt:Float = 1.0; var FLp:Float = 1.0;
	var DIR:Float = 0.0; var DIRs:Float = 0.0; var DIRt:Float = 0.0; var DIRp:Float = 1.0;
	var CATK:Float = 1.0; var CATKs:Float = 1.0; var CATKt:Float = 1.0; var CATKp:Float = 1.0;
	var HH:Float = 340.0; var HHs:Float = 340.0; var HHt:Float = 340.0; var HHp:Float = 1.0;

	// 面板三段（顶/中/底；中段随 HH 纵向拉伸，不再用整图 + clipRect）
	var panelTop:FlxSprite;
	var panelMid:FlxSprite;
	var panelBot:FlxSprite;

	// 元素
	var foldIcon:FlxSprite;
	var catL:FlxSprite; var catR:FlxSprite; var catTxt:FlxText;
	var segOn:FlxSprite;
	var segTxts:Array<FlxText> = [];
	var segGroup:Array<FlxSprite> = [];
	var segRelY:Array<Float> = [];
	var segW:Float = 104.0;
	var sizeTxt:FlxText;
	var scrBar:FlxSprite;
	var scrTxt:FlxText;
	var scrY:Float = 0.0;
	var actImg:Array<FlxSprite> = [];
	var actTxt:Array<FlxText> = [];
	var dirKeys:Array<FlxSprite> = [];
	var btnRest:Array<FlxSprite> = [];
	var btnRestBaseY:Array<Float> = [];
	var hitGroup:Array<FlxSprite> = [];
	var hitBaseY:Array<Float> = [];
	var idleBtn:Array<FlxSprite> = [];
	var pressBtn:Array<FlxSprite> = [];
	var idleHit:Array<FlxSprite> = [];
	var pressHit:Array<FlxSprite> = [];
	var movers:Array<FlxSprite> = [];
	var btnIds:Array<String> = [];
	var btnSpr:Array<FlxSprite> = [];
	var btnSx:Array<Float> = [];
	var btnSy:Array<Float> = [];
	var styleBg:FlxSprite;
	var styleTxt:FlxText;

	// 按钮编辑（沿用旧功能）
	var sizedButton:TouchButton;
	var selBorder:FlxSprite;
	var dragOffsetX:Float = 0;
	var dragOffsetY:Float = 0;
	var buttonBinded:Bool = false;
	var bindButton:TouchButton;

	// 按压反馈
	var pressId:String = "";
	var psScale:Float = 1.0; var psCs:Float = 1.0; var psCt:Float = 1.0; var psCp:Float = 1.0;

	// 拖动/滑条输入
	var prevP:Bool = false;
	var dragC:Bool = false;
	var draggingPanel:Bool = false;
	var dox:Float = 0; var doy:Float = 0;
	var dsx:Float = 0; var dsy:Float = 0;
	var slide:Int = -1;
	/** 切到 Hitbox 前记住的 Button 预设索引，切回来时恢复 */
	var lastButtonOption:Int = -1;

	public function new()
	{
		super();

		PlayState.qqqeb = true;

		if (MODERN_UI)
		{
			panelX = (FlxG.width - 460) * 0.5;
			panelY = (FlxG.height - 504) * 0.5;
			OX = panelX + 60;
			OY = panelY + 60;
		}

		// 注意：不要用 fillScreen（它会把画面放大、抹掉黑边，看起来很丑）。
		// 画面保持原比例 + 左右黑边，需要出黑边的元素由 OpenFL 层单独绘制。
		buildBackground();

		FlxG.mouse.visible = !FlxG.onMobile;

		ui = new FlxCamera();
		ui.bgColor.alpha = 0;
		ui.alpha = 0;
		FlxG.cameras.add(ui, false);
		if (MODERN_UI)
			FlxTween.tween(ui, {alpha: 1}, 0.3, {ease: FlxEase.circOut});

		if (MODERN_UI) buildModernUI();
		else buildLegacyUI();

		changeOption(0);

		if (MODERN_UI)
		{
			syncStateFromOptions();
			FOLDED = false;
			HH = HHs = HHt = targetH();
			FL = FLs = FLt = 1.0;
			DIR = DIRs = DIRt = (CAT == 1 && SEL == 2) ? 1.0 : 0.0;
			CATK = CATKs = CATKt = (CAT == 1) ? 1.0 : 0.0;
			FLp = DIRp = CATKp = HHp = 1.0;
			refreshSizeLabel();
			layoutAll();
		}
	}

	// ---------------------------------------------------------------- 背景
	function buildBackground():Void
	{
		if (MODERN_UI)
		{
			// 第 5 轮预览：纯黑底（不带网格）
			bgTint = new FlxSprite(0, 0).makeGraphic(FlxG.width, FlxG.height, C_BG);
			add(bgTint);
			return;
		}

		// 原动画：彩色随机网格（完整保留）
		bg = new FlxBackdrop(FlxGridOverlay.createGrid(80, 80, 160, 160, true,
			FlxColor.fromRGB(FlxG.random.int(0, 255), FlxG.random.int(0, 255), FlxG.random.int(0, 255)),
			FlxColor.fromRGB(FlxG.random.int(0, 255), FlxG.random.int(0, 255), FlxG.random.int(0, 255))));
		bg.velocity.set(40, 40);
		bg.alpha = 0;
		bg.antialiasing = Options.antialiasing;
		FlxTween.tween(bg, {alpha: 0.45}, 0.3, {
			ease: FlxEase.quadOut,
			onComplete: (twn:FlxTween) -> FlxTween.tween(ui, {alpha: 1}, 0.2, {ease: FlxEase.circOut})
		});
		add(bg);
	}

	// ---------------------------------------------------------------- 现代 UI（第 5 轮）
	/** 指数 ease-out：先极快后极慢 */
	function eo(t:Float):Float
	{
		if (t >= 1.0) return 1.0;
		return 1.0 - Math.pow(2, -10.0 * t);
	}

	function mkStrip(x:Float, y:Float, frame:Int, size:Float):FlxSprite
	{
		var s = new FlxSprite(x, y);
		s.loadGraphic(Paths.getPath('images/mobile/ui/btn_strip.png'), true, 68, 68);
		s.animation.frameIndex = frame;
		s.antialiasing = true;
		s.updateHitbox();
		s.scale.set(size / 68, size / 68);
		s.updateHitbox();
		s.cameras = [ui];
		add(s);
		movers.push(s);
		return s;
	}

	function mkImg(name:String, x:Float, y:Float, w:Float, h:Float):FlxSprite
	{
		var s = new FlxSprite(x, y);
		s.loadGraphic(Paths.getPath('images/mobile/ui/' + name + '.png'));
		s.antialiasing = true;
		s.updateHitbox();
		s.scale.set(w / s.frameWidth, h / s.frameHeight);
		s.updateHitbox();
		s.cameras = [ui];
		add(s);
		movers.push(s);
		return s;
	}

	function mkTxt(str:String, x:Float, y:Float, w:Float, size:Int, color:Int, align:FlxTextAlign):FlxText
	{
		var t = new FlxText(x, 0, w, str, size);
		t.setFormat(Paths.font("uniform-ultra.ttf"), size, color, align);
		t.antialiasing = true;
		t.y = y;
		t.cameras = [ui];
		add(t);
		movers.push(t);
		return t;
	}

	function mkLine(x:Float, y:Float):FlxSprite
	{
		var s = new FlxSprite(x, y).makeGraphic(1, 34, C_LINE);
		s.cameras = [ui];
		add(s);
		movers.push(s);
		return s;
	}

	function regBtn(id:String, sp:FlxSprite):Void
	{
		btnIds.push(id); btnSpr.push(sp);
		btnSx.push(sp.scale.x); btnSy.push(sp.scale.y);
	}

	function scaleBtn(id:String, k:Float):Void
	{
		for (i in 0...btnIds.length)
		{
			if (btnIds[i] == id)
				btnSpr[i].scale.set(btnSx[i] * k, btnSy[i] * k);
		}
	}

	function setGroup(arr:Array<FlxSprite>, a:Float):Void
	{
		var v:Bool = a > 0.001;
		for (i in 0...arr.length)
		{
			arr[i].visible = v;
			arr[i].alpha = a;
		}
	}

	/** 更新一条滑条（6 元素：label/track/l/m/r/value）的位置与填充 */
	function updSlider(own:Array<FlxSprite>, y:Float, val:Float):Void
	{
		if (own.length < 6) return;
		var x:Float = own[1].x;
		var w:Float = 120 * val / 100;
		if (w < 10) w = 10;
		own[0].y = y;
		own[1].y = y;
		own[2].y = y;
		own[3].x = x + 4; own[3].y = y;
		own[3].setGraphicSize(Std.int(w - 8), 8);
		own[3].updateHitbox();
		own[4].x = x + w - 4; own[4].y = y;
		own[5].y = y;
		var vt:FlxText = cast own[5];
		vt.text = Std.string(Std.int(val));
	}

	function makeSlider(x:Float, y:Float, val:Float, pre:String, name:String, own:Array<FlxSprite>):Void
	{
		var lab:FlxText = mkTxt(name, x - 116, y, 104, 9, 0xFF9FB3C8, FlxTextAlign.LEFT);
		var trk:FlxSprite = mkImg("track", x, y, 120, 8);
		var l:FlxSprite = mkImg(pre + "_l", x, y, 4, 8);
		var m:FlxSprite = mkImg(pre + "_m", x + 4, y, 8, 8);
		var r:FlxSprite = mkImg(pre + "_r", x + 4, y, 4, 8);
		var v:FlxText = mkTxt("", x + 126, y, 26, 10, 0xFFC9D6E4, FlxTextAlign.RIGHT);
		own.push(lab); own.push(trk); own.push(l); own.push(m); own.push(r); own.push(v);
		updSlider(own, y, val);
	}

	/** Button / Hitbox 各自一套滑条，随 FL、CATK 淡入淡出并定位 */
	function setVals():Void
	{
		var drop:Float = 44.0 * (1.0 - DIR);
		var ab:Float = FL * CATK;
		updSlider(idleBtn, OY + 220 - drop, VIDLE);
		updSlider(pressBtn, OY + 248 - drop, VPRESS);
		setGroup(idleBtn, ab);
		setGroup(pressBtn, ab);

		var ah:Float = FL * (1.0 - CATK);
		updSlider(idleHit, OY + 94, VIDLE);
		updSlider(pressHit, OY + 122, VPRESS);
		setGroup(idleHit, ah);
		setGroup(pressHit, ah);
	}

	/** SCREEN 点击反馈：立即切文本，仅保留 0.16s 缩放脉冲 + 快速透明度回升（与预览一致） */
	function updateScr(dt:Float):Void
	{
		if (scrTxt == null) return;
		scrTxt.y = scrY + 10.0;
		scrTxt.visible = FL > 0.001;
		if (SCRP < 1.0)
		{
			SCRP += dt / SCR_POP;
			if (SCRP > 1.0) SCRP = 1.0;
		}
		var t:Float = SCRP;
		var s:Float = 1.0 + 0.10 * Math.sin(3.14159265 * t);
		scrTxt.scale.set(s, s);
		var a:Float = t / 0.55;
		if (a > 1.0) a = 1.0;
		scrTxt.alpha = (0.15 + 0.85 * a) * FL;
	}

	/** 当前状态的内容高：Button 展开 Free 384 / 非Free 340；Hitbox 294（给动作按钮下方的 SCREEN 条留空间）；折叠 190/144 */
	function targetH():Float
	{
		if (FOLDED) return CAT == 1 ? 190.0 : 144.0;
		if (CAT == 0) return 294.0;
		if (SEL == 2) return 384.0;
		return 340.0;
	}

	/** 与 options[curOption] 同步 CAT/SEL */
	function syncStateFromOptions():Void
	{
		CAT = (options[curOption] == 'Hitbox') ? 0 : 1;
		if (CAT == 1) SEL = padModeIndex();
	}

	/** 状态变化：从当前值出发重新向目标推进，不跳变 */
	function syncAnim():Void
	{
		var tf:Float = FOLDED ? 0.0 : 1.0;
		if (FLt != tf) { FLs = FL; FLt = tf; FLp = 0.0; }

		var td:Float = (CAT == 1 && !FOLDED && SEL == 2) ? 1.0 : 0.0;
		if (DIRt != td) { DIRs = DIR; DIRt = td; DIRp = 0.0; }

		var tc:Float = (CAT == 1) ? 1.0 : 0.0;
		if (CATKt != tc) { CATKs = CATK; CATKt = tc; CATKp = 0.0; }

		var th:Float = targetH();
		if (HHt != th)
		{
			HHs = HH; HHt = th; HHp = 0.0;
		}
	}

	/** 拖动面板：所有元素一起平移 */
	function shiftAll(dx:Float, dy:Float):Void
	{
		for (i in 0...movers.length)
		{
			movers[i].x += dx;
			movers[i].y += dy;
		}
	}

	function hitSlider(mx:Float, my:Float):Int
	{
		if (FL < 0.5) return -1;
		if (mx < OX + 130 || mx > OX + 250) return -1;
		var y1:Float = 94.0; var y2:Float = 122.0;
		if (CAT == 1)
		{
			var drop:Float = 44.0 * (1.0 - DIR);
			y1 = 220.0 - drop; y2 = 248.0 - drop;
		}
		if (my >= OY + y1 - 8 && my <= OY + y1 + 16) return 1;
		if (my >= OY + y2 - 8 && my <= OY + y2 + 16) return 2;
		return -1;
	}

	/** 返回按下的控件 id（press 动画用），坐标逻辑与预览脚本一致 */
	function hitBtn(mx:Float, my:Float):String
	{
		if (mx >= OX + 290 && mx <= OX + 326 && my >= OY + 6 && my <= OY + 42) return "fold";
		if (mx >= OX + 8 && mx <= OX + 50 && my >= OY + 46 && my <= OY + 88) return "catL";
		if (mx >= OX + 286 && mx <= OX + 328 && my >= OY + 46 && my <= OY + 88) return "catR";

		var drop:Float = 44.0 * (1.0 - DIR);
		var expY:Float = 330.0 - drop;
		var foldY:Float = 136.0;
		if (CAT == 0) { expY = 198.0; foldY = 90.0; }
		var ay:Float = OY + foldY + (expY - foldY) * FL;
		for (i in 0...3)
		{
			var bx:Float = OX + 18 + i * 104;
			if (mx >= bx && mx <= bx + 96 && my >= ay && my <= ay + 38)
			{
				if (i == 0) return "save";
				if (i == 1) return "reset";
				return "exit";
			}
		}

		if (FL < 0.5) return "";
		if (CAT == 1)
		{
			for (i in 0...3)
			{
				var sx2:Float = OX + 14 + i * segW;
				if (mx >= sx2 && mx <= sx2 + segW && my >= OY + 94 && my <= OY + 128)
				{
					if (i == 0) return "seg0";
					if (i == 1) return "seg1";
					return "seg2";
				}
			}
			if (DIR > 0.5)
			{
				for (i in 0...4)
				{
					var dx2:Float = OX + 90 + i * 42;
					if (mx >= dx2 && mx <= dx2 + 34 && my >= OY + 136 && my <= OY + 170)
					{
						if (i == 0) return "dir0";
						if (i == 1) return "dir1";
						if (i == 2) return "dir2";
						return "dir3";
					}
				}
			}
			if (mx >= OX + 14 && mx <= OX + 48 && my >= OY + 178 - drop && my <= OY + 212 - drop) return "sizeM";
			if (mx >= OX + 292 && mx <= OX + 326 && my >= OY + 178 - drop && my <= OY + 212 - drop) return "sizeP";
		}
		// SCREEN 条两类别都有：Button 在滑条与动作按钮之间（随 drop），Hitbox 固定在动作按钮下方
		var scrHitY:Float = OY + 282.0 - drop;
		if (CAT == 0) scrHitY = OY + 244.0;
		if (mx >= OX + 14 && mx <= OX + 326 && my >= scrHitY && my <= scrHitY + 34) return "screen";
		return "";
	}

	function buildModernUI():Void
	{
		VIDLE = Options.hitboxAlphaIdle;
		VPRESS = Options.hitboxAlphaPressed;
		SCRMODE = SCREEN_ORDER.indexOf(MobileData.screenMode);
		if (SCRMODE < 0) SCRMODE = 0;
		SCRFULL = "SCREEN: " + SCRNAMES[SCRMODE];

		// 面板三段：顶/底固定 92 高，中段按 HH 拉伸（顶边固定、底边连续移动）
		panelTop = mkImg("panel_top", panelX, panelY, 460, 92.0);
		panelMid = mkImg("panel_mid", panelX, panelY + 92.0, 460, HH - 64.0);
		panelBot = mkImg("panel_bot", panelX, panelY + 92.0 + (HH - 64.0), 460, 92.0);

		mkTxt("MOBILE CONTROLS", OX + 16, OY + 14, 240, 13, C_CYAN, FlxTextAlign.LEFT);
		foldIcon = mkStrip(OX + 296, OY + 10, 5, 24);
		regBtn("fold", foldIcon);

		catL = mkStrip(OX + 14, OY + 52, 1, 30);
		regBtn("catL", catL);
		catTxt = mkTxt("Button", OX + 48, OY + 58, 244, 17, C_TEXT, FlxTextAlign.CENTER);
		catR = mkStrip(OX + 292, OY + 52, 2, 30);
		regBtn("catR", catR);

		// 三段预设（创建顺序：bar → 分隔线 → 选中底 → 文字，保证线在选中底下面）
		var names:Array<String> = ["Pad Left", "Pad Right", "Free"];
		var segBar:FlxSprite = mkImg("bar", OX + 14, OY + 94, 312, 34);
		segGroup.push(segBar); segRelY.push(0.0);
		var ln1:FlxSprite = mkLine(OX + 14 + 104, OY + 94);
		segGroup.push(ln1); segRelY.push(0.0);
		var ln2:FlxSprite = mkLine(OX + 14 + 208, OY + 94);
		segGroup.push(ln2); segRelY.push(0.0);
		segOn = mkImg("seg_on", OX + 14, OY + 94, 104, 34);
		segGroup.push(segOn); segRelY.push(0.0);
		for (i in 0...3)
		{
			var sx:Float = OX + 14 + i * segW;
			var tt:FlxText = mkTxt(names[i], sx, OY + 103, segW, 11, (i == 0) ? C_CYAN : 0xFF8CA3BA, FlxTextAlign.CENTER);
			segGroup.push(tt); segRelY.push(9.0);
			segTxts.push(tt);
			regBtn("seg" + i, tt);
		}

		// 方向键（仅 Free 且展开时显示）
		var nx:Float = OX + 90;
		dirKeys.push(mkStrip(nx, OY + 136, 9, 34));
		dirKeys.push(mkStrip(nx + 42, OY + 136, 8, 34));
		dirKeys.push(mkStrip(nx + 84, OY + 136, 7, 34));
		dirKeys.push(mkStrip(nx + 126, OY + 136, 10, 34));
		for (i in 0...4) regBtn("dir" + i, dirKeys[i]);

		// SIZE
		var sm:FlxSprite = mkStrip(OX + 14, OY + 178, 3, 34);
		btnRest.push(sm); btnRestBaseY.push(178.0); regBtn("sizeM", sm);
		sizeTxt = mkTxt("100%", OX + 48, OY + 184, 244, 14, C_TEXT, FlxTextAlign.CENTER);
		btnRest.push(sizeTxt); btnRestBaseY.push(184.0);
		var sp:FlxSprite = mkStrip(OX + 292, OY + 178, 4, 34);
		btnRest.push(sp); btnRestBaseY.push(178.0); regBtn("sizeP", sp);

		// 滑条（Button 与 Hitbox 各一套）
		makeSlider(OX + 130, OY + 220, VIDLE, "fill", "IDLE ALPHA", idleBtn);
		makeSlider(OX + 130, OY + 248, VPRESS, "fillp", "PRESSED ALPHA", pressBtn);
		makeSlider(OX + 130, OY + 94, VIDLE, "fill", "IDLE ALPHA", idleHit);
		makeSlider(OX + 130, OY + 122, VPRESS, "fillp", "PRESSED ALPHA", pressHit);

		// SCREEN 条（独立于类别组：Button 在滑条/动作按钮之间，Hitbox 在动作按钮下方）
		scrBar = mkImg("bar", OX + 14, OY + 282, 312, 34);
		scrTxt = mkTxt(SCRFULL, OX + 14, OY + 292, 312, 12, C_CYAN, FlxTextAlign.CENTER);
		scrTxt.origin.set(156.0, 8.0);
		scrTxt.scale.set(1.0, 1.0);

		// STYLE 条（Hitbox 类别）
		styleBg = mkImg("bar", OX + 14, OY + 156, 312, 34);
		hitGroup.push(styleBg); hitBaseY.push(156.0);
		styleTxt = mkTxt("STYLE: WHITE", OX + 14, OY + 166, 312, 12, C_CYAN, FlxTextAlign.CENTER);
		hitGroup.push(styleTxt); hitBaseY.push(166.0);

		// 动作按钮
		var an:Array<String> = ["SAVE", "RESET", "EXIT"];
		var ai:Array<String> = ["btn_save", "btn_reset", "btn_exit"];
		var ac:Array<Int> = [C_GREEN, C_AMBER, C_PINK];
		var aid:Array<String> = ["save", "reset", "exit"];
		for (i in 0...3)
		{
			var bx:Float = OX + 18 + i * 104;
			var abit:FlxSprite = mkImg(ai[i], bx, OY + 330, 96, 38);
			var atxt:FlxText = mkTxt(an[i], bx, OY + 341, 96, 12, ac[i], FlxTextAlign.CENTER);
			actImg.push(abit);
			actTxt.push(atxt);
			regBtn(aid[i], abit);
			regBtn(aid[i], atxt);
		}

		// 选中按钮边框（沿用旧编辑功能；不随面板拖动，不加入 movers）
		selBorder = new FlxSprite();
		selBorder.loadGraphic(Paths.getPath('images/mobile/ui/sel.png'));
		selBorder.antialiasing = true;
		selBorder.visible = false;
		selBorder.cameras = [ui];
		add(selBorder);
	}

	/** 每帧布局（与预览脚本 layoutAll 一致） */
	function layoutAll():Void
	{
		syncStateFromOptions();

		// 面板三段：顶/底固定，中段随 HH 拉伸（顶部固定、底边连续移动）
		var midH:Float = HH - 64.0;
		if (midH < 1.0) midH = 1.0;
		panelTop.origin.set(0, 0); panelTop.offset.set(0, 0);
		panelTop.scale.set(0.5, 0.5);
		panelTop.x = panelX; panelTop.y = panelY;
		panelMid.origin.set(0, 0); panelMid.offset.set(0, 0);
		panelMid.scale.set(0.5, midH / 640.0);
		panelMid.x = panelX; panelMid.y = panelY + 92.0;
		panelBot.origin.set(0, 0); panelBot.offset.set(0, 0);
		panelBot.scale.set(0.5, 0.5);
		panelBot.x = panelX; panelBot.y = panelY + 92.0 + midH;

		var actB:Float = FL * CATK;
		var actH:Float = FL * (1.0 - CATK);
		var aDir:Float = actB * DIR;
		setGroup(dirKeys, aDir);
		setGroup(btnRest, actB);
		setGroup(hitGroup, actH);
		setGroup(segGroup, CATK);

		var drop:Float = 44.0 * (1.0 - DIR);
		// SCREEN 条：Button 在滑条/动作按钮之间，Hitbox 在动作按钮下方；折叠时随 FL 淡出
		var scrTop:Float = OY + 282.0 - drop;
		if (CAT == 0) scrTop = OY + 244.0;
		scrY = scrTop;
		scrBar.y = scrTop;
		scrBar.alpha = FL;
		scrBar.visible = FL > 0.001;
		for (i in 0...btnRest.length) btnRest[i].y = OY + btnRestBaseY[i] - drop;
		for (i in 0...hitGroup.length) hitGroup[i].y = OY + hitBaseY[i];
		for (i in 0...segGroup.length) segGroup[i].y = OY + 94 + segRelY[i];

		catTxt.text = (CAT == 1) ? "Button" : "Hitbox";

		segOn.x = OX + 14 + SEL * segW;
		for (i in 0...3) segTxts[i].color = (i == SEL) ? C_CYAN : 0xFF8CA3BA;

		var expY:Float = 330.0 - drop;
		var foldY:Float = 136.0;
		if (CAT == 0) { expY = 198.0; foldY = 90.0; }

		foldIcon.animation.frameIndex = (FL < 0.5) ? 6 : 5;

		var actY:Float = OY + foldY + (expY - foldY) * FL;
		for (i in 0...3)
		{
			var aim:FlxSprite = actImg[i];
			var atx:FlxText = actTxt[i];
			if (aim != null)
			{
				aim.y = actY;
				atx.y = actY + 11.0;
			}
		}

		styleTxt.text = "STYLE: " + Options.hitboxType.toUpperCase();

		setVals();
		refreshSizeLabel();
	}

	/** 类别左右切换：Button ↔ Hitbox（记住上次 Button 预设） */
	function switchCategory():Void
	{
		if (options[curOption] == 'Hitbox')
		{
			var idx:Int = lastButtonOption;
			if (idx < 0 || idx >= options.length || options[idx] == 'Hitbox')
				idx = options.indexOf('Pad-Left');
			if (idx >= 0) curOption = idx;
		}
		else
		{
			lastButtonOption = curOption;
			var hi:Int = options.indexOf('Hitbox');
			if (hi >= 0) curOption = hi;
		}
		changeControls();
		updatePosText();
		syncStateFromOptions();
		syncAnim();
		FlxG.sound.play(Paths.sound('menu/scroll'));
	}

	/** 预设点击（折叠态也可点） */
	function selectPreset(i:Int):Void
	{
		var want:Array<String> = ['Pad-Left', 'Pad-Right', 'Pad-Custom'];
		var idx:Int = options.indexOf(want[i]);
		if (idx < 0) return;
		if (idx != curOption)
		{
			curOption = idx;
			lastButtonOption = idx;
			changeControls();
			updatePosText();
			FlxG.sound.play(Paths.sound('menu/scroll'));
		}
		SEL = i;
		syncAnim();
	}

	/** Hitbox STYLE 条：切换 hitboxType */
	function cycleHitboxStyle():Void
	{
		var types:Array<String> = ['white', 'gradient', 'noGradient', 'hidden'];
		var i:Int = types.indexOf(Options.hitboxType);
		Options.hitboxType = types[(i + 1) % types.length];
		changeControls();
		FlxG.sound.play(Paths.sound('menu/scroll'));
	}

	/** RESET：大小 100% / IDLE 70 / PRESSED 35 / Pad Left / SCREEN WINDOW（保留当前类别） */
	function doReset():Void
	{
		FlxG.sound.play(Paths.sound('menu/cancel'));
		Options.hitboxAlphaIdle = 70;
		Options.hitboxAlphaPressed = 35;
		VIDLE = 70;
		VPRESS = 35;
		MobileData.screenMode = 0;
		SCRMODE = 0;
		SCRFULL = "SCREEN: WINDOW";
		SCRP = 1.0;
		holdBtn = 0;
		if (scrTxt != null)
		{
			scrTxt.text = SCRFULL;
			scrTxt.scale.set(1.0, 1.0);
		}
		MobileData.save.data.buttons = null;
		MobileData.save.flush();

		if (options[curOption] != 'Hitbox')
		{
			var idx:Int = options.indexOf('Pad-Left');
			if (idx >= 0) curOption = idx;
			lastButtonOption = curOption;
		}
		SEL = 0;
		changeControls();
		updatePosText();
		applyCurrentAlpha();
		syncStateFromOptions();
		syncAnim();
	}

	function buildLegacyUI():Void
	{
		itemText = new FlxText(0, 60, FlxG.width, '');
		itemText.setFormat(Paths.font('uniform-ultra.ttf'), 32, FlxColor.WHITE, FlxTextAlign.LEFT);
		itemText.cameras = [ui];
		add(itemText);

		leftArrow = new FlxSprite(0, itemText.y - 25);
		leftArrow.frames = Paths.getSparrowAtlas('campaign_menu_UI_assets');
		leftArrow.animation.addByPrefix('idle', 'arrow left');
		leftArrow.animation.addByPrefix('press', "arrow push left");
		leftArrow.animation.play('idle');
		leftArrow.cameras = [ui];
		add(leftArrow);

		itemText.x = leftArrow.width + 70;
		leftArrow.x = itemText.x - 60;

		rightArrow = new FlxSprite().loadGraphicFromSprite(leftArrow);
		rightArrow.flipX = true;
		rightArrow.setPosition(itemText.x + itemText.width + 10, itemText.y - 25);
		rightArrow.cameras = [ui];
		add(rightArrow);

		positionText = new FlxText(0, FlxG.height, FlxG.width / 4, '');
		positionText.setFormat(Paths.font("uniform-ultra.ttf"), 18, FlxColor.WHITE, FlxTextAlign.LEFT);
		positionText.visible = false;

		positionTextBg = FlxGradient.createGradientFlxSprite(250, 150, [FlxColor.BLACK, FlxColor.BLACK, FlxColor.BLACK, FlxColor.TRANSPARENT], 1, 360);
		positionTextBg.setPosition(0, FlxG.height - positionTextBg.height);
		positionTextBg.visible = false;
		positionTextBg.alpha = 0.8;
		add(positionTextBg);
		positionText.cameras = [ui];
		add(positionText);

		var exit = new UIButton(0, itemText.y - 25, "Exit & Save", () -> exitAndSave());
		exit.color = FlxColor.LIME;
		exit.setGraphicSize(Std.int(exit.width) * 3);
		exit.updateHitbox();
		exit.x = FlxG.width - exit.width - 70;
		exit.label.setFormat(Paths.font('uniform-ultra.ttf'), 28, FlxColor.WHITE, FlxTextAlign.CENTER);
		exit.label.fieldWidth = exit.width;
		exit.label.x = ((exit.width - exit.label.width) / 2) + exit.x;
		exit.label.offset.y = -10;
		exit.cameras = [ui];
		add(exit);

		reset = new UIButton(exit.x, exit.height + exit.y + 20, "Reset", () ->
		{
			changeOption(0);
			FlxG.sound.play(Paths.sound('menu/cancel'));
		});
		reset.color = FlxColor.RED;
		reset.setGraphicSize(Std.int(reset.width) * 3);
		reset.updateHitbox();
		reset.label.setFormat(Paths.font('uniform-ultra.ttf'), 28, FlxColor.WHITE, FlxTextAlign.CENTER);
		reset.label.fieldWidth = reset.width;
		reset.label.x = ((reset.width - reset.label.width) / 2) + reset.x;
		reset.label.offset.y = -10;
		reset.cameras = [ui];
		add(reset);
	}

	// ---------------------------------------------------------------- 主循环
	override function update(elapsed:Float)
	{
		if (MODERN_UI) updateModern(elapsed);
		else updateLegacy(elapsed);

		super.update(elapsed);
	}

	function updateModern(elapsed:Float):Void
	{
		// 输入坐标（触摸坐标 = 屏幕/逻辑坐标，与 ui 相机一致）
		var mx:Float = -10000.0;
		var my:Float = -10000.0;
		var tp = TouchUtil.touch;
		if (tp != null)
		{
			var p = tp.getScreenPosition();
			mx = p.x;
			my = p.y;
			p.put();
		}

		var pressed:Bool = TouchUtil.pressed;
		var justReleased:Bool = TouchUtil.justReleased;

		// --- 推进 tween（0.2s 指数 ease-out；按压 0.12s）---
		var dz:Float = elapsed / 0.2;
		if (FLp < 1.0)
		{
			FLp += dz;
			if (FLp >= 1.0) { FLp = 1.0; FL = FLt; }
			else FL = FLs + (FLt - FLs) * eo(FLp);
		}
		if (DIRp < 1.0)
		{
			DIRp += dz;
			if (DIRp >= 1.0) { DIRp = 1.0; DIR = DIRt; }
			else DIR = DIRs + (DIRt - DIRs) * eo(DIRp);
		}
		if (CATKp < 1.0)
		{
			CATKp += dz;
			if (CATKp >= 1.0) { CATKp = 1.0; CATK = CATKt; }
			else CATK = CATKs + (CATKt - CATKs) * eo(CATKp);
		}
		if (HHp < 1.0)
		{
			HHp += dz;
			if (HHp >= 1.0) { HHp = 1.0; HH = HHt; }
			else HH = HHs + (HHt - HHs) * eo(HHp);
		}
		if (psCp < 1.0)
		{
			psCp += elapsed / 0.12;
			if (psCp >= 1.0) { psCp = 1.0; psScale = psCt; }
			else psScale = psCs + (psCt - psCs) * eo(psCp);
		}
		if (pressId != "")
		{
			scaleBtn(pressId, psScale);
			if (psCt == 1.0 && psCp >= 1.0)
			{
				scaleBtn(pressId, 1.0);
				pressId = "";
			}
		}
		// SIZE 长按连发（按下时已立即 ±5；按住 0.30s 后开始加速连发）
		if (pressed && holdBtn > 0)
		{
			holdT += elapsed;
			if (holdT >= holdNext)
			{
				changeSize(holdBtn == 1 ? -1 : 1, true);
				holdInt *= 0.82;
				if (holdInt < 0.045) holdInt = 0.045;
				holdNext = holdT + holdInt;
			}
		}
		else if (!pressed)
		{
			holdBtn = 0;
		}

		layoutAll();
		updateScr(elapsed);

		// --- 按下开始 ---
		if (pressed && !prevP)
		{
			slide = -1;
			dragC = false;
			draggingPanel = false;
			dsx = mx;
			dsy = my;
			if (my >= panelY + 60 && my <= panelY + 104 && mx >= panelX && mx <= panelX + 460)
			{
				dragC = true;
				dox = mx - panelX;
				doy = my - panelY;
			}
			else
			{
				slide = hitSlider(mx, my);
				if (slide <= 0)
				{
					var hid:String = hitBtn(mx, my);
					if (hid != "")
					{
						pressId = hid;
						psCs = psScale;
						psCt = 0.85;
						psCp = 0.0;
						holdBtn = 0;
						// SIZE：按下立即 ±5；记录长按起点（0.30s 后连发）
						if (hid == "sizeM")
						{
							holdBtn = 1;
							changeSize(-1);
							holdT = 0.0; holdInt = 0.12; holdNext = 0.30;
						}
						else if (hid == "sizeP")
						{
							holdBtn = 2;
							changeSize(1);
							holdT = 0.0; holdInt = 0.12; holdNext = 0.30;
						}
					}
				}
			}
		}
		if (pressed && dragC && !draggingPanel)
		{
			if (Math.abs(mx - dsx) > 4 || Math.abs(my - dsy) > 4) draggingPanel = true;
		}
		if (pressed && draggingPanel)
		{
			var npx:Float = FlxMath.bound(mx - dox, 0, FlxG.width - 460);
			var npy:Float = FlxMath.bound(my - doy, 0, FlxG.height - 504);
			shiftAll(npx - panelX, npy - panelY);
			panelX = npx;
			panelY = npy;
			OX = panelX + 60;
			OY = panelY + 60;
			layoutAll();
		}
		if (pressed && slide > 0)
		{
			var v:Int = Std.int(FlxMath.bound(Math.round((mx - (OX + 130)) / 120 * 100), 0, 100));
			if (slide == 1) VIDLE = v; else VPRESS = v;
			Options.hitboxAlphaIdle = VIDLE;
			Options.hitboxAlphaPressed = VPRESS;
			applyCurrentAlpha();
		}

		// --- 松开：点击判定 ---
		if (justReleased)
		{
			if (pressId != "")
			{
				psCs = psScale;
				psCt = 1.0;
				psCp = 0.0;
			}
			if (draggingPanel)
			{
				draggingPanel = false;
				dragC = false;
				slide = -1;
				prevP = pressed;
				updateButtonEditing();
				return;
			}
			slide = -1;

			if (mx >= OX + 290 && mx <= OX + 326 && my >= OY + 6 && my <= OY + 42)
			{
				FOLDED = !FOLDED;
				syncAnim();
				prevP = pressed;
				updateButtonEditing();
				return;
			}
			if ((mx >= OX + 8 && mx <= OX + 50 && my >= OY + 46 && my <= OY + 88)
				|| (mx >= OX + 286 && mx <= OX + 328 && my >= OY + 46 && my <= OY + 88))
			{
				switchCategory();
				prevP = pressed;
				updateButtonEditing();
				return;
			}

			var drop:Float = 44.0 * (1.0 - DIR);
			var fldY:Float = 136.0;
			var expYb:Float = 330.0 - drop;
			if (CAT == 0) { fldY = 90.0; expYb = 198.0; }
			var ay:Float = OY + fldY + (expYb - fldY) * FL;
			for (i in 0...3)
			{
				var bx:Float = OX + 18 + i * 104;
				if (mx >= bx && mx <= bx + 96 && my >= ay && my <= ay + 38)
				{
					if (i == 0) { exitAndSave(); prevP = pressed; return; }
					if (i == 1) { doReset(); prevP = pressed; updateButtonEditing(); return; }
					if (i == 2) { exitAndSave(); prevP = pressed; return; }
				}
			}

			if (CAT == 1)
			{
				for (i in 0...3)
				{
					var sx2:Float = OX + 14 + i * segW;
					if (mx >= sx2 && mx <= sx2 + segW && my >= OY + 94 && my <= OY + 128)
					{
						selectPreset(i);
						prevP = pressed;
						updateButtonEditing();
						return;
					}
				}
			}

			// SCREEN 条两类别共有（点击立即切换 + 缩放脉冲）
			var scrClickY:Float = OY + 282.0 - drop;
			if (CAT == 0) scrClickY = OY + 244.0;
			if (FL > 0.5 && mx >= OX + 14 && mx <= OX + 326 && my >= scrClickY && my <= scrClickY + 34)
			{
				cycleScreenMode();
				prevP = pressed;
				updateButtonEditing();
				return;
			}

			if (CAT == 1 && FL > 0.5)
			{
				if (DIR > 0.5)
				{
					for (i in 0...4)
					{
						var dx2:Float = OX + 90 + i * 42;
						if (mx >= dx2 && mx <= dx2 + 34 && my >= OY + 136 && my <= OY + 170)
						{
							if (i == 0) nudge(-2, 0);
							else if (i == 1) nudge(0, 2);
							else if (i == 2) nudge(0, -2);
							else nudge(2, 0);
							prevP = pressed;
							updateButtonEditing();
							return;
						}
					}
				}
			}

			if (CAT == 0 && FL * (1.0 - CATK) > 0.5
				&& mx >= OX + 14 && mx <= OX + 326 && my >= OY + 156 && my <= OY + 190)
			{
				cycleHitboxStyle();
				prevP = pressed;
				updateButtonEditing();
				return;
			}
		}

		prevP = pressed;

		updateButtonEditing();
	}

	/** Free 模式下编辑触控按钮（选中/拖动/点空白取消） */
	function updateButtonEditing():Void
	{
		if (options[curOption] == 'Pad-Custom' || options[curOption] == 'Pad-Extra')
			handleButtonEditing();
	}

	/** 触控点是否落在悬浮窗上（含上下阴影的三段完整高度；点面板不取消选中） */
	function isOnPanel():Bool
	{
		if (!MODERN_UI || panelTop == null) return false;
		var tp = TouchUtil.touch;
		if (tp == null) return false;
		var p = tp.getScreenPosition();
		var ok:Bool = p.x >= panelX && p.x <= panelX + 460 && p.y >= panelY && p.y <= panelY + HH + 120.0;
		p.put();
		return ok;
	}

	/** 选中按钮的边框跟随 */
	function updateSelBorder():Void
	{
		if (selBorder == null) return;
		if (sizedButton == null || !sizedButton.visible)
		{
			selBorder.visible = false;
			return;
		}
		selBorder.visible = true;
		var w:Float = sizedButton.width + 10;
		var h:Float = sizedButton.height + 10;
		selBorder.scale.set(w / selBorder.frameWidth, h / selBorder.frameHeight);
		selBorder.setPosition(sizedButton.x - 5, sizedButton.y - 5);
	}

	/** 把 IDLE/PRESSED 透明度立刻应用到当前布局的按钮（不用再点一次） */
	function applyCurrentAlpha():Void
	{
		if (control == null || control.touchPad == null) return;

		var idleA:Float = FlxMath.bound(Options.hitboxAlphaIdle / 100, 0, 1);

		control.touchPad.forEachAlive((b:TouchButton) ->
		{
			if (b == null) return;
			// 编辑界面里保持可见，至少 0.45，方便操作
			b.alpha = Math.max(idleA, 0.45);
		});
	}

	/** 微调选中按钮的位置 */
	function nudge(dx:Float, dy:Float):Void
	{
		if (sizedButton == null) return;
		sizedButton.x += dx;
		sizedButton.y += dy;
		sizedButton.centerBounds();
		updatePosText();
	}

	function updateLegacy(elapsed:Float):Void
	{
		checkArrowButton(leftArrow, () -> changeOption(-1));
		checkArrowButton(rightArrow, () -> changeOption(1));

		if (options[curOption] == 'Pad-Custom' || options[curOption] == 'Pad-Extra')
			handleButtonEditing();

		tweenieShit += 180 * elapsed;
	}

	/**
	 * 长按穿透：UI 面板盖住按钮时，按住 0.8 秒选中下面的按钮。
	 * 单击仍然正常操作 UI。
	 */

	/** 按屏幕坐标找最上层的触控按钮 */
	function pickButtonAtPoint(x:Float, y:Float):TouchButton
	{
		if (control == null || control.touchPad == null) return null;

		var best:TouchButton = null;
		var bestPrio:Int = -1;

		control.touchPad.forEachAlive((b:TouchButton) ->
		{
			if (b == null || !b.visible || !b.active) return;
			var bp = b.getScreenPosition(null, ui);
			var hit:Bool = x >= bp.x && x <= bp.x + b.width && y >= bp.y && y <= bp.y + b.height;
			bp.put();
			if (!hit) return;
			var p:Int = priorityOf(b);
			if (p > bestPrio)
			{
				bestPrio = p;
				best = b;
			}
		});
		return best;
	}

	/** 拖动靠近顶部/底部时，对应面板先快后慢让开 */

	/**
	 * 左下（SIZE）往左移出、右下（SCREEN）往右移出，两者互不影响，
	 * 松手各自用同样的先快后慢曲线回来。
	 */

	/** 导航栏和它的三个按钮是一体的，必须一起移动 */



	/**
	 * 按钮被底部面板/顶栏盖住时，在面板之上画一个半透明圆环提示：
	 * 圈明显、中间暗淡，告诉玩家"真正的按钮在 UI 底下"。
	 */


	// ---------------------------------------------------------------- 按钮编辑
	function handleButtonEditing():Void
	{
		if (buttonBinded)
		{
			if (TouchUtil.justReleased)
			{
				bindButton = null;
				buttonBinded = false;
			}
			else moveButton(TouchUtil.touch, bindButton);
		}
		else
		{
			var picked:TouchButton = pickButtonAt(TouchUtil.touch);
			if (picked != null && picked != sizedButton)
			{
				sizedButton = picked;
				syncSelectedData();
				if (TouchUtil.justPressed) beginDrag(TouchUtil.touch, picked);
			}
			else if (picked == null && TouchUtil.justPressed)
			{
				// 点空白处取消选中；点面板本身不取消
				var onPanel:Bool = isOnPanel();
				if (!onPanel && sizedButton != null)
				{
					sizedButton = null;
					updateSelBorder();
				}
			}
		}
	}

	function pickButtonAt(touch:FlxTouch):TouchButton
	{
		if (control == null || control.touchPad == null || touch == null) return null;

		var best:TouchButton = null;
		var bestPrio:Int = -1;

		control.touchPad.forEachAlive((b:TouchButton) ->
		{
			if (b == null || !b.visible || !b.active) return;
			if (!overlaps(touch, b)) return;
			var p:Int = priorityOf(b);
			if (p > bestPrio)
			{
				bestPrio = p;
				best = b;
			}
		});
		return best;
	}

	inline function priorityOf(b:TouchButton):Int
	{
		var tag:String = b.tag == null ? '' : b.tag.toUpperCase();
		return switch (tag)
		{
			case 'UP': 100;
			case 'LEFT': 90;
			case 'RIGHT': 80;
			case 'S': 70;
			case 'G': 60;
			default: 50;
		};
	}

	function overlaps(touch:FlxTouch, b:TouchButton):Bool
	{
		var tp = touch.getScreenPosition();
		var bp = b.getScreenPosition(null, ui);
		var ok:Bool = tp.x >= bp.x && tp.x <= bp.x + b.width && tp.y >= bp.y && tp.y <= bp.y + b.height;
		tp.put();
		bp.put();
		return ok;
	}

	function beginDrag(touch:FlxTouch, button:TouchButton):Void
	{
		var tp = touch.getScreenPosition();
		dragOffsetX = button.x - tp.x;
		dragOffsetY = button.y - tp.y;
		tp.put();
		bindButton = button;
		buttonBinded = true;
	}

	function moveButton(touch:FlxTouch, button:TouchButton):Void
	{
		if (touch == null || button == null) return;
		var tp = touch.getScreenPosition();
		button.x = tp.x + dragOffsetX;
		button.y = tp.y + dragOffsetY;
		tp.put();
		button.centerBounds();
		updatePosText();
	}

	// ---------------------------------------------------------------- 大小
	/** 把选中按钮的数据同步到面板显示 */
	function syncSelectedData():Void
	{
		refreshSizeLabel();
		updateSelBorder();
	}

	function currentSizeFactor():Float
	{
		var btn:TouchButton = sizedButton;
		if (btn == null && control != null && control.touchPad != null)
		{
			control.touchPad.forEachAlive((b:TouchButton) ->
			{
				if (btn == null && b != null) btn = b;
			});
		}
		if (btn == null) return 1;
		var base:Float = TouchPad.getDefaultButtonScale();
		return base <= 0 ? 1 : btn.scale.x / base;
	}

	function changeSize(dir:Int, silent:Bool = false):Void
	{
		var modeName:String = options[curOption];
		var isPreset:Bool = (modeName == 'Pad-Left' || modeName == 'Pad-Right');

		if (!isPreset && sizedButton == null) return;

		var f:Float = FlxMath.bound(currentSizeFactor() + 0.05 * dir, 0.5, 2.0);
		var target:Float = TouchPad.getDefaultButtonScale() * f;

		if (isPreset)
		{
			// 预设模式：改大小 = 改所有按钮
			if (control != null && control.touchPad != null)
				control.touchPad.forEachAlive(function(b:TouchButton) applyButtonScale(b, target));
		}
		else
		{
			// 自由模式：只改选中的
			applyButtonScale(sizedButton, target);
		}

		refreshSizeLabel();
		if (!silent) FlxG.sound.play(Paths.sound('menu/scroll'));
	}

	function applyButtonScale(b:TouchButton, s:Float):Void
	{
		// 以中心为基准缩放
		var cx:Float = b.x + b.width * 0.5;
		var cy:Float = b.y + b.height * 0.5;
		b.scale.set(s, s);
		b.updateHitbox();
		if (b.label != null) b.updateLabelPosition();
		b.x = cx - b.width * 0.5;
		b.y = cy - b.height * 0.5;
		b.centerBounds();
	}

	function refreshSizeLabel():Void
	{
		if (sizeTxt == null) return;
		sizeTxt.text = Math.round(currentSizeFactor() * 100) + '%';
	}

	// ---------------------------------------------------------------- 屏幕模式
	function cycleScreenMode():Void
	{
		if (scrTxt == null) return;
		var idx:Int = SCREEN_ORDER.indexOf(MobileData.screenMode);
		if (idx < 0) idx = 0;
		idx = (idx + 1) % SCRNAMES.length;
		MobileData.screenMode = SCREEN_ORDER[idx];
		SCRMODE = idx;
		SCRFULL = "SCREEN: " + SCRNAMES[idx];
		scrTxt.text = SCRFULL;
		SCRP = 0.0;
		FlxG.sound.play(Paths.sound('menu/scroll'));
	}

	// ---------------------------------------------------------------- 退出
	override function close():Void
	{
		super.close();
	}

	/** 切换"画面铺满整个窗口"，让触控层能覆盖黑边区域 */
	function applyFullWindow(on:Bool):Void
	{
		var sm = funkin.backend.system.Main.scaleMode;
		if (sm == null) return;
		try
		{
			Reflect.setProperty(sm, 'fillScreen', on);
		}
		catch (e:Dynamic) {}
	}

	function exitAndSave():Void
	{
		if (control != null && control.touchPad != null && options[curOption].toLowerCase().contains('pad'))
			control.touchPad.setExtrasDefaultPos();

		MobileData.mode = curOption;
		if (options[curOption] == 'Pad-Custom' && control != null && control.touchPad != null)
			MobileData.setTouchPadCustom(control.touchPad);

		FlxG.mouse.visible = false;
		MobileData.forcedMode = null;
		close();
		PlayState.qqqeb = false;
	}

	// ---------------------------------------------------------------- 选项
	function changeControls(?type:Int)
	{
		if (type == null) type = curOption;
		if (control != null) control.destroy();
		if (members.contains(control)) remove(control);
		control = new MobileControls(type);
		add(control);
		control.cameras = [ui];
		sizedButton = null;
		refreshSizeLabel();
	}

	/** 把 options 顺序映射到 4 个按钮：Hitbox / Pad-Left / Pad-Right / Pad-Custom */
	/** 当前预设索引：0=Pad-Left 1=Pad-Right 2=Pad-Custom */
	function padModeIndex():Int
	{
		var name:String = options[curOption];
		if (name == 'Pad-Left') return 0;
		if (name == 'Pad-Right') return 1;
		return 2;
	}

	function curModeIndex():Int
	{
		var name:String = options[curOption];
		if (name == 'Hitbox') return 0;
		if (name == 'Pad-Left') return 1;
		if (name == 'Pad-Right') return 2;
		return 3; // Pad-Custom
	}

	function changeOption(change:Int)
	{
		FlxG.sound.play(Paths.sound('menu/scroll'));
		curOption += change;
		if (curOption < 0) curOption = options.length - 1;
		if (curOption >= options.length) curOption = 0;

		if (MODERN_UI && dots.length > 0)
		{
			for (i in 0...dots.length) dots[i].color = (i == curOption) ? C_CYAN : 0xFF22304A;
		}

		changeControls();
		updatePosText();
		setOptionText();
	}

	function setOptionText():Void
	{
		if (itemText == null) return;
		itemText.text = options[curOption].replace('-', ' ');
		if (!MODERN_UI) itemText.updateHitbox();
	}

	function updatePosText()
	{
		if (positionText == null) return;
		var optionName = options[curOption];
		if (optionName == 'Pad-Custom' || optionName == 'Pad-Extra')
		{
			positionText.visible = positionTextBg.visible = true;
			if (optionName == 'Pad-Custom')
				positionText.text = 'LEFT X: ${control.touchPad.buttonLeft.x} - Y: ${control.touchPad.buttonLeft.y}\nDOWN X: ${control.touchPad.buttonDown.x} - Y: ${control.touchPad.buttonDown.y}\n\nUP X: ${control.touchPad.buttonUp.x} - Y: ${control.touchPad.buttonUp.y}\nRIGHT X: ${control.touchPad.buttonRight.x} - Y: ${control.touchPad.buttonRight.y}';
			else
				positionText.text = 'S X: ${control.touchPad.buttonExtra.x} - Y: ${control.touchPad.buttonExtra.y}\n\n\n\nG X: ${control.touchPad.buttonExtra2.x} - Y: ${control.touchPad.buttonExtra2.y}';
			positionText.setPosition(0, (((positionTextBg.height - positionText.height) / 2) + positionTextBg.y));
		}
		else positionText.visible = positionTextBg.visible = false;
	}

	function checkArrowButton(button:FlxSprite, func:Void->Void)
	{
		if (TouchUtil.overlaps(button, ui))
		{
			if (TouchUtil.pressed) button.animation.play('press');
			if (TouchUtil.justPressed)
			{
				if (options[curOption] == "Pad-Extra" && control.touchPad != null)
					control.touchPad.setExtrasDefaultPos();
				func();
			}
		}
		if (TouchUtil.justReleased && button.animation.curAnim != null && button.animation.curAnim.name == 'press')
			button.animation.play('idle');
		if (FlxG.keys.justPressed.LEFT && button == leftArrow || FlxG.keys.justPressed.RIGHT && button == rightArrow)
			func();
	}
}
#end
