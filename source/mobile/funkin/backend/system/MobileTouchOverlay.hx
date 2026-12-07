package mobile.funkin.backend.system;

#if TOUCH_CONTROLS
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.Sprite;
import openfl.geom.Rectangle;
import flixel.FlxG;
import mobile.objects.TouchButton;
import funkin.backend.system.Main;

/**
 * 把触控按钮的"视觉"复制到 OpenFL 舞台层（和帧率计数器同一层）。
 *
 * 为什么要这样：Flixel 的 sprite 只能画在游戏 backBuffer 里，_黑边区域画不到_。
 * 帧率显示能覆盖全屏，因为它是 openfl.display.Sprite。
 *
 * 这里给每个 TouchButton 生成一张 OpenFL Bitmap 贴在舞台层，
 * Flixel 那边的按钮本体保持 alpha = 0（只负责触摸判定）。
 * 这样按钮图案就能出现在黑边上（方案 B）。
 */
class MobileTouchOverlay
{
	static var container:Sprite = null;
	static var entries:Array<Entry> = [];

	public static var enabled:Bool = true;

	/** [stageW, stageH, scala, offsetX, offsetY] */
	static function metrics():Array<Float>
	{
		var sw:Float = FlxG.stage != null ? FlxG.stage.stageWidth : FlxG.width;
		var sh:Float = FlxG.stage != null ? FlxG.stage.stageHeight : FlxG.height;
		if (sw <= 0) sw = FlxG.width;
		if (sh <= 0) sh = FlxG.height;

		var gw:Float = FlxG.width;
		var gh:Float = FlxG.height;
		if (gw <= 0 || gh <= 0) return [sw, sh, 1, 0, 0];

		var sc:Float = Math.min(sw / gw, sh / gh);
		if (sc <= 0) sc = 1;
		return [sw, sh, sc, (sw - gw * sc) / 2, (sh - gh * sc) / 2];
	}

	static function ensureContainer():Void
	{
		if (container != null) return;

		container = new Sprite();
		container.mouseEnabled = false;
		container.mouseChildren = false;

		// 优先挂到 Main（Flixel 内容的父级，图层在 Flixel 之上），再退回 stage
		if (Main.instance != null)
		{
			Main.instance.addChild(container);
			trace('[MobileTouchOverlay] mounted on Main.instance');
		}
		else if (FlxG.stage != null)
		{
			FlxG.stage.addChild(container);
			trace('[MobileTouchOverlay] mounted on FlxG.stage (fallback)');
		}
		else
		{
			trace('[MobileTouchOverlay] NO STAGE — overlay disabled');
			container = null;
		}
	}

	/** 为一个按钮登记视觉副本 */
	public static function track(b:TouchButton):Void
	{
		if (!enabled || b == null) return;
		ensureContainer();
		if (container == null) return;

		for (e in entries) if (e.btn == b) return;

		var bd:BitmapData = compose(b);
		if (bd == null)
		{
			trace('[MobileTouchOverlay] compose FAILED for ' + b.tag);
			return;
		}

		var bmp:Bitmap = new Bitmap(bd);
		bmp.smoothing = true;
		container.addChild(bmp);

		entries.push({btn: b, bmp: bmp, base: bd.width});
		trace('[MobileTouchOverlay] tracked ' + b.tag + ' ' + bd.width + 'x' + bd.height);
	}

	/**
	 * 把按钮底图 + 字母合成一张位图（用原图像素尺寸，缩放交给 Bitmap.scale）。
	 * 注意不能用 b.width：那是缩放后的尺寸，直接拿它会裁掉图。
	 */
	static function compose(b:TouchButton):BitmapData
	{
		// pixels 在走 frames 时经常是 null，退回 graphic.bitmap
		var src:BitmapData = b.pixels;
		if (src == null && b.graphic != null) src = b.graphic.bitmap;
		if (src == null) return null;

		var w:Int = src.width;
		var h:Int = src.height;
		if (w <= 0 || h <= 0) return null;

		var out:BitmapData = new BitmapData(w, h, true, 0x00000000);
		out.copyPixels(src, new Rectangle(0, 0, w, h), new openfl.geom.Point(0, 0), null, null, true);

		var label = b.label;
		var lsrc:BitmapData = null;
		if (label != null)
		{
			lsrc = label.pixels;
			if (lsrc == null && label.graphic != null) lsrc = label.graphic.bitmap;
		}
		if (lsrc != null)
		{
			var lw:Int = lsrc.width;
			var lh:Int = lsrc.height;
			if (lw > 0 && lh > 0)
			{
				var ox:Int = Std.int((w - lw) * 0.5);
				var oy:Int = Std.int((h - lh) * 0.5);
				out.copyPixels(lsrc, new Rectangle(0, 0, lw, lh), new openfl.geom.Point(ox, oy), null, null, true);
			}
		}

		return out;
	}

	/** 每帧同步位置 / 缩放 / 透明度 */
	public static function sync():Void
	{
		if (!enabled || container == null || entries.length == 0) return;

		var m = metrics();
		var sc:Float = m[2], ox:Float = m[3], oy:Float = m[4];

		for (e in entries)
		{
			var b = e.btn;
			if (b == null || !b.exists)
			{
				e.bmp.visible = false;
				continue;
			}

			e.bmp.visible = b.visible && b.alive && b.alpha > 0.01;
			if (!e.bmp.visible) continue;

			e.bmp.x = ox + b.x * sc;
			e.bmp.y = oy + b.y * sc;
			e.bmp.scaleX = sc * b.scale.x;
			e.bmp.scaleY = sc * b.scale.y;
			e.bmp.alpha = b.alpha;
		}
	}

	/** 清空（离开状态时调用） */
	public static function clear():Void
	{
		for (e in entries)
			if (e.bmp != null && e.bmp.parent != null) e.bmp.parent.removeChild(e.bmp);
		entries = [];

		if (container != null && container.parent != null)
			container.parent.removeChild(container);
		container = null;
	}

	public static function setVisible(v:Bool):Void
	{
		if (container != null) container.visible = v;
	}
}

private typedef Entry = {
	var btn:TouchButton;
	var bmp:Bitmap;
	var base:Int;
}
#end
