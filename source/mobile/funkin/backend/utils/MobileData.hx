package mobile.funkin.backend.utils;

#if TOUCH_CONTROLS
import haxe.ds.Map;
import haxe.Json;
import haxe.io.Path;
import openfl.utils.Assets;
import flixel.util.FlxSave;

/**
 * ...
 * @author: Karim Akra
 */
class MobileData
{
	public static var actionModes:Map<String, TouchButtonsData> = new Map();
	public static var dpadModes:Map<String, TouchButtonsData> = new Map();

	public static var mode(get, set):Int;
	public static var forcedMode:Null<Int>;
	public static var save:FlxSave;

	/**
	 * 触控网格的适配方式：
	 *  0 = WINDOW   只能待在游戏窗口内（窗口比例变了，网格跟着压缩，按钮本身不压缩）
	 *  1 = FIXED169 固定 16:9，可以超出游戏窗口（有边界线提示）
	 *  2 = FULLSCREEN 直接按手机全屏实际分辨率摆放
	 */
	public static var screenMode(get, set):Int;

	public static function init()
	{
		save = new FlxSave();
		save.bind('MobileControls', flixel.FlxG.stage.application.meta.get('company'));

		setDefaultMap('assets/mobile/DPadModes', dpadModes);
		setDefaultMap('assets/mobile/ActionModes', actionModes);
		#if MOD_SUPPORT
		final moddyFolder:String = (ModsFolder.currentModFolder != null
			&& ModsFolder.currentModFolder != "default") ? '${ModsFolder.modsPath}${ModsFolder.currentModFolder}/mobile' : '';
		if (FileSystem.exists(moddyFolder) && FileSystem.isDirectory(moddyFolder))
		{
			setModMap('$moddyFolder/DPadModes', dpadModes);
			setModMap('$moddyFolder/ActionModes', actionModes);
		}
		#end
	}

	public static function setTouchPadCustom(touchPad:TouchPad):Void
    {
        if (save.data.buttons == null)
        {
            save.data.buttons = new Array();
            for (buttons in touchPad)
                save.data.buttons.push({x: screenToDesignX(buttons.x), y: screenToDesignY(buttons.y), scale: buttons.scale.x / TouchPad.getDefaultButtonScale()});
        }
        else
        {
            var tempCount:Int = 0;
            for (buttons in touchPad)
            {
                save.data.buttons[tempCount] = {x: screenToDesignX(buttons.x), y: screenToDesignY(buttons.y), scale: buttons.scale.x / TouchPad.getDefaultButtonScale()};
                tempCount++;
            }
        }
    
        save.flush();
    }

    public static function getTouchPadCustom(touchPad:TouchPad):TouchPad
    {
        var tempCount:Int = 0;
    
        if (save.data.buttons == null)
            return touchPad;
    
        for (buttons in touchPad)
        {
            if (save.data.buttons[tempCount] != null)
            {
                buttons.x = save.data.buttons[tempCount].x;
                buttons.y = save.data.buttons[tempCount].y;
                // 兼容旧存档：没有 scale 字段时保持模板默认值
                if (save.data.buttons[tempCount].scale != null)
                {
                    var sc:Float = TouchPad.getDefaultButtonScale() * save.data.buttons[tempCount].scale;
                    buttons.scale.set(sc, sc);
                }
            }
            tempCount++;
        }
    
        return touchPad;
    }
	
	public static function clearTouchPadData()
	{
		dpadModes.clear();
		actionModes.clear();
	}

	private static function setDefaultMap(folder:String, map:Map<String, TouchButtonsData>)
	{
		for (name in listTemplates(folder))
		{
			var file = Path.join([folder, name]);
			if (!Assets.exists(file)) continue;
			try
			{
				var str = Assets.getText(file);
				var json:TouchButtonsData = cast Json.parse(str);
				map.set(Path.withoutExtension(name), json);
			}
			catch (e:Dynamic)
			{
				trace("Failed to load touch template: " + file);
			}
		}
	}

	/**
	 * 列出模板文件。
	 * 不能用 Assets.list()：它会遍历 ModsFolderLibrary 去读 mods 目录，
	 * Android 上目录无效时直接抛 "Invalid directory"，把启动打死。
	 * 先尝试安全枚举，失败则退回内置清单。
	 */
	private static function listTemplates(folder:String):Array<String>
	{
		var out:Array<String> = [];

		try
		{
			for (f in Assets.list())
				if (f.startsWith(folder) && Path.extension(f) == "json")
					out.push(Path.withoutDirectory(f));
		}
		catch (e:Dynamic) {}

		if (out.length == 0)
		{
			if (folder.indexOf("DPadModes") >= 0)
				out = ["LEFT_FULL.json", "LEFT_RIGHT.json", "RIGHT_FULL.json", "UP_DOWN.json"];
			else if (folder.indexOf("ActionModes") >= 0)
				out = ["A.json", "A_B.json", "A_B_C.json", "A_B_C_D_V_X_Y_Z.json", "A_B_C_X_Y_Z.json",
					   "A_B_M_E.json", "A_B_X_Y.json", "B.json", "B_C.json", "P.json", "Z.json"];
		}

		return out;
	}

	private static function readDirectory(path:String):Array<String>
	{
		// 与 listTemplates 一样：Assets.list() 在 Android 上可能因 mods 目录无效而抛异常
		var filteredList:Array<String> = [];
		try
		{
			filteredList = Assets.list().filter(f -> f.startsWith(path));
		}
		catch (e:Dynamic)
		{
			return [];
		}
		var results:Array<String> = [];
		for (i in filteredList.copy())
		{
			var slashsCount:Int = path.split('/').length;
			if (path.endsWith('/'))
				slashsCount -= 1;

			if (i.split('/').length - 1 != slashsCount)
			{
				filteredList.remove(i);
			}
		}
		for (item in filteredList)
		{
			@:privateAccess
			for (library in lime.utils.Assets.libraries.keys())
			{
				var libPath:String = '$library:$item';
				if (library != 'default' && Assets.exists(libPath) && !results.contains(libPath))
					results.push(libPath);
				else if (Assets.exists(item) && !results.contains(item))
					results.push(item);
			}
		}
		return results.map(f -> f.substr(f.lastIndexOf("/") + 1));
	}

	#if MOD_SUPPORT
	private static function setModMap(folder:String, map:Map<String, TouchButtonsData>)
	{
		for (file in FileSystem.readDirectory(folder))
		{
			if (Path.extension(file) == 'json')
			{
				file = Path.join([folder, Path.withoutDirectory(file)]);
				var str = File.getContent(file);
				var json:TouchButtonsData = cast Json.parse(str);
				var mapKey:String = Path.withoutDirectory(Path.withoutExtension(file));
				map.set(mapKey, json);
			}
		}
	}
	#end
	
	/** 触控按钮坐标的设计基准（16:9） */
	public static inline var DESIGN_WIDTH:Float = 1280;
	public static inline var DESIGN_HEIGHT:Float = 720;

	/**
	 * 按屏幕适配模式返回"位置"的缩放系数。
	 * 只缩放位置，不缩放按钮自身大小（用户要求：网格压缩，按钮不压缩）。
	 */
	public static function getDesignScale():Float
	{
		var sx:Float = FlxG.width / DESIGN_WIDTH;
		var sy:Float = FlxG.height / DESIGN_HEIGHT;

		return switch (screenMode)
		{
			case 0: Math.min(sx, sy);   // WINDOW     整块设计区都塞进窗口
			case 1: sx;                 // FIXED169   横向铺满，纵向允许溢出
			case 2: Math.max(sx, sy);   // FULLSCREEN 铺满整个屏幕
			default: sx;
		};
	}

	/** 把设计坐标换算成实际屏幕坐标 */
	public static inline function designToScreenX(x:Float):Float return x * getDesignScale();
	public static inline function designToScreenY(y:Float):Float return y * getDesignScale();
	/** 把实际屏幕坐标换算回设计坐标（保存用） */
	public static inline function screenToDesignX(x:Float):Float return x / getDesignScale();
	public static inline function screenToDesignY(y:Float):Float return y / getDesignScale();

	static function set_screenMode(m:Int):Int
	{
		if (m < 0) m = 0;
		if (m > 2) m = 2;
		save.data.mobileScreenMode = m;
		save.flush();
		return m;
	}

	static function get_screenMode():Int
	{
		if (save.data.mobileScreenMode == null)
		{
			save.data.mobileScreenMode = 1;
			save.flush();
		}
		return save.data.mobileScreenMode;
	}

	static function set_mode(mode:Int = 3)
	{
		save.data.mobileControlsMode = mode;
		save.flush();
		return mode;
	}

	static function get_mode():Int
	{
		if (forcedMode != null)
			return forcedMode;

		if (save.data.mobileControlsMode == null)
		{
			save.data.mobileControlsMode = 3;
			save.flush();
		}

		return save.data.mobileControlsMode;
	}
}

typedef TouchButtonsData =
{
	buttons:Array<ButtonsData>
}

typedef ButtonsData =
{
	button:String, // what TouchButton should be used, must be a valid TouchButton var from TouchPad as a string.
	graphic:String, // the graphic of the button, usually can be located in the TouchPad xml .
	x:Float, // the button's X position on screen.
	y:Float, // the button's Y position on screen.
	color:String // the button color, default color is white.
}
#end
