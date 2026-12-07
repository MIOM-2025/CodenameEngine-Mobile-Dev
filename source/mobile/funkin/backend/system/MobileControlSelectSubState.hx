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
	function buildModernUI():Void
	{
		var W:Float = FlxG.width;
		var H:Float = FlxG.height;
		var font:String = Paths.font('Roboto-Regular.ttf');

		// 顶部条
		topBar = new FlxSprite(0, 0).makeGraphic(Std.int(W), Std.int(H * 0.16), C_PANEL);
		topBar.cameras = [ui];
		add(topBar);

		// 标题 MOBILE / CONTROLS
		titleA = new FlxText(Std.int(W * 0.024), Std.int(H * 0.062), 0, 'MOBILE ', 26);
		titleA.setFormat(font, 26, C_TEXT, FlxTextAlign.LEFT);
		titleA.updateHitbox();
		titleA.cameras = [ui];
		add(titleA);

		titleB = new FlxText(titleA.x + titleA.width, titleA.y, 0, 'CONTROLS', 26);
		titleB.setFormat(font, 26, C_CYAN, FlxTextAlign.LEFT);
		titleB.cameras = [ui];
		add(titleB);

		// 右上角返回：长条 + 文字 "‹ BACK"
		var bs:Int = 46;
		var bw:Int = 118;
		backBg = MobileUIStyle.roundRectSprite(bw, bs, 11, C_BTN);
		backBg.setPosition(W - bw - Std.int(W * 0.024), Std.int(H * 0.045));
		backBg.cameras = [ui];
		add(backBg);

		backText = new FlxText(0, 0, bw, '\u2039 BACK', 15);
		backText.setFormat(font, 15, C_MUTED, FlxTextAlign.CENTER);
		backText.setPosition(backBg.x, backBg.y + (bs - 20) * 0.5);
		backText.cameras = [ui];
		add(backText);

		// 重置 / 保存
		resetBg = MobileUIStyle.roundRectSprite(bs, bs, 11, C_BTN);
		resetBg.setPosition(backBg.x - bs - 10, backBg.y);
		resetBg.cameras = [ui];
		add(resetBg);

		resetTxt = MobileUIStyle.resetIcon(24, C_MUTED);
		resetTxt.setPosition(resetBg.x + (bs - 24) * 0.5, resetBg.y + (bs - 24) * 0.5);
		resetTxt.cameras = [ui];
		add(resetTxt);

		saveBg = MobileUIStyle.roundRectSprite(bs, bs, 11, C_BTN);
		saveBg.setPosition(resetBg.x - bs - 10, backBg.y);
		saveBg.cameras = [ui];
		add(saveBg);

		saveTxt = MobileUIStyle.checkIcon(24, C_MUTED);
		saveTxt.setPosition(saveBg.x + (bs - 24) * 0.5, saveBg.y + (bs - 24) * 0.5);
		saveTxt.cameras = [ui];
		add(saveTxt);

		// 选项条
		var midX:Float = W * 0.5;
		// 中间的选择文字改用普通文本（不再是位图字体）
		itemText = new FlxText(0, H * 0.20, W, '', 36);
		itemText.setFormat(font, 36, C_TEXT, FlxTextAlign.CENTER);
		itemText.cameras = [ui];
		add(itemText);

		var asz:Int = 38;
		arrowL = makeArrowBtn(midX - PANEL_WIDTH * 0.5, H * 0.205, asz);
		arrowLTxt = makeArrowGlyph(arrowL.x, arrowL.y, asz, '\u2039');
		arrowR = makeArrowBtn(midX + PANEL_WIDTH * 0.5 - asz, H * 0.205, asz);
		arrowRTxt = makeArrowGlyph(arrowR.x, arrowR.y, asz, '\u203A');

		// 圆点指示
		var n:Int = options.length;
		var dotTotal:Float = n * 12 - 6;
		for (i in 0...n)
		{
			var d = MobileUIStyle.circle(7, 0xFF22304A);
			d.setPosition(midX - dotTotal * 0.5 + i * 12, itemText.y + 52);
			d.cameras = [ui];
			add(d);
			dots.push(d);
		}

		// 选中光晕
		selHalo = MobileUIStyle.ring(110, 4, C_CYAN);
		selHalo.alpha = 0;
		selHalo.blend = BlendMode.ADD;
		selHalo.cameras = [ui];
		add(selHalo);

		// 底部：SIZE 面板
		sizeBg = MobileUIStyle.roundRectSprite(258, 58, 14, C_PANEL);
		sizeBg.setPosition(W * 0.024, H - 92);
		sizeBg.cameras = [ui];
		add(sizeBg);

		sizeLabel = new FlxText(0, 0, 150, 'SIZE 100%', 18);
		sizeLabel.setFormat(font, 18, C_TEXT, FlxTextAlign.CENTER);
		sizeLabel.setPosition(sizeBg.x + 54, sizeBg.y + 17);
		sizeLabel.cameras = [ui];
		add(sizeLabel);

		minusBg = MobileUIStyle.roundRectSprite(42, 42, 12, C_BTN);
		minusBg.setPosition(sizeBg.x + 8, sizeBg.y + 8);
		minusBg.cameras = [ui];
		add(minusBg);
		minusTxt = makeArrowGlyph(minusBg.x, minusBg.y, 42, '\u2212');

		plusBg = MobileUIStyle.roundRectSprite(42, 42, 12, C_BTN);
		plusBg.setPosition(sizeBg.x + 258 - 50, sizeBg.y + 8);
		plusBg.cameras = [ui];
		add(plusBg);
		plusTxt = makeArrowGlyph(plusBg.x, plusBg.y, 42, '+');

		// 底部：SCREEN 面板
		screenBg = MobileUIStyle.roundRectSprite(196, 58, 14, C_PANEL);
		screenBg.setPosition(W - 196 - W * 0.024, H - 92);
		screenBg.cameras = [ui];
		add(screenBg);

		screenLabel = new FlxText(0, 0, 160, 'SCREEN', 13);
		screenLabel.setFormat(font, 13, C_MUTED, FlxTextAlign.LEFT);
		screenLabel.setPosition(screenBg.x + 18, screenBg.y + 9);
		screenLabel.cameras = [ui];
		add(screenLabel);

		screenValue = new FlxText(0, 0, 160, '16:9', 18);
		screenValue.setFormat(font, 18, C_CYAN, FlxTextAlign.LEFT);
		screenValue.setPosition(screenBg.x + 18, screenBg.y + 27);
		screenValue.cameras = [ui];
		add(screenValue);

		// 底部提示
		hint = new FlxText(0, H - 26, W, 'DRAG TO MOVE  ·  TAP TO SELECT  ·  +/- SIZE  ·  SCREEN MODE', 11);
		hint.setFormat(font, 11, 0xFF41506B, FlxTextAlign.CENTER);
		hint.cameras = [ui];
		add(hint);

		// 轮廓提示层：永远在面板之上
		ghostLayer = new FlxTypedGroup<FlxSprite>();
		ghostLayer.cameras = [ui];
		add(ghostLayer);

		// 统一开启抗锯齿（文字和圆角边缘不再毛糙）
		var aaList:Array<Dynamic> = [topBar, titleA, titleB, backBg, backText, arrowL, arrowR, arrowLTxt, arrowRTxt,
			itemText, sizeBg, sizeLabel, minusBg, plusBg, minusTxt, plusTxt,
			screenBg, screenLabel, screenValue, hint, selHalo, resetBg, resetTxt, saveBg, saveTxt];
		for (d in dots) aaList.push(d);
		for (o in aaList)
		{
			if (o == null) continue;
			Reflect.setProperty(o, 'antialiasing', true);
		}
	}

	function makeArrowBtn(x:Float, y:Float, sz:Int):FlxSprite
	{
		var s = MobileUIStyle.roundRectSprite(sz, sz, 9, C_BTN);
		s.setPosition(x, y);
		s.cameras = [ui];
		add(s);
		return s;
	}

	function makeArrowGlyph(x:Float, y:Float, sz:Int, ch:String):FlxText
	{
		var t = new FlxText(0, 0, sz, ch, 20);
		t.setFormat(Paths.font('Roboto-Regular.ttf'), 20, C_MUTED, FlxTextAlign.CENTER);
		t.setPosition(x, y + (sz - 26) * 0.5);
		t.cameras = [ui];
		add(t);
		return t;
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

		if (tapped && TouchUtil.overlaps(backBg, ui))
		{
			FlxG.sound.play(Paths.sound('menu/cancel'));
			exitAndSave();
			return;
		}
		if (tapped && TouchUtil.overlaps(saveBg, ui))
		{
			exitAndSave();
			return;
		}
		if (tapped && TouchUtil.overlaps(resetBg, ui))
		{
			resetLayout();
			return;
		}
		if (tapped && TouchUtil.overlaps(arrowL, ui)) changeOption(-1);
		if (tapped && TouchUtil.overlaps(arrowR, ui)) changeOption(1);
		if (tapped && TouchUtil.overlaps(screenBg, ui)) cycleScreenMode();
		if (tapped && TouchUtil.overlaps(minusBg, ui)) changeSize(-1);
		if (tapped && TouchUtil.overlaps(plusBg, ui)) changeSize(1);

		if (options[curOption] == 'Pad-Custom' || options[curOption] == 'Pad-Extra')
			handleButtonEditing();

		updateLongPress(elapsed);
		updatePanelTuck();
		updateGhosts();
		updateHalo();
		tweenieShit += 180 * elapsed;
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
	function updateLongPress(elapsed:Float):Void
	{
		if (TouchUtil.justPressed)
		{
			var overUI:Bool = (sizeBg != null && TouchUtil.overlaps(sizeBg, ui))
				|| (screenBg != null && TouchUtil.overlaps(screenBg, ui));

			if (overUI)
			{
				holdingUI = true;
				holdTime = 0;
				var tp = TouchUtil.touch;
				if (tp != null)
				{
					var p = tp.getScreenPosition();
					holdX = p.x;
					holdY = p.y;
					p.put();
				}
			}
		}

		if (holdingUI && TouchUtil.pressed)
		{
			holdTime += elapsed;
			if (holdTime >= 0.5)
			{
				var b = pickButtonAtPoint(holdX, holdY);
				if (b != null)
				{
					sizedButton = b;
					refreshSizeLabel();
					panelsTucked = leftTucked = rightTucked = true;
					tuckPanels(true);
				}
				holdingUI = false;
			}
		}

		if (TouchUtil.justReleased)
		{
			if (holdingUI && panelsTucked)
			{
				panelsTucked = leftTucked = rightTucked = false;
				tuckPanels(false);
			}
			holdingUI = false;
			holdTime = 0;
		}
	}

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
	function updatePanelTuck():Void
	{
		if (!MODERN_UI || topBar == null) return;

		var dragging:Bool = buttonBinded && bindButton != null;
		var relY:Float = -1;
		if (dragging)
		{
			var bp = bindButton.getScreenPosition(null, ui);
			relY = (bp.y + bindButton.height * 0.5) / FlxG.height;
			bp.put();
		}

		var relX:Float = -1;
		if (dragging)
		{
			var bpx = bindButton.getScreenPosition(null, ui);
			relX = (bpx.x + bindButton.width * 0.5) / FlxG.width;
			bpx.put();
		}

		var wantTop:Bool = dragging && relY >= 0 && relY < 0.18;
		// 左下 / 右下互斥：按按钮在屏幕左右半边决定只躲哪一边
		var wantBottom:Bool = dragging && relY >= 0 && relY > 0.80;
		// 一次只能躲一边：看拖动中的按钮在屏幕左半还是右半
		var wantLeft:Bool = wantBottom && relX >= 0 && relX < 0.5;
		var wantRight:Bool = wantBottom && relX >= 0.5;

		if (wantTop != topTucked)
		{
			topTucked = wantTop;
			tuckTopBar(wantTop);
		}

		if (wantLeft != leftTucked)
		{
			leftTucked = wantLeft;
			tuckLeft(wantLeft);
		}
		if (wantRight != rightTucked)
		{
			rightTucked = wantRight;
			tuckRight(wantRight);
		}
	}

	/**
	 * 左下（SIZE）往左移出、右下（SCREEN）往右移出，两者互不影响，
	 * 松手各自用同样的先快后慢曲线回来。
	 */
	function tuckPanels(tuck:Bool):Void
	{
		if (!MODERN_UI || sizeBg == null) return;
		tuckLeft(tuck);
		tuckRight(tuck);
	}

	/** 导航栏和它的三个按钮是一体的，必须一起移动 */
	function tuckTopBar(tuck:Bool):Void
	{
		var offY:Float = tuck ? -(FlxG.height * 0.2) : 0;
		var barList:Array<Dynamic> = [topBar, titleA, titleB, resetBg, resetTxt, saveBg, saveTxt, backBg, backText];

		for (o in barList)
		{
			if (o == null) continue;

			if (o == topBar)
			{
				FlxTween.cancelTweensOf(o);
				FlxTween.tween(o, {y: tuck ? -topBar.height : 0}, 0.30, {ease: FlxEase.quartOut});
				continue;
			}

			if (!topYBase.exists(o))
				topYBase.set(o, o.y);
			var by:Float = topYBase.get(o);
			FlxTween.cancelTweensOf(o);
			FlxTween.tween(o, {y: by + offY}, 0.30, {ease: FlxEase.quartOut});
		}
	}

	function tuckLeft(tuck:Bool):Void
	{
		if (sizeBg == null) return;
		var off:Float = tuck ? -(sizeBg.width + 40) : 0;

		if (leftObj == null)
			leftObj = [sizeBg, minusBg, plusBg, sizeLabel, minusTxt, plusTxt];

		var i:Int = 0;
		for (o in leftObj)
		{
			if (o != null)
			{
				if (!leftBase.exists(i)) leftBase.set(i, o.x);
				var base:Float = leftBase.get(i);
				FlxTween.cancelTweensOf(o);
				FlxTween.tween(o, {x: base + off}, 0.30, {ease: FlxEase.quartOut});
			}
			i++;
		}
	}

	function tuckRight(tuck:Bool):Void
	{
		if (screenBg == null) return;
		var off:Float = tuck ? (FlxG.width - screenBg.x + 40) : 0;

		if (rightObj == null)
			rightObj = [screenBg, screenLabel, screenValue];

		var i:Int = 0;
		for (o in rightObj)
		{
			if (o != null)
			{
				if (!rightBase.exists(i)) rightBase.set(i, o.x);
				var base:Float = rightBase.get(i);
				FlxTween.cancelTweensOf(o);
				FlxTween.tween(o, {x: base + off}, 0.30, {ease: FlxEase.quartOut});
			}
			i++;
		}
	}

	/**
	 * 按钮被底部面板/顶栏盖住时，在面板之上画一个半透明圆环提示：
	 * 圈明显、中间暗淡，告诉玩家"真正的按钮在 UI 底下"。
	 */
	function updateGhosts():Void
	{
		if (!MODERN_UI || ghostLayer == null || control == null || control.touchPad == null) return;

		var idx:Int = 0;
		var topEdge:Float = FlxG.height * 0.16;
		var bottomEdge:Float = FlxG.height * 0.78;

		control.touchPad.forEachAlive((b:TouchButton) ->
		{
			if (b == null || !b.visible || !b.active) return;

			var bp = b.getScreenPosition(null, ui);
			var by:Float = bp.y;
			var bh:Float = b.height;
			var bx:Float = bp.x;
			var bw:Float = b.width;
			bp.put();

			var covered:Bool = (by + bh > bottomEdge) || (by < topEdge);

			var g:FlxSprite = null;
			if (idx < ghosts.length) g = ghosts[idx];
			else
			{
				// 直接用按钮自己的背景图做提示，不手绘圆环
				g = new FlxSprite();
				if (b.pixels != null) g.loadGraphic(b.pixels);
				else if (b.graphic != null) g.loadGraphic(b.graphic.bitmap);
				g.antialiasing = true;
				ghostLayer.add(g);
				ghosts.push(g);
			}
			idx++;

			if (!covered)
			{
				g.visible = false;
				return;
			}

			g.visible = true;
			g.alpha = 0.5;
			g.scale.set(b.scale.x, b.scale.y);
			g.setPosition(bx, by);
		});

		// 多余的 ghost 藏起来
		for (i in idx...ghosts.length) ghosts[i].visible = false;
	}

	function updateHalo():Void
	{
		if (selHalo == null) return;
		if (sizedButton == null || !sizedButton.visible)
		{
			selHalo.alpha = 0;
			return;
		}
		selHalo.alpha = 0.55;
		var d:Float = sizedButton.width * 1.28;
		selHalo.scale.set(d / selHalo.frameWidth, d / selHalo.frameHeight);
		selHalo.setPosition(sizedButton.x + (sizedButton.width - d) * 0.5, sizedButton.y + (sizedButton.height - d) * 0.5);
	}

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
		sizeLabel.text = 'SIZE ' + Math.round(currentSizeFactor() * 100) + '%';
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

		if (MODERN_UI)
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
		if (MODERN_UI)
		{
			itemText.x = 0;
			itemText.fieldWidth = FlxG.width;
		}
		else itemText.updateHitbox();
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
