package mobile.funkin.backend.system;

#if TOUCH_CONTROLS
import flixel.FlxObject;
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
	var options:Array<String> = ['Pad-Right', 'Pad-Left', 'Pad-Custom', 'Hitbox'];
	var control:MobileControls;
	var leftArrow:FlxSprite;
	var rightArrow:FlxSprite;
	var itemText:Alphabet;
	var positionText:FlxText;
	var positionTextBg:FlxSprite;
	var bg:FlxBackdrop;
	var ui:FlxCamera;
	var curOption:Int = MobileData.mode;
	var buttonBinded:Bool = false;
	var bindButton:TouchButton;
	var reset:UIButton;
	var tweenieShit:Float = 0;

	// ===== 拖动：改成"相对位移"，不再让按钮瞬移到手指下 =====
	var dragOffsetX:Float = 0;
	var dragOffsetY:Float = 0;

	// ===== 按钮大小调节 =====
	var sizeBg:FlxSprite;
	var sizeText:FlxText;
	var sizeUp:UIButton;
	var sizeDown:UIButton;
	var sizedButton:TouchButton;

	// ===== UI 风格开关 =====
	/** true = 现代扁平风；false = 原有的彩色网格动画风（原代码完整保留，可随时回退） */
	public static var MODERN_UI:Bool = true;

	// ===== 顶部标题栏 =====
	var topBar:FlxSprite;
	var bgTint:FlxSprite;

	// ===== 屏幕适配模式 =====
	var screenText:FlxText;

	// ===== 选项面板固定宽度（箭头不再来回跳）=====
	static inline var PANEL_WIDTH:Float = 620;

	public function new()
	{
		super();

		PlayState.qqqeb = true;

		if (MODERN_UI)
		{
			// 现代扁平：深色底 + 低对比细网格，保留滚动动画
			bgTint = new FlxSprite(0, 0).makeGraphic(FlxG.width, FlxG.height, 0xFF0B0F17);
			add(bgTint);

			bg = new FlxBackdrop(FlxGridOverlay.createGrid(64, 64, 128, 128, true,
				FlxColor.fromRGB(28, 36, 52), FlxColor.fromRGB(20, 26, 38)));
			bg.velocity.set(18, 18);
			bg.alpha = 0;
			bg.antialiasing = Options.antialiasing;
			FlxTween.tween(bg, {alpha: 0.85}, 0.3, {
				ease: FlxEase.quadOut,
				onComplete: (twn:FlxTween) ->
				{
					FlxTween.tween(ui, {alpha: 1}, 0.2, {ease: FlxEase.circOut});
				}
			});
			add(bg);
		}
		else
		{
			// 原动画：彩色网格背景（完整保留，MODERN_UI = false 时启用）
			bg = new FlxBackdrop(FlxGridOverlay.createGrid(80, 80, 160, 160, true,
				FlxColor.fromRGB(FlxG.random.int(0, 255), FlxG.random.int(0, 255), FlxG.random.int(0, 255)),
				FlxColor.fromRGB(FlxG.random.int(0, 255), FlxG.random.int(0, 255), FlxG.random.int(0, 255))));
			bg.velocity.set(40, 40);
			bg.alpha = 0;
			bg.antialiasing = Options.antialiasing;
			FlxTween.tween(bg, {alpha: 0.45}, 0.3, {
				ease: FlxEase.quadOut,
				onComplete: (twn:FlxTween) ->
				{
					FlxTween.tween(ui, {alpha: 1}, 0.2, {ease: FlxEase.circOut});
				}
			});
			add(bg);
		}

		FlxG.mouse.visible = !FlxG.onMobile;

		ui = new FlxCamera();
		ui.bgColor.alpha = 0;
		ui.alpha = 0;
		FlxG.cameras.add(ui, false);

		if (MODERN_UI)
		{
			// 现代扁平：顶部深色标题条 + 底部细线
			topBar = new FlxSprite(0, 0).makeGraphic(FlxG.width, 150, 0xF00E1420);
			topBar.cameras = [ui];
			add(topBar);
		}

		itemText = new Alphabet(0, 60, '');
		itemText.alignment = LEFT;
		itemText.cameras = [ui];
		add(itemText);

		leftArrow = new FlxSprite(0, itemText.y - 25);
		leftArrow.frames = Paths.getSparrowAtlas('campaign_menu_UI_assets');
		leftArrow.animation.addByPrefix('idle', 'arrow left');
		leftArrow.animation.addByPrefix('press', "arrow push left");
		leftArrow.animation.play('idle');
		leftArrow.cameras = [ui];
		add(leftArrow);

		rightArrow = new FlxSprite().loadGraphicFromSprite(leftArrow);
		rightArrow.flipX = true;
		rightArrow.cameras = [ui];
		add(rightArrow);

		layoutSelector();

		// 屏幕适配模式切换（窗口内 / 固定16:9 / 全屏）
		screenText = new FlxText(0, itemText.y + 48, FlxG.width, '', 26);
		screenText.setFormat(Paths.font(MODERN_UI ? 'MPLUS1Code-Regular.ttf' : 'vcr.ttf'), 26, FlxColor.WHITE, FlxTextAlign.CENTER);
		screenText.cameras = [ui];
		add(screenText);
		updateScreenText();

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

		// ===== 大小调节面板 =====
		sizeBg = new FlxSprite(0, 0).makeGraphic(1, 1, FlxColor.BLACK);
		sizeBg.alpha = 0.55;
		sizeBg.visible = false;
		sizeBg.cameras = [ui];
		add(sizeBg);

		sizeText = new FlxText(0, 0, 200, '');
		sizeText.setFormat(Paths.font(MODERN_UI ? "MPLUS1Code-Regular.ttf" : "vcr.ttf"), 22, FlxColor.WHITE, FlxTextAlign.LEFT);
		sizeText.visible = false;
		sizeText.cameras = [ui];
		add(sizeText);

		sizeDown = new UIButton(0, 0, "-", () -> changeSize(-1));
		sizeUp = new UIButton(0, 0, "+", () -> changeSize(1));
		for (b in [sizeDown, sizeUp])
		{
			b.color = MODERN_UI ? 0xFF6366F1 : FlxColor.BLUE;
			b.setGraphicSize(56, 48);
			b.updateHitbox();
			b.visible = false;
			b.cameras = [ui];
			add(b);
		}

		var exit = new UIButton(0, itemText.y - 25, "Exit & Save", () ->
		{
			if (options[curOption].toLowerCase().contains('pad'))
				control.touchPad.setExtrasDefaultPos();
			if (options[curOption] == 'Pad-Extra')
			{
				var nuhuh = new FlxText(0, 0, FlxG.width / 2, 'Pad-Extra Is Just A Binding Option\nPlease Select A Different Option To Exit.');
				nuhuh.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, FlxTextAlign.CENTER);
				nuhuh.screenCenter();
				nuhuh.cameras = [ui];
				add(nuhuh);
				FlxTween.tween(nuhuh, {alpha: 0}, 3.4, {
					ease: FlxEase.circOut,
					onComplete: (twn:FlxTween) ->
					{
						nuhuh.destroy();
						remove(nuhuh);
					}
				});
				return;
			}
			MobileData.mode = curOption;
			if (options[curOption] == 'Pad-Custom')
				MobileData.setTouchPadCustom(control.touchPad);
			FlxG.mouse.visible = false;
			FlxG.sound.play(Paths.sound('menu/cancel'));
			MobileData.forcedMode = null;
			close();
			PlayState.qqqeb = false;
		});
		exit.color = MODERN_UI ? 0xFF22D3EE : FlxColor.LIME;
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
		reset.color = MODERN_UI ? 0xFFF87171 : FlxColor.RED;
		reset.setGraphicSize(Std.int(reset.width) * 3);
		reset.updateHitbox();
		reset.label.setFormat(Paths.font('vcr.ttf'), 28, FlxColor.WHITE, FlxTextAlign.CENTER);
		reset.label.fieldWidth = reset.width;
		reset.label.x = ((reset.width - reset.label.width) / 2) + reset.x;
		reset.label.offset.y = -10;
		reset.cameras = [ui];
		add(reset);

		changeOption(0);
	}

	/** 固定宽度的选项条：左右箭头位置固定，文字居中，切换时不会跳动 */
	function layoutSelector():Void
	{
		var centerX:Float = FlxG.width * 0.5;
		var panelLeft:Float = centerX - PANEL_WIDTH * 0.5;
		var panelRight:Float = centerX + PANEL_WIDTH * 0.5;

		leftArrow.setPosition(panelLeft, itemText.y - 25);
		rightArrow.setPosition(panelRight - rightArrow.width, itemText.y - 25);
	}

	/** 文字居中到面板中间（不用 fieldWidth，避免 Alphabet 不支持） */
	function centerItemText():Void
	{
		itemText.x = FlxG.width * 0.5 - itemText.width * 0.5;
	}

	override function update(elapsed:Float)
	{
		checkArrowButton(leftArrow, () -> changeOption(-1));
		checkArrowButton(rightArrow, () -> changeOption(1));

		if (TouchUtil.justPressed && TouchUtil.overlaps(screenText, ui))
			cycleScreenMode();

		if (options[curOption] == 'Pad-Custom' || options[curOption] == 'Pad-Extra')
		{
			handleButtonEditing();
		}

		tweenieShit += 180 * elapsed;
		super.update(elapsed);
	}

	/** 拖动 + 大小调节的输入处理 */
	function handleButtonEditing():Void
	{
		if (buttonBinded)
		{
			if (TouchUtil.justReleased)
			{
				bindButton = null;
				buttonBinded = false;
			}
			else
				moveButton(TouchUtil.touch, bindButton);
		}
		else
		{
			// 只在按下那一刻抓一个按钮，按优先级取最上层
			var picked:TouchButton = pickButtonAt(TouchUtil.touch);
			if (picked != null)
			{
				sizedButton = picked;
				refreshSizePanel();
				if (TouchUtil.justPressed) beginDrag(TouchUtil.touch, picked);
			}
		}

		updateSizePanelPos();
	}

	/**
	 * 重叠时抓取优先级：上 > 左 > 右 > 额外1 > 额外2 > 其他
	 * 每次只返回一个按钮，保证一次只抓一个。
	 */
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
			case 'S': 70;   // 额外按键 1
			case 'G': 60;   // 额外按键 2
			default: 50;
		};
	}

	/** 触摸点是否落在按钮上（按钮在 ui 相机里） */
	function overlaps(touch:FlxTouch, b:TouchButton):Bool
	{
		var tp = touch.getScreenPosition();
		var bp = b.getScreenPosition(null, ui);

		var ok:Bool = tp.x >= bp.x && tp.x <= bp.x + b.width && tp.y >= bp.y && tp.y <= bp.y + b.height;

		tp.put();
		bp.put();
		return ok;
	}

	/** 开始拖动：记录手指与按钮左上角的偏移，之后按位移移动 */
	function beginDrag(touch:FlxTouch, button:TouchButton):Void
	{
		var tp = touch.getScreenPosition();
		dragOffsetX = button.x - tp.x;
		dragOffsetY = button.y - tp.y;
		tp.put();

		bindButton = button;
		buttonBinded = true;
		updatePosText();
	}

	/** 相对位移拖动：按住了往左移多少，按钮就往左移多少 */
	function moveButton(touch:FlxTouch, button:TouchButton):Void
	{
		if (touch == null || button == null) return;

		var tp = touch.getScreenPosition();
		button.x = tp.x + dragOffsetX;
		button.y = tp.y + dragOffsetY;
		tp.put();

		button.centerBounds();
		updatePosText();
		updateSizePanelPos();
	}

	function refreshSizePanel():Void
	{
		var show:Bool = sizedButton != null && sizedButton.visible;
		for (b in [sizeBg, sizeText, sizeUp, sizeDown]) b.visible = show;
		if (!show) return;

		sizeText.text = 'SIZE ' + Math.round(currentSizeFactor() * 100) + '%';
		sizeBg.makeGraphic(Std.int(sizeText.width) + 130, 60, FlxColor.BLACK);
	}

	function updateSizePanelPos():Void
	{
		if (!sizeText.visible || sizedButton == null) return;

		var y:Float = FlxG.height - 74;
		sizeText.setPosition(14, y + 18);
		sizeBg.setPosition(6, y);
		sizeDown.setPosition(sizeBg.x + sizeBg.width - 122, y + 6);
		sizeUp.setPosition(sizeBg.x + sizeBg.width - 62, y + 6);
	}

	/** 当前按钮相对于模板默认大小的系数（100% = 模板原样） */
	function currentSizeFactor():Float
	{
		if (sizedButton == null) return 1;
		var base:Float = TouchPad.getDefaultButtonScale();
		if (base <= 0) return 1;
		return sizedButton.scale.x / base;
	}

	function changeSize(dir:Int):Void
	{
		if (sizedButton == null) return;

		// 30% ~ 200%，以模板大小为 100%
		var factor:Float = FlxMath.bound(currentSizeFactor() + 0.05 * dir, 0.3, 2.0);
		applyButtonScale(sizedButton, TouchPad.getDefaultButtonScale() * factor);
		refreshSizePanel();
		FlxG.sound.play(Paths.sound('menu/scroll'));
	}

	function applyButtonScale(b:TouchButton, s:Float):Void
	{
		b.scale.set(s, s);
		b.updateHitbox();
		if (b.label != null)
			b.updateLabelPosition();
		b.centerBounds();
	}

	/** 在三种屏幕适配模式之间循环 */
	function cycleScreenMode():Void
	{
		MobileData.screenMode = (MobileData.screenMode + 1) % 3;
		updateScreenText();
		FlxG.sound.play(Paths.sound('menu/scroll'));
	}

	function updateScreenText():Void
	{
		if (screenText == null) return;
		var names:Array<String> = ['WINDOW', '16:9', 'FULLSCREEN'];
		screenText.text = 'SCREEN: ' + names[MobileData.screenMode];
		screenText.x = 0;
		screenText.fieldWidth = FlxG.width;
	}

	function changeControls(?type:Int)
	{
		if (type == null)
			type = curOption;
		if (control != null)
			control.destroy();
		if (members.contains(control))
			remove(control);
		control = new MobileControls(type);
		add(control);
		control.cameras = [ui];

		sizedButton = null;
		if (sizeText != null) refreshSizePanel();
	}

	function changeOption(change:Int)
	{
		FlxG.sound.play(Paths.sound('menu/scroll'));
		curOption += change;

		if (curOption < 0)
			curOption = options.length - 1;
		if (curOption >= options.length)
			curOption = 0;

		switch (curOption)
		{
			case 0 | 1 | 3:
				reset.visible = false;
				changeControls();
			case 2:
				reset.visible = true;
				changeControls();
		}
		updatePosText();
		setOptionText();
	}

	function setOptionText()
	{
		itemText.text = options[curOption].replace('-', ' ');
		itemText.updateHitbox();
		itemText.offset.set(0, 15);
		centerItemText();
	}

	function updatePosText()
	{
		var optionName = options[curOption];
		if (optionName == 'Pad-Custom' || optionName == 'Pad-Extra')
		{
			positionText.visible = positionTextBg.visible = true;
			if (optionName == 'Pad-Custom')
			{
				positionText.text = 'LEFT X: ${control.touchPad.buttonLeft.x} - Y: ${control.touchPad.buttonLeft.y}\nDOWN X: ${control.touchPad.buttonDown.x} - Y: ${control.touchPad.buttonDown.y}\n\nUP X: ${control.touchPad.buttonUp.x} - Y: ${control.touchPad.buttonUp.y}\nRIGHT X: ${control.touchPad.buttonRight.x} - Y: ${control.touchPad.buttonRight.y}';
			}
			else
			{
				positionText.text = 'S X: ${control.touchPad.buttonExtra.x} - Y: ${control.touchPad.buttonExtra.y}\n\n\n\nG X: ${control.touchPad.buttonExtra2.x} - Y: ${control.touchPad.buttonExtra2.y}';
			}
			positionText.setPosition(0, (((positionTextBg.height - positionText.height) / 2) + positionTextBg.y));
		}
		else
			positionText.visible = positionTextBg.visible = false;
	}

	function checkArrowButton(button:FlxSprite, func:Void->Void)
	{
		if (TouchUtil.overlaps(button, ui))
		{
			if (TouchUtil.pressed)
				button.animation.play('press');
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
