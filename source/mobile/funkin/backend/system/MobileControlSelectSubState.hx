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
	static inline var C_BG:Int = 0xFF070B12;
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

	var options:Array<String> = ['Pad-Right', 'Pad-Left', 'Pad-Custom', 'Hitbox'];
	var control:MobileControls;
	var ui:FlxCamera;
	var curOption:Int = MobileData.mode;

	// ===== 原有动画组件（保留）=====
	var bg:FlxBackdrop;
	var leftArrow:FlxSprite;
	var rightArrow:FlxSprite;
	var itemText:FlxText;
	var positionText:FlxText;
	var positionTextBg:FlxSprite;
	var reset:UIButton;
	var tweenieShit:Float = 0;

	// ===== 悬浮窗 =====
	var panelBg:FlxSprite;
	var panelTitle:FlxText;
	var panelItems:Array<Dynamic> = [];
	var panelX:Float = 0;
	var panelY:Float = 0;
	var panelDragging:Bool = false;
	var panelGrabX:Float = 0;
	var panelGrabY:Float = 0;
	var nudgeL:FlxSprite;
	var nudgeU:FlxSprite;
	var nudgeD:FlxSprite;
	var nudgeR:FlxSprite;

	// ===== 新扁平 UI =====
	var bgTint:FlxSprite;
	var topBar:FlxSprite;
	var titleA:FlxText;
	var titleB:FlxText;
	var backBg:FlxSprite;
	var backText:FlxText;
	var resetBg:FlxSprite;
	var resetTxt:FlxSprite;
	var saveBg:FlxSprite;
	var saveTxt:FlxSprite;
	var arrowL:FlxSprite;
	var arrowR:FlxSprite;
	var arrowLTxt:FlxText;
	var arrowRTxt:FlxText;
	var dots:Array<FlxSprite> = [];
	var selHalo:FlxSprite;
	var sizeBg:FlxSprite;
	var sizeLabel:FlxText;
	var minusBg:FlxSprite;
	var plusBg:FlxSprite;
	var minusTxt:FlxText;
	var plusTxt:FlxText;
	var screenBg:FlxSprite;
	var screenLabel:FlxText;
	var screenValue:FlxText;
	var hint:FlxText;

	// ===== 被面板遮挡时的半透明轮廓提示 =====
	var leftObj:Array<FlxSprite>;
	var rightObj:Array<FlxSprite>;
	var leftBase:Map<Int, Float> = new Map();
	var rightBase:Map<Int, Float> = new Map();

	var ghostLayer:FlxTypedGroup<FlxSprite>;
	var ghosts:Array<FlxSprite> = [];

	// ===== 长按穿透 / 面板让开 =====
	var holdTime:Float = 0;
	var holdingUI:Bool = false;
	var holdX:Float = 0;
	var holdY:Float = 0;
	var panelsTucked:Bool = false;
	var topTucked:Bool = false;
	var leftTucked:Bool = false;
	var rightTucked:Bool = false;
	var topYBase:Map<FlxSprite, Float> = new haxe.ds.ObjectMap<FlxSprite, Float>();

	// ===== 拖动 =====
	var dragOffsetX:Float = 0;
	var dragOffsetY:Float = 0;
	var buttonBinded:Bool = false;
	var bindButton:TouchButton;
	var sizedButton:TouchButton;

	static inline var PANEL_WIDTH:Float = 620;

	public function new()
	{
		super();

		PlayState.qqqeb = true;

		// 注意：不要用 fillScreen（它会把画面放大、抹掉黑边，看起来很丑）。
		// 画面保持原比例 + 左右黑边，需要出黑边的元素由 OpenFL 层单独绘制。

		buildBackground();

		FlxG.mouse.visible = !FlxG.onMobile;

		ui = new FlxCamera();
		ui.bgColor.alpha = 0;
		ui.alpha = 0;
		FlxG.cameras.add(ui, false);

		if (MODERN_UI) buildModernUI();
		else buildLegacyUI();

		changeOption(0);
	}

	// ---------------------------------------------------------------- 背景
	function buildBackground():Void
	{
		if (MODERN_UI)
		{
			bgTint = new FlxSprite(0, 0).makeGraphic(FlxG.width, FlxG.height, C_BG);
			add(bgTint);

			bg = new FlxBackdrop(FlxGridOverlay.createGrid(64, 64, 128, 128, true, 0x1C2434, 0x141A26));
			// 背景往右下角滚
			bg.velocity.set(18, 18);
		}
		else
		{
			// 原动画：彩色随机网格（完整保留）
			bg = new FlxBackdrop(FlxGridOverlay.createGrid(80, 80, 160, 160, true,
				FlxColor.fromRGB(FlxG.random.int(0, 255), FlxG.random.int(0, 255), FlxG.random.int(0, 255)),
				FlxColor.fromRGB(FlxG.random.int(0, 255), FlxG.random.int(0, 255), FlxG.random.int(0, 255))));
			bg.velocity.set(40, 40);
		}

		bg.alpha = 0;
		bg.antialiasing = Options.antialiasing;
		FlxTween.tween(bg, {alpha: MODERN_UI ? 0.85 : 0.45}, 0.3, {
			ease: FlxEase.quadOut,
			onComplete: (twn:FlxTween) -> FlxTween.tween(ui, {alpha: 1}, 0.2, {ease: FlxEase.circOut})
		});
		add(bg);
	}

	// ---------------------------------------------------------------- 现代 UI
	// ================================================================
	// 悬浮窗式 UI：整块面板可以拖走，不再有"UI 挡住按钮"的问题
	// ================================================================
	function buildModernUI():Void
	{
		var font:String = Paths.font("Roboto-Regular.ttf");
		var PW:Int = 340;
		var PH:Int = 300;
		panelX = FlxG.width - PW - 24;
		panelY = FlxG.height - PH - 24;

		panelBg = MobileUIStyle.roundRectSprite(PW, PH, 16, 0xF00E1420);
		panelBg.cameras = [ui];
		add(panelBg);

		// 标题（拖动区）
		panelTitle = new FlxText(0, 0, PW - 20, "MOBILE CONTROLS", 18);
		panelTitle.setFormat(font, 18, C_CYAN, FlxTextAlign.LEFT);
		panelTitle.cameras = [ui];
		add(panelTitle);

		// 选项行
		arrowL = MobileUIStyle.roundRectSprite(30, 30, 8, C_BTN);
		arrowL.cameras = [ui]; add(arrowL);
		arrowLTxt = new FlxText(0, 0, 30, "\u2039", 20);
		arrowLTxt.setFormat(font, 20, C_MUTED, FlxTextAlign.CENTER);
		arrowLTxt.cameras = [ui]; add(arrowLTxt);

		itemText = new FlxText(0, 0, PW - 100, "", 22);
		itemText.setFormat(font, 22, C_TEXT, FlxTextAlign.CENTER);
		itemText.cameras = [ui]; add(itemText);

		arrowR = MobileUIStyle.roundRectSprite(30, 30, 8, C_BTN);
		arrowR.cameras = [ui]; add(arrowR);
		arrowRTxt = new FlxText(0, 0, 30, "\u203A", 20);
		arrowRTxt.setFormat(font, 20, C_MUTED, FlxTextAlign.CENTER);
		arrowRTxt.cameras = [ui]; add(arrowRTxt);

		// 位置微调行
		nudgeL = makeBtn("\u2190"); nudgeU = makeBtn("\u2191");
		nudgeD = makeBtn("\u2193"); nudgeR = makeBtn("\u2192");

		// SIZE 行
		minusBg = MobileUIStyle.roundRectSprite(34, 34, 9, C_BTN);
		minusBg.cameras = [ui]; add(minusBg);
		minusTxt = new FlxText(0, 0, 34, "\u2212", 20);
		minusTxt.setFormat(font, 20, C_TEXT, FlxTextAlign.CENTER);
		minusTxt.cameras = [ui]; add(minusTxt);

		sizeLabel = new FlxText(0, 0, 100, "100%", 18);
		sizeLabel.setFormat(font, 18, C_TEXT, FlxTextAlign.CENTER);
		sizeLabel.cameras = [ui]; add(sizeLabel);

		plusBg = MobileUIStyle.roundRectSprite(34, 34, 9, C_BTN);
		plusBg.cameras = [ui]; add(plusBg);
		plusTxt = new FlxText(0, 0, 34, "+", 20);
		plusTxt.setFormat(font, 20, C_TEXT, FlxTextAlign.CENTER);
		plusTxt.cameras = [ui]; add(plusTxt);

		// SCREEN 行
		screenBg = MobileUIStyle.roundRectSprite(PW - 40, 40, 10, C_BTN);
		screenBg.cameras = [ui]; add(screenBg);
		screenValue = new FlxText(0, 0, PW - 40, "SCREEN: WINDOW", 15);
		screenValue.setFormat(font, 15, C_CYAN, FlxTextAlign.CENTER);
		screenValue.cameras = [ui]; add(screenValue);

		// 底部三个按钮
		var bw:Int = 96;
		saveBg = MobileUIStyle.roundRectSprite(bw, 38, 9, 0xFF1B4B2E);
		saveBg.cameras = [ui]; add(saveBg);
		saveTxt = new FlxText(0, 0, bw, "SAVE", 15);
		saveTxt.setFormat(font, 15, C_GREEN, FlxTextAlign.CENTER);
		saveTxt.cameras = [ui]; add(saveTxt);

		resetBg = MobileUIStyle.roundRectSprite(bw, 38, 9, 0xFF4B2E1B);
		resetBg.cameras = [ui]; add(resetBg);
		resetTxt = new FlxText(0, 0, bw, "RESET", 15);
		resetTxt.setFormat(font, 15, C_AMBER, FlxTextAlign.CENTER);
		resetTxt.cameras = [ui]; add(resetTxt);

		backBg = MobileUIStyle.roundRectSprite(bw, 38, 9, 0xFF4B1B22);
		backBg.cameras = [ui]; add(backBg);
		backText = new FlxText(0, 0, bw, "EXIT", 15);
		backText.setFormat(font, 15, C_PINK, FlxTextAlign.CENTER);
		backText.cameras = [ui]; add(backText);

		buildPanelList();
		layoutPanel();

		// 抗锯齿
		for (o in panelItems)
			if (o != null) Reflect.setProperty(o, "antialiasing", true);
	}

	function makeBtn(ch:String):FlxSprite
	{
		var b = MobileUIStyle.roundRectSprite(34, 34, 9, C_BTN);
		b.cameras = [ui]; add(b);
		return b;
	}

	/** 面板里所有元素，移动面板时一起动 */
	function buildPanelList():Void
	{
		panelItems = [panelBg, panelTitle, arrowL, arrowLTxt, itemText, arrowR, arrowRTxt,
			nudgeL, nudgeU, nudgeD, nudgeR, minusBg, minusTxt, sizeLabel, plusBg, plusTxt,
			screenBg, screenValue, saveBg, saveTxt, resetBg, resetTxt, backBg, backText];
	}

	/** 按 panelX/panelY 摆放所有元素 */
	function layoutPanel():Void
	{
		var PW:Int = 340;
		var px:Float = panelX;
		var py:Float = panelY;

		panelBg.setPosition(px, py);
		panelTitle.setPosition(px + 16, py + 12);

		arrowL.setPosition(px + 16, py + 48);
		arrowLTxt.setPosition(px + 16, py + 48 + 3);
		itemText.setPosition(px + 52, py + 50);
		arrowR.setPosition(px + PW - 46, py + 48);
		arrowRTxt.setPosition(px + PW - 46, py + 48 + 3);

		// 微调四键：一个小十字
		var cx:Float = px + PW * 0.5 - 18;
		nudgeU.setPosition(cx, py + 92);
		nudgeL.setPosition(cx - 26, py + 130);
		nudgeR.setPosition(cx + 26, py + 130);
		nudgeD.setPosition(cx, py + 168);

		minusBg.setPosition(px + 20, py + 214);
		minusTxt.setPosition(px + 20, py + 217);
		sizeLabel.setPosition(px + 60, py + 218);
		plusBg.setPosition(px + 168, py + 214);
		plusTxt.setPosition(px + 168, py + 217);

		screenBg.setPosition(px + 20, py + 254);
		screenValue.setPosition(px + 20, py + 264);
	}



	// ---------------------------------------------------------------- 旧 UI（原样保留）
	function buildLegacyUI():Void
	{
		itemText = new FlxText(0, 60, FlxG.width, '');
		itemText.setFormat(Paths.font('vcr.ttf'), 32, FlxColor.WHITE, FlxTextAlign.LEFT);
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
		positionText.setFormat(Paths.font("vcr.ttf"), 18, FlxColor.WHITE, FlxTextAlign.LEFT);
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
		exit.label.setFormat(Paths.font('vcr.ttf'), 28, FlxColor.WHITE, FlxTextAlign.CENTER);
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
		reset.label.setFormat(Paths.font('vcr.ttf'), 28, FlxColor.WHITE, FlxTextAlign.CENTER);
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
		var tapped:Bool = TouchUtil.justPressed;

		// --- 拖动悬浮窗（按住标题栏）---
		if (tapped && overlapsUI(panelTitle))
		{
			panelDragging = true;
			var tp = TouchUtil.touch;
			if (tp != null)
			{
				var p = tp.getScreenPosition();
				panelGrabX = p.x - panelX;
				panelGrabY = p.y - panelY;
				p.put();
			}
		}

		if (panelDragging && TouchUtil.pressed)
		{
			var tp2 = TouchUtil.touch;
			if (tp2 != null)
			{
				var p2 = tp2.getScreenPosition();
				panelX = FlxMath.bound(p2.x - panelGrabX, 0, FlxG.width - 340);
				panelY = FlxMath.bound(p2.y - panelGrabY, 0, FlxG.height - 300);
				p2.put();
				layoutPanel();
			}
		}

		if (TouchUtil.justReleased) panelDragging = false;

		// --- 点击各个控件 ---
		if (tapped)
		{
			if (overlapsUI(backBg)) { exitAndSave(); return; }
			if (overlapsUI(resetBg)) { resetLayout(); return; }
			if (overlapsUI(saveBg)) { exitAndSave(); return; }
			if (overlapsUI(arrowL)) changeOption(-1);
			if (overlapsUI(arrowR)) changeOption(1);
			if (overlapsUI(minusBg)) changeSize(-1);
			if (overlapsUI(plusBg)) changeSize(1);
			if (overlapsUI(screenBg)) cycleScreenMode();
			if (overlapsUI(nudgeL)) nudge(-2, 0);
			if (overlapsUI(nudgeR)) nudge(2, 0);
			if (overlapsUI(nudgeU)) nudge(0, -2);
			if (overlapsUI(nudgeD)) nudge(0, 2);
		}

		// --- 拖动触控按钮 ---
		if (options[curOption] == 'Pad-Custom' || options[curOption] == 'Pad-Extra')
			handleButtonEditing();

		tweenieShit += 180 * elapsed;
	}

	/** 触控点是否落在某个 UI 元素上 */
	function overlapsUI(o:Dynamic):Bool
	{
		if (o == null) return false;
		var tp = TouchUtil.touch;
		if (tp == null) return false;
		var p = tp.getScreenPosition();
		var op = o.getScreenPosition(null, ui);
		var ok:Bool = p.x >= op.x && p.x <= op.x + o.width && p.y >= op.y && p.y <= op.y + o.height;
		p.put();
		op.put();
		return ok;
	}

	/** 微调选中按钮的位置 */
	function nudge(dx:Float, dy:Float):Void
	{
		if (sizedButton == null) return;
		sizedButton.x += dx;
		sizedButton.y += dy;
		sizedButton.centerBounds();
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
			if (picked != null)
			{
				sizedButton = picked;
				if (TouchUtil.justPressed) beginDrag(TouchUtil.touch, picked);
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
	function currentSizeFactor():Float
	{
		if (sizedButton == null) return 1;
		var b:Float = TouchPad.getDefaultButtonScale();
		return b <= 0 ? 1 : sizedButton.scale.x / b;
	}

	function changeSize(dir:Int):Void
	{
		if (sizedButton == null) return;
		var f:Float = FlxMath.bound(currentSizeFactor() + 0.05 * dir, 0.3, 2.0);
		applyButtonScale(sizedButton, TouchPad.getDefaultButtonScale() * f);
		refreshSizeLabel();
		FlxG.sound.play(Paths.sound('menu/scroll'));
	}

	function applyButtonScale(b:TouchButton, s:Float):Void
	{
		b.scale.set(s, s);
		b.updateHitbox();
		if (b.label != null) b.updateLabelPosition();
		b.centerBounds();
	}

	function refreshSizeLabel():Void
	{
		if (sizeLabel == null) return;
		sizeLabel.text = Math.round(currentSizeFactor() * 100) + '%';
	}

	// ---------------------------------------------------------------- 屏幕模式
	function cycleScreenMode():Void
	{
		MobileData.screenMode = (MobileData.screenMode + 1) % 3;
		if (screenValue != null)
			screenValue.text = ['WINDOW', '16:9', 'FULLSCREEN'][MobileData.screenMode];
		FlxG.sound.play(Paths.sound('menu/scroll'));
	}

	/** 重置当前触控布局到模板默认位置与大小 */
	function resetLayout():Void
	{
		FlxG.sound.play(Paths.sound('menu/cancel'));
		changeOption(0);
		MobileData.save.data.buttons = null;
		MobileData.save.flush();
		sizedButton = null;
		refreshSizeLabel();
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
		if (ghostLayer != null && members.contains(ghostLayer))
			insert(members.indexOf(ghostLayer), control);
		else add(control);
		control.cameras = [ui];
		sizedButton = null;
		refreshSizeLabel();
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
