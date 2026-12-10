package mobile.funkin.backend.system;

#if TOUCH_CONTROLS
import openfl.display.BitmapData;
import openfl.geom.Rectangle;
import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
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

	/** 画一条粗线（Bresenham + 圆点） */
	static function line(bmp:BitmapData, x1:Float, y1:Float, x2:Float, y2:Float, thickness:Float, color:FlxColor):Void
	{
		var dx:Float = x2 - x1;
		var dy:Float = y2 - y1;
		var len:Int = Std.int(Math.max(Math.abs(dx), Math.abs(dy)));
		if (len <= 0) return;
		var r:Float = thickness * 0.5;

		for (i in 0...len + 1)
		{
			var t:Float = i / len;
			var px:Float = x1 + dx * t;
			var py:Float = y1 + dy * t;
			var ri:Int = Std.int(r);
			for (ox in -ri...ri + 1)
				for (oy in -ri...ri + 1)
				{
					var d:Float = ox * ox + oy * oy;
					if (d > r * r) continue;
					var ix:Int = Std.int(px) + ox;
					var iy:Int = Std.int(py) + oy;
					if (ix < 0 || iy < 0 || ix >= bmp.width || iy >= bmp.height) continue;
					bmp.setPixel32(ix, iy, color);
				}
		}
	}

	/** 对勾图标（保存键） */
	public static function checkIcon(size:Int, color:FlxColor = 0xFFE6EDF6):FlxSprite
	{
		var bmp:BitmapData = new BitmapData(size, size, true, 0x00000000);
		var t:Float = size * 0.11;
		line(bmp, size * 0.24, size * 0.52, size * 0.43, size * 0.72, t, color);
		line(bmp, size * 0.43, size * 0.72, size * 0.78, size * 0.28, t, color);
		var s = new FlxSprite();
		s.loadGraphic(bmp);
		s.antialiasing = true;
		return s;
	}

	/** 重置图标（圆圈 + 箭头） */
	public static function resetIcon(size:Int, color:FlxColor = 0xFFE6EDF6):FlxSprite
	{
		var bmp:BitmapData = new BitmapData(size, size, true, 0x00000000);
		var cx:Float = size * 0.5;
		var cy:Float = size * 0.5;
		var rad:Float = size * 0.30;
		var thick:Float = size * 0.11;

		// 圆环（留个缺口）
		var startDeg:Float = -60;
		var endDeg:Float = 300;
		var steps:Int = Std.int((endDeg - startDeg) * 2);
		for (i in 0...steps)
		{
			var deg:Float = startDeg + (endDeg - startDeg) * i / steps;
			var a:Float = deg * Math.PI / 180;
			var px:Float = cx + Math.cos(a) * rad;
			var py:Float = cy + Math.sin(a) * rad;
			line(bmp, px, py, px, py, thick, color);
		}

		// 箭头（缺口处的三角）
		var a2:Float = endDeg * Math.PI / 180;
		var ax:Float = cx + Math.cos(a2) * rad;
		var ay:Float = cy + Math.sin(a2) * rad;
		var as:Float = size * 0.13;
		line(bmp, ax, ay, ax - as, ay - as * 0.2, thick, color);
		line(bmp, ax, ay, ax + as * 0.15, ay + as, thick, color);

		var s = new FlxSprite();
		s.loadGraphic(bmp);
		s.antialiasing = true;
		return s;
	}

	/**
	 * 九宫格拼出任意宽高的圆角面板（四角不变形）。
	 * 素材来自网页预渲染：nine_tl/tr/bl/br 角、nine_et/eb/el/er 边、nine_ec 中心。
	 */
	public static function nineSlice(w:Float, h:Float, corner:Float = 16):FlxTypedGroup<FlxSprite>
	{
		var g = new FlxTypedGroup<FlxSprite>();
		var c:Float = corner;
		var midW:Float = Math.max(1, w - c * 2);
		var midH:Float = Math.max(1, h - c * 2);

		function put(name:String, x:Float, y:Float, sw:Float, sh:Float):Void
		{
			var sp = new FlxSprite();
			sp.loadGraphic(funkin.backend.assets.Paths.getPath("images/mobile/ui/" + name + ".png"));
			sp.antialiasing = true;
			sp.origin.set(0, 0);   // 关键：以左上为基准缩放，否则会整体偏移
			if (sp.width > 0) sp.scale.set(sw / sp.width, sh / sp.height);
			sp.setPosition(x, y);
			g.add(sp);
		}

		put("nine_tl", 0, 0, c, c);
		put("nine_tr", w - c, 0, c, c);
		put("nine_bl", 0, h - c, c, c);
		put("nine_br", w - c, h - c, c, c);
		put("nine_et", c, 0, midW, c);
		put("nine_eb", c, h - c, midW, c);
		put("nine_el", 0, c, c, midH);
		put("nine_er", w - c, c, c, midH);
		put("nine_ec", c, c, midW, midH);

		return g;
	}

	/** 矩形描边（用于选中按钮的边框） */
	public static function rectOutline(w:Int, h:Int, thickness:Int, color:FlxColor):FlxSprite
	{
		w = Std.int(Math.max(4, w));
		h = Std.int(Math.max(4, h));
		var bmp:BitmapData = new BitmapData(w, h, true, 0x00000000);
		var t:Int = Std.int(FlxMath.bound(thickness, 1, Math.min(w, h) / 2));

		for (x in 0...w)
			for (y in 0...t)
			{
				bmp.setPixel32(x, y, color);
				bmp.setPixel32(x, h - 1 - y, color);
			}

		for (y in 0...h)
			for (x in 0...t)
			{
				bmp.setPixel32(x, y, color);
				bmp.setPixel32(w - 1 - x, y, color);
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
