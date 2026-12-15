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
	var panelTex:String = "";
	var panelBody:FlxSprite;
	var panelNine:FlxTypedGroup<FlxSprite>;
	var panelImg:FlxSprite;
	var panelTexName:String = "";
	var localPanelH:Float = 396;
	var panelTitle:FlxText;
	var panelItems:Array<Dynamic> = [];
	var panelX:Float = 0;
	var panelY:Float = 0;
	var panelCollapsed:Bool = true;
	var posExpanded:Bool = true;   // POSITION 折叠已移除，方向键常显
	var draggingSlider:Int = 0;   // 0=无 1=IDLE 2=PRESSED
	var holdMinusTime:Float = 0;
	var holdPlusTime:Float = 0;
	var panelDragging:Bool = false;
	var panelGrabX:Float = 0;
	var panelGrabY:Float = 0;
	var foldBtn:FlxSprite;
	var foldTxt:FlxSprite;
	var posHead:FlxSprite;
	var posHeadTxt:FlxText;
	var posTri:FlxSprite;
	var styleBg:FlxSprite;
	var styleTxt:FlxText;
	var selBorder:FlxSprite;
	var idleTrack:FlxSprite;
	var idleFill:FlxSprite;
	var idleFillL:FlxSprite;
	var idleFillR:FlxSprite;
	var pressTrack:FlxSprite;
	var pressFill:FlxSprite;
	var pressFillL:FlxSprite;
	var pressFillR:FlxSprite;
	var idleLabel:FlxText;
	var pressLabel:FlxText;
	var idleMinus:FlxSprite;
	var idlePlus:FlxSprite;
	var idleVal:FlxText;
	var pressMinus:FlxSprite;
	var pressPlus:FlxSprite;
	var pressVal:FlxText;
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
	var resetTxt:FlxText;
	var saveBg:FlxSprite;
	var saveTxt:FlxText;
	var modeBtns:Array<FlxSprite> = [];
	var modeTxts:Array<FlxText> = [];
	var arrowL:FlxSprite;
	var arrowR:FlxSprite;
	var arrowLTxt:FlxSprite;
	var arrowRTxt:FlxSprite;
	var dots:Array<FlxSprite> = [];
	var selHalo:FlxSprite;
	var sizeBg:FlxSprite;
	var sizeLabel:FlxText;
	var minusBg:FlxSprite;
	var plusBg:FlxSprite;
	var minusTxt:FlxSprite;
	var plusTxt:FlxSprite;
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

			bg = new FlxBackdrop(FlxGridOverlay.createGrid(64, 64, 128, 128, true, 0xFF2A3A52, 0xFF1A2231));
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
		var font:String = Paths.font("uniform-ultra.ttf");
		var PW:Int = 340;
		var PH:Int = 300;
		panelX = 24;
		panelY = 24;

		// 面板用网页 1:1 渲染的整图（含阴影），不做任何缩放
		panelImg = new FlxSprite();
		panelImg.loadGraphic(Paths.getPath('images/mobile/ui/panel_fold.png'));
		panelImg.antialiasing = true;
		panelImg.cameras = [ui];
		add(panelImg);

		panelBg = new FlxSprite();
		panelBody = new FlxSprite();

		// 标题（拖动区）
		panelTitle = new FlxText(0, 0, PW - 20, "MOBILE CONTROLS", 13);
		panelTitle.setFormat(font, 13, C_CYAN, FlxTextAlign.LEFT);
		panelTitle.cameras = [ui];
		add(panelTitle);

		// 选项行
		arrowL = stripSprite(FR_LEFT, 30);
		arrowL.cameras = [ui]; add(arrowL);
		arrowLTxt = new FlxSprite(); arrowLTxt.visible = false;

		add(arrowLTxt);

		itemText = new FlxText(0, 0, PW - 100, "", 17);
		itemText.setFormat(font, 17, C_TEXT, FlxTextAlign.CENTER);
		itemText.cameras = [ui]; add(itemText);

		arrowR = stripSprite(FR_RIGHT, 30);
		arrowR.cameras = [ui]; add(arrowR);

		// 三段预设按钮（Button 类别下才有）
		var modeNames:Array<String> = ["Pad Left", "Pad Right", "Free"];
		for (mi in 0...3)
		{
			var mb = stripSprite(FR_PLAIN, 34);
			add(mb);
			modeBtns.push(mb);
			var mt = new FlxText(0, 0, 76, "", 11);
			mt.setFormat(font, 11, C_MUTED, FlxTextAlign.CENTER);
			mt.cameras = [ui];
			add(mt);
			modeTxts.push(mt);
			mt.text = modeNames[mi];
		}
		arrowRTxt = new FlxSprite(); arrowRTxt.visible = false;

		add(arrowRTxt);

		// 位置微调行
		nudgeL = stripSprite(FR_ARROW_L, 34);
		nudgeU = stripSprite(FR_ARROW_U, 34);
		nudgeD = stripSprite(FR_ARROW_D, 34);
		nudgeR = stripSprite(FR_ARROW_R, 34);

		// SIZE 行
		minusBg = stripSprite(FR_MINUS, 34);
		minusBg.cameras = [ui]; add(minusBg);
		minusTxt = new FlxSprite(); minusTxt.visible = false;

		add(minusTxt);

		sizeLabel = new FlxText(0, 0, 100, "100%", 14);
		sizeLabel.setFormat(font, 14, C_TEXT, FlxTextAlign.CENTER);
		sizeLabel.cameras = [ui]; add(sizeLabel);

		plusBg = stripSprite(FR_PLUS, 34);
		plusBg.cameras = [ui]; add(plusBg);
		plusTxt = new FlxSprite(); plusTxt.visible = false;

		add(plusTxt);

		// SCREEN 行
		screenBg = MobileUIStyle.roundRectSprite(PW - 40, 40, 10, C_BTN);
		screenBg.cameras = [ui]; add(screenBg);
		screenValue = new FlxText(0, 0, PW - 40, "SCREEN: WINDOW", 12);
		screenValue.setFormat(font, 12, C_CYAN, FlxTextAlign.CENTER);
		screenValue.cameras = [ui]; add(screenValue);

		// 底部三个按钮
		var bw:Int = 96;
		saveBg = uiSprite('btn_save', bw, 38);
		saveBg.cameras = [ui]; add(saveBg);
		var svTxt:FlxText = new FlxText(0, 0, bw, "SAVE", 12);
		svTxt.setFormat(font, 12, C_GREEN, FlxTextAlign.CENTER);
		svTxt.cameras = [ui];
		add(svTxt);
		saveTxt = svTxt;

		resetBg = uiSprite('btn_reset', bw, 38);
		resetBg.cameras = [ui]; add(resetBg);
		var rsTxt:FlxText = new FlxText(0, 0, bw, "RESET", 12);
		rsTxt.setFormat(font, 12, C_AMBER, FlxTextAlign.CENTER);
		rsTxt.cameras = [ui];
		add(rsTxt);
		resetTxt = rsTxt;

		backBg = uiSprite('btn_exit', bw, 38);
		backBg.cameras = [ui]; add(backBg);
		backText = new FlxText(0, 0, bw, "EXIT", 12);
		backText.setFormat(font, 12, C_PINK, FlxTextAlign.CENTER);
		backText.cameras = [ui]; add(backText);

		// Hitbox 样式切换（仅 Hitbox 模式显示）
		styleBg = MobileUIStyle.roundRectSprite(300, 34, 9, C_BTN);
		styleBg.cameras = [ui]; add(styleBg);
		styleTxt = new FlxText(0, 0, PW - 40, "STYLE: WHITE", 12);
		styleTxt.setFormat(font, 12, C_CYAN, FlxTextAlign.CENTER);
		styleTxt.cameras = [ui]; add(styleTxt);

		// 选中按钮的边框（不靠发光，直接画框）
		selBorder = uiSprite('sel', 84, 84);
		selBorder.visible = false;
		selBorder.cameras = [ui];
		add(selBorder);

		// IDLE / PRESSED 滑条
		idleTrack = uiSprite('track', 120, 8);
		idleTrack.cameras = [ui]; add(idleTrack);
		idleFillL = uiSprite('fill_l', 4, 8);
		idleFill = uiSprite('fill_m', 112, 8);
		idleFillR = uiSprite('fill_r', 4, 8);
		idleFill.cameras = [ui]; add(idleFill);
		pressTrack = uiSprite('track', 120, 8);
		pressTrack.cameras = [ui]; add(pressTrack);
		pressFillL = uiSprite('fillp_l', 4, 8);
		pressFill = uiSprite('fillp_m', 112, 8);
		pressFillR = uiSprite('fillp_r', 4, 8);
		pressFill.cameras = [ui]; add(pressFill);

		// 折叠按钮（标题右侧）
		foldBtn = stripSprite(FR_PLAIN, 28);
		foldBtn.cameras = [ui]; add(foldBtn);
		foldTxt = uiSprite('ic_fold', 18, 18);

		add(foldTxt);

		// POSITION 折叠条
		// POSITION 折叠区已废弃，改为仅记录不渲染
		posHead = new FlxSprite();
		posHeadTxt = new FlxText(0, 0, 10, "");
		posTri = new FlxSprite();

		// IDLE / PRESSED 透明度
		idleLabel = new FlxText(0, 0, 110, "IDLE ALPHA", 9);
		idleLabel.setFormat(font, 9, C_MUTED, FlxTextAlign.LEFT);
		idleLabel.cameras = [ui]; add(idleLabel);

		pressLabel = new FlxText(0, 0, 110, "PRESSED ALPHA", 9);
		pressLabel.setFormat(font, 9, C_MUTED, FlxTextAlign.LEFT);
		pressLabel.cameras = [ui]; add(pressLabel);

		idleMinus = makeMini(); idlePlus = makeMini();
		idleVal = makeMiniVal("0");
		pressMinus = makeMini(); pressPlus = makeMini();
		pressVal = makeMiniVal("10");

		buildPanelList();
		layoutPanel();
		if (idleVal != null) idleVal.text = Std.string(Options.hitboxAlphaIdle);
		if (pressVal != null) pressVal.text = Std.string(Options.hitboxAlphaPressed);

		// 文字加粗 + 抗锯齿
		for (o in panelItems)
			if (Std.isOfType(o, FlxText)) Reflect.setProperty(o, "bold", true);

		for (o in panelItems)
			if (o != null) Reflect.setProperty(o, "antialiasing", true);
	}

	/** 把文字垂直居中到某个容器里（用实际 height 算，换字体也不会偏） */
	function centerTextIn(t:FlxText, container:FlxSprite, ?alignLeft:Bool = false):Void
	{
		if (t == null || container == null) return;
		t.y = container.y + (container.height - t.height) * 0.5;
		if (!alignLeft)
		{
			t.x = container.x;
			t.fieldWidth = container.width;
		}
	}

	/** 按目标高度和位置调整九宫格（FlxTypedGroup 没有 x/y，必须逐个设）
	 */
	function layoutNine(height:Float, ox:Float = 0, oy:Float = 0):Void
	{
		if (panelNine == null || panelNine.length < 9) return;

		var PW:Float = 340;
		var c:Float = 16;
		var midW:Float = PW - c * 2;
		var midH:Float = Math.max(1, height - c * 2);

		var tl = panelNine.members[0], tr = panelNine.members[1];
		var bl = panelNine.members[2], br = panelNine.members[3];
		var et = panelNine.members[4], eb = panelNine.members[5];
		var el = panelNine.members[6], er = panelNine.members[7];
		var ec = panelNine.members[8];

		for (i in 0...9) { var sp = panelNine.members[i]; if (sp != null) sp.origin.set(0, 0); }

		tl.setPosition(ox, oy);
		tr.setPosition(ox + PW - c, oy);
		bl.setPosition(ox, oy + height - c);
		br.setPosition(ox + PW - c, oy + height - c);

		et.setPosition(ox + c, oy);
		et.scale.x = midW / et.frameWidth;

		eb.setPosition(ox + c, oy + height - c);
		eb.scale.x = midW / eb.frameWidth;

		el.setPosition(ox, oy + c);
		el.scale.y = midH / el.frameHeight;

		er.setPosition(ox + PW - c, oy + c);
		er.scale.y = midH / er.frameHeight;

		ec.setPosition(ox + c, oy + c);
		ec.scale.set(midW / ec.frameWidth, midH / ec.frameHeight);
	}

	/** 从精灵图取指定帧，显示尺寸统一 34×34（保证对齐） */
	function stripSprite(frame:Int, size:Float = 34):FlxSprite
	{
		var sp = new FlxSprite();
		sp.loadGraphic(Paths.getPath('images/mobile/ui/btn_strip.png'), true, 68, 68);
		sp.animation.frameIndex = frame;
		sp.antialiasing = true;
		sp.origin.set(0, 0);
		sp.updateHitbox();
		sp.scale.set(0.5, 0.5);
		sp.updateHitbox();
		sp.cameras = [ui];
		return sp;
	}

	/** 从预渲染 PNG 加载 UI 元素；尺寸参数仅用于断言，实际按 1:1 原始像素显示 */
	function uiSprite(name:String, ?w:Float = 0, ?h:Float = 0):FlxSprite
	{
		var sp = new FlxSprite();
		sp.loadGraphic(Paths.getPath('images/mobile/ui/' + name + '.png'));
		sp.antialiasing = true;
		sp.origin.set(0, 0);
		sp.updateHitbox();
		sp.scale.set(0.5, 0.5);   // 素材 2x，显示为逻辑尺寸
		sp.updateHitbox();
		sp.cameras = [ui];
		return sp;
	}

	function makeMini():FlxSprite
	{
		var b = MobileUIStyle.roundRectSprite(22, 22, 6, C_BTN);
		b.cameras = [ui];
		add(b);
		return b;
	}

	function makeMiniVal(txt:String):FlxText
	{
		var t = new FlxText(0, 0, 34, txt, 10);
		t.setFormat(Paths.font("uniform-ultra.ttf"), 10, C_TEXT, FlxTextAlign.CENTER);
		t.cameras = [ui];
		add(t);
		return t;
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
		panelItems = [panelTitle, foldBtn, foldTxt, styleBg, styleTxt, arrowL, arrowLTxt, itemText, arrowR, arrowRTxt,
			nudgeL, nudgeU, nudgeD, nudgeR,
			minusBg, minusTxt, sizeLabel, plusBg, plusTxt,
			idleTrack, idleFillL, idleFill, idleFillR, pressTrack, pressFillL, pressFill, pressFillR,
			idleTrack, idleFillL, idleFill, idleFillR, pressTrack, pressFillL, pressFill, pressFillR,
			idleLabel, pressLabel, idleMinus, idlePlus, idleVal, pressMinus, pressPlus, pressVal,
			screenBg, screenValue, saveBg, saveTxt, resetBg, resetTxt, backBg, backText];
	}

	/** 按 panelX/panelY 摆放所有元素 */
	function layoutPanel():Void
	{
		// ===== 坐标系 =====
		// 素材 2x，scale 0.5 → 460x460（展开）/ 460x266（折叠）
		// 阴影边距 30 逻辑像素，内容区从 (30,30) 开始，宽 340
		var PX:Float = panelX;
		var PY:Float = panelY;
		var OX:Float = PX + 60;   // 内容区左上（素材里 panel 在 left:60, scale0.5 后仍是 60）
		var OY:Float = PY + 60;
		var PW:Float = 340;

		var hbMode:Bool = (options[curOption] == 'Hitbox');
		var texName:String = panelCollapsed ? 'panel_fold' : (hbMode ? 'panel_hitbox' : 'panel_open');
		if (panelTexName != texName)
		{
			panelTexName = texName;
			panelImg.loadGraphic(Paths.getPath('images/mobile/ui/' + texName + '.png'));
			panelImg.antialiasing = true;
			panelImg.origin.set(0, 0);
			panelImg.scale.set(0.5, 0.5);
			panelImg.updateHitbox();
		}
		panelImg.setPosition(PX, PY);

		// 标题栏
		panelTitle.x = OX + 16;
		panelTitle.y = OY + (44 - panelTitle.height) * 0.5;
		foldBtn.animation.frameIndex = panelCollapsed ? FR_FOLD_UP : FR_FOLD_DOWN;
		foldBtn.scale.set((24 / 34) * 0.5, (24 / 34) * 0.5);
		foldBtn.updateHitbox();
		foldBtn.setPosition(OX + 296, OY + 10);
		foldTxt.setPosition(foldBtn.x + 5, foldBtn.y + 5);
		foldTxt.loadGraphic(Paths.getPath('images/mobile/ui/' + (panelCollapsed ? 'ic_foldc' : 'ic_fold') + '.png'));
		foldTxt.origin.set(0, 0);
		foldTxt.scale.set(18 / foldTxt.frameWidth, 18 / foldTxt.frameHeight);

		var showBody:Bool = !panelCollapsed;

		// 需要在折叠时隐藏的元素全集（展开时全部可见）
		var body:Array<Dynamic> = [
			nudgeL, nudgeU, nudgeD, nudgeR, minusBg, sizeLabel, plusBg,
			idleTrack, idleFillL, idleFill, idleFillR, idleLabel, idleVal,
			pressTrack, pressFillL, pressFill, pressFillR, pressLabel, pressVal,
			screenBg, screenValue, styleBg, styleTxt
		];

		// 已废弃的 POSITION 折叠控件永久隐藏


		// 类别行 y=52：‹  类别名  ›
		arrowL.visible = true;
		arrowR.visible = true;
		itemText.visible = true;
		arrowL.setPosition(OX + 14, OY + 52);
		arrowR.setPosition(OX + 292, OY + 52);
		itemText.x = OX + 48;
		itemText.fieldWidth = 244;
		itemText.y = arrowL.y + (34 - itemText.height) * 0.5;
		itemText.text = (options[curOption] == 'Hitbox') ? 'Hitbox' : 'Button';

		// 三段预设 y=94（仅 Button 类别显示）
		var isButtonCat:Bool = (options[curOption] != 'Hitbox');
		var colW:Float = 312 / 3;   // 104
		for (mi in 0...3)
		{
			modeBtns[mi].scale.set((colW - 2) / 34 * 0.5, 0.5);
			modeBtns[mi].updateHitbox();
			modeBtns[mi].setPosition(OX + 14 + mi * colW, OY + 94);
			modeTxts[mi].x = modeBtns[mi].x;
			modeTxts[mi].fieldWidth = modeBtns[mi].width;
			modeTxts[mi].y = modeBtns[mi].y + (34 - modeTxts[mi].height) * 0.5;
			var active:Bool = (mi == padModeIndex());
			modeBtns[mi].alpha = active ? 1.0 : 0.55;
			modeTxts[mi].color = active ? C_CYAN : C_MUTED;
			modeBtns[mi].visible = isButtonCat;
			modeTxts[mi].visible = isButtonCat;
		}

		if (!showBody)
		{
			for (o in body) if (o != null) o.visible = false;
			for (o in [saveBg, saveTxt, resetBg, resetTxt, backBg, backText]) if (o != null) o.visible = true;
			// 折叠态也显示预设三段（仅 Button 类别）；三按钮下移到 y=136
			var isBtnCat:Bool = (options[curOption] != 'Hitbox');
			for (mi in 0...3) { modeBtns[mi].visible = isBtnCat; modeTxts[mi].visible = isBtnCat; }
			var yBtn:Float = isBtnCat ? OY + 136 : OY + 94;
			saveBg.setPosition(OX + 18, yBtn);
			centerTextIn(saveTxt, saveBg);
			resetBg.setPosition(OX + 122, yBtn);
			centerTextIn(resetTxt, resetBg);
			backBg.setPosition(OX + 226, yBtn);
			centerTextIn(backText, backBg);
			return;
		}

		for (o in body) if (o != null) o.visible = true;
		// 预设可见性由上面的 isButtonCat 决定

		var isHbMode:Bool = (options[curOption] == 'Hitbox');

		// 方向键 y=136（下移，避免和 y=94 的预设重叠）
		var nudgeX:Float = OX + 90;
		nudgeL.setPosition(nudgeX, OY + 136);
		nudgeD.setPosition(nudgeX + 42, OY + 136);
		nudgeU.setPosition(nudgeX + 84, OY + 136);
		nudgeR.setPosition(nudgeX + 126, OY + 136);

		// 碰撞箱模式：位置/大小/屏幕都无意义，只留透明度与样式
		if (isHbMode)
		{
			nudgeL.visible = nudgeU.visible = nudgeD.visible = nudgeR.visible = false;
			minusBg.visible = sizeLabel.visible = plusBg.visible = false;
			screenBg.visible = screenValue.visible = false;
		}

		// SIZE y=136
		minusBg.setPosition(OX + 14, OY + 178);
		sizeLabel.x = OX + 48;
		sizeLabel.fieldWidth = 244;
		sizeLabel.y = minusBg.y + (34 - sizeLabel.height) * 0.5;
		plusBg.setPosition(OX + 292, OY + 178);

		// 滑条：Button 类别 220/248；Hitbox 类别 94/122（更紧凑）
		var slX:Float = OX + 130;
		var slY1:Float = hbMode ? OY + 94 : OY + 220;
		var slY2:Float = hbMode ? OY + 122 : OY + 248;
		idleTrack.setPosition(slX, slY1);
		idleFillL.setPosition(slX, slY1);
		idleFillR.setPosition(slX + 116, slY1);
		idleLabel.x = OX + 14;
		idleLabel.y = slY1 + (8 - idleLabel.height) * 0.5;
		idleVal.x = OX + 256;
		idleVal.y = slY1 + (8 - idleVal.height) * 0.5;

		pressTrack.setPosition(slX, slY2);
		pressFillL.setPosition(slX, slY2);
		pressFillR.setPosition(slX + 116, slY2);
		pressLabel.x = OX + 14;
		pressLabel.y = slY2 + (8 - pressLabel.height) * 0.5;
		pressVal.x = OX + 256;
		pressVal.y = slY2 + (8 - pressVal.height) * 0.5;

		// SCREEN y=240
		screenBg.setPosition(OX + 14, OY + 282);
		screenValue.x = screenBg.x;
		screenValue.fieldWidth = screenBg.width;
		screenValue.y = screenBg.y + (screenBg.height - screenValue.height) * 0.5;

		// STYLE（Hitbox 模式）
		var isHb:Bool = (options[curOption] == 'Hitbox');
		styleBg.visible = styleTxt.visible = isHb;
		if (isHb)
		{
			styleBg.setPosition(OX + 14, OY + 150);
			styleTxt.x = styleBg.x;
			styleTxt.fieldWidth = styleBg.width;
			styleTxt.y = styleBg.y + (styleBg.height - styleTxt.height) * 0.5;
		}

		// 三按钮 y=288，x=18/122/226
		var yAct:Float = hbMode ? OY + 200 : OY + 330;
		saveBg.setPosition(OX + 18, yAct);
		centerTextIn(saveTxt, saveBg);
		resetBg.setPosition(OX + 122, yAct);
		centerTextIn(resetTxt, resetBg);
		backBg.setPosition(OX + 226, yAct);
		centerTextIn(backText, backBg);

		refreshSliders();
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
		var tapped:Bool = TouchUtil.justPressed;

		// --- 拖动悬浮窗（按住标题栏）---
		if (tapped && overlapsUI(panelTitle) && !overlapsUI(foldBtn))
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
			if (overlapsUI(styleBg))
			{
				var types:Array<String> = ['white', 'gradient', 'noGradient', 'hidden'];
				var i:Int = types.indexOf(Options.hitboxType);
				Options.hitboxType = types[(i + 1) % types.length];
				changeControls();
				layoutPanel();
				return;
			}
			if (overlapsUI(foldBtn) || overlapsUI(foldTxt))
		{
			panelCollapsed = !panelCollapsed;
			layoutPanel();
			return;
		}

			if (overlapsUI(idleMinus)) { changeAlpha(true, -5); return; }
			if (overlapsUI(idlePlus)) { changeAlpha(true, 5); return; }
			if (overlapsUI(pressMinus)) { changeAlpha(false, -5); return; }
			if (overlapsUI(pressPlus)) { changeAlpha(false, 5); return; }
			if (overlapsUI(backBg)) { exitAndSave(); return; }
			if (overlapsUI(resetBg)) { resetLayout(); return; }
			if (overlapsUI(saveBg)) { exitAndSave(); return; }
			// 左右箭头：切换类别 Hitbox ↔ Button
			if (overlapsUI(arrowL) || overlapsUI(arrowR))
			{
				var idx:Int;
				if (options[curOption] == 'Hitbox') idx = options.indexOf('Pad-Left');
				else idx = options.indexOf('Hitbox');
				if (idx >= 0)
				{
					curOption = idx;
					FlxG.sound.play(Paths.sound('menu/scroll'));
					changeControls();
					updatePosText();
					layoutPanel();
				}
				return;
			}

			// 三段预设：仅 Button 类别下可点
			if (options[curOption] != 'Hitbox')
			{
				for (mi in 0...3)
				{
					if (overlapsUI(modeBtns[mi]))
					{
						var want:String = ['Pad-Left', 'Pad-Right', 'Pad-Custom'][mi];
						var idx:Int = options.indexOf(want);
						if (idx >= 0 && idx != curOption)
						{
							curOption = idx;
							FlxG.sound.play(Paths.sound('menu/scroll'));
							changeControls();
							updatePosText();
							layoutPanel();
						}
						return;
					}
				}
			}
			if (overlapsUI(minusBg)) changeSize(-1);
			if (overlapsUI(plusBg)) changeSize(1);
			if (overlapsUI(screenBg)) cycleScreenMode();
			if (overlapsUI(nudgeL)) nudge(-2, 0);
			if (overlapsUI(nudgeR)) nudge(2, 0);
			if (overlapsUI(nudgeU)) nudge(0, -2);
			if (overlapsUI(nudgeD)) nudge(0, 2);
		}

		// --- 拖动透明度滑条（按住实时改变，不需要点两下）---
		if (TouchUtil.pressed && idleTrack != null)
		{
			var tpS = TouchUtil.touch;
			if (tpS != null)
			{
				var ps = tpS.getScreenPosition();
				var iop = idleTrack.getScreenPosition(null, ui);
				var pop = pressTrack.getScreenPosition(null, ui);
				var inIdle:Bool = ps.x >= iop.x && ps.x <= iop.x + 120 && ps.y >= iop.y - 12 && ps.y <= iop.y + 20;
				var inPress:Bool = ps.x >= pop.x && ps.x <= pop.x + 120 && ps.y >= pop.y - 12 && ps.y <= pop.y + 20;

				// 按下瞬间锁定一条，拖动期间不再切换
				if (TouchUtil.justPressed)
					draggingSlider = inIdle ? 1 : (inPress ? 2 : 0);

				if (draggingSlider == 1)
				{
					Options.hitboxAlphaIdle = Std.int(FlxMath.bound((ps.x - iop.x) / 120 * 100, 0, 100));
					refreshSliders(); applyCurrentAlpha();
				}
				else if (draggingSlider == 2)
				{
					Options.hitboxAlphaPressed = Std.int(FlxMath.bound((ps.x - pop.x) / 120 * 100, 0, 100));
					refreshSliders(); applyCurrentAlpha();
				}
				iop.put(); pop.put(); ps.put();
			}
		}
		if (TouchUtil.justReleased) draggingSlider = 0;

		updateSelBorder();

		// 长按 minus/plus 连续调整
		if (touchOn(minusBg)) { holdMinusTime += elapsed; if (holdMinusTime >= 0.5 && holdMinusTime % 0.06 < elapsed) changeSize(-1); }
		else holdMinusTime = 0;
		if (touchOn(plusBg)) { holdPlusTime += elapsed; if (holdPlusTime >= 0.5 && holdPlusTime % 0.06 < elapsed) changeSize(1); }
		else holdPlusTime = 0;

		// --- 拖动触控按钮 ---
		if (options[curOption] == 'Pad-Custom' || options[curOption] == 'Pad-Extra')
			handleButtonEditing();

		tweenieShit += 180 * elapsed;
	}

	/** 当前是否按住某个 UI 元素 */
	function touchOn(o:Dynamic):Bool
	{
		if (o == null || !TouchUtil.pressed) return false;
		return overlapsUI(o);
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

	/** 调整判定区透明度（游戏内生效） */
	function changeAlpha(idle:Bool, d:Int):Void
	{
		if (idle)
		{
			Options.hitboxAlphaIdle = Std.int(FlxMath.bound(Options.hitboxAlphaIdle + d, 0, 100));
			if (idleVal != null) idleVal.text = Std.string(Options.hitboxAlphaIdle);
		}
		else
		{
			Options.hitboxAlphaPressed = Std.int(FlxMath.bound(Options.hitboxAlphaPressed + d, 0, 100));
			if (pressVal != null) pressVal.text = Std.string(Options.hitboxAlphaPressed);
		}
		applyCurrentAlpha();
		FlxG.sound.play(Paths.sound('menu/scroll'));
	}

	/** 刷新两条滑条的填充宽度 */
	function refreshSliders():Void
	{
		if (idleFill == null || pressFill == null) return;
		var iw:Float = Math.max(8, 120 * FlxMath.bound(Options.hitboxAlphaIdle / 100, 0, 1));
		var pw:Float = Math.max(8, 120 * FlxMath.bound(Options.hitboxAlphaPressed / 100, 0, 1));

		// 左圆头 4px 固定、右圆头 4px 固定，中间拉伸 → 圆头永远不变形
		var midI:Float = Math.max(iw - 8, 0);
		idleFill.setPosition(idleFillL.x + 4, idleFillL.y);
		idleFill.scale.set(midI / 224, 8 / idleFill.frameHeight);
		idleFillR.setPosition(idleFillL.x + 4 + midI, idleFillL.y);
		idleFillL.visible = iw > 8;
		idleFill.visible = midI > 0.5;
		idleFillR.visible = iw > 8;

		var midP:Float = Math.max(pw - 8, 0);
		pressFill.setPosition(pressFillL.x + 4, pressFillL.y);
		pressFill.scale.set(midP / 224, 8 / pressFill.frameHeight);
		pressFillR.setPosition(pressFillL.x + 4 + midP, pressFillL.y);
		pressFillL.visible = pw > 8;
		pressFill.visible = midP > 0.5;
		pressFillR.visible = pw > 8;
		if (idleVal != null) idleVal.text = Std.string(Options.hitboxAlphaIdle);
		if (pressVal != null) pressVal.text = Std.string(Options.hitboxAlphaPressed);
	}

	/** 把 IDLE/PRESSED 透明度立刻应用到当前布局的按钮（不用再点一次） */
	function applyCurrentAlpha():Void
	{
		if (control == null || control.touchPad == null) return;

		var idleA:Float = FlxMath.bound(Options.hitboxAlphaIdle / 100, 0, 1);
		var pressA:Float = FlxMath.bound(Options.hitboxAlphaPressed / 100, 0, 1);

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
				var onPanel:Bool = overlapsUI(panelImg);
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
		refreshSliders();
		updateSelBorder();
	}

	function currentSizeFactor():Float
	{
		if (sizedButton == null) return 1;
		var b:Float = TouchPad.getDefaultButtonScale();
		return b <= 0 ? 1 : sizedButton.scale.x / b;
	}

	function changeSize(dir:Int):Void
	{
		var modeName:String = options[curOption];
		var isPreset:Bool = (modeName == 'Pad-Left' || modeName == 'Pad-Right');

		if (!isPreset && sizedButton == null) return;

		var f:Float = FlxMath.bound(currentSizeFactor() + 0.05 * dir, 0.3, 2.0);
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
		FlxG.sound.play(Paths.sound('menu/scroll'));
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
		applyCurrentAlpha();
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
