package mobile.funkin.backend.system;

#if TOUCH_CONTROLS
import openfl.display.BitmapData;
import openfl.geom.Rectangle;
import flixel.FlxSprite;
import flixel.math.FlxMath;
import flixel.util.FlxColor;

/**
 * 触控编辑器用的扁平风图形工具：
 * Flixel 没有圆角矩形/圆形，这里用 BitmapData 现场生成。
 */
class MobileUIStyle
{
	/** 生成圆角矩形贴图 */
	public static function roundRect(width:Int, height:Int, radius:Int, color:FlxColor):BitmapData
	{
		width = Std.int(Math.max(1, width));
		height = Std.int(Math.max(1, height));
		radius = Std.int(FlxMath.bound(radius, 0, Std.int(Math.min(width, height) / 2)));

		var bmp:BitmapData = new BitmapData(width, height, true, 0x00000000);
		bmp.fillRect(new Rectangle(0, 0, width, height), color);

		if (radius <= 0) return bmp;

		// 四个角挖圆
		var corners:Array<Array<Int>> = [
			[0, 0], [width - radius, 0],
			[0, height - radius], [width - radius, height - radius]
		];
		var r2:Float = radius * radius;

		for (c in corners)
		{
			var ox:Int = c[0];
			var oy:Int = c[1];
			// 圆心：角区域朝内的那个角
			var cx:Float = (ox == 0 ? radius : 0);
			var cy:Float = (oy == 0 ? radius : 0);

			for (px in 0...radius)
			{
				for (py in 0...radius)
				{
					var dx:Float = px - cx;
					var dy:Float = py - cy;
					if (dx * dx + dy * dy > r2)
						bmp.setPixel32(ox + px, oy + py, 0x00000000);
				}
			}
		}
		return bmp;
	}

	/** 圆角矩形 sprite */
	public static function roundRectSprite(width:Int, height:Int, radius:Int, color:FlxColor):FlxSprite
	{
		var s = new FlxSprite();
		s.loadGraphic(roundRect(width, height, radius, color));
		s.antialiasing = true;
		return s;
	}

	/** 实心圆 sprite */
	public static function circle(diameter:Int, color:FlxColor):FlxSprite
	{
		diameter = Std.int(Math.max(2, diameter));
		var bmp:BitmapData = new BitmapData(diameter, diameter, true, 0x00000000);
		var r:Float = diameter / 2;
		var r2:Float = r * r;

		for (px in 0...diameter)
		{
			for (py in 0...diameter)
			{
				var dx:Float = px - r + 0.5;
				var dy:Float = py - r + 0.5;
				if (dx * dx + dy * dy <= r2)
					bmp.setPixel32(px, py, color);
			}
		}

		var s = new FlxSprite();
		s.loadGraphic(bmp);
		s.antialiasing = true;
		return s;
	}

	/** 圆环（用于选中光晕） */
	public static function ring(diameter:Int, thickness:Int, color:FlxColor):FlxSprite
	{
		diameter = Std.int(Math.max(4, diameter));
		var bmp:BitmapData = new BitmapData(diameter, diameter, true, 0x00000000);
		var r:Float = diameter / 2;
		var outer:Float = r * r;
		var inner:Float = (r - thickness) * (r - thickness);

		for (px in 0...diameter)
		{
			for (py in 0...diameter)
			{
				var dx:Float = px - r + 0.5;
				var dy:Float = py - r + 0.5;
				var d:Float = dx * dx + dy * dy;
				if (d <= outer && d >= inner)
					bmp.setPixel32(px, py, color);
			}
		}

		var s = new FlxSprite();
		s.loadGraphic(bmp);
		s.antialiasing = true;
		return s;
	}
}
#end
