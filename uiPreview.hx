var PX = 0.0; var PY = 0.0;
var OX = 0.0; var OY = 0.0;
var CAT = 1;
var SEL = 0;
var FOLDED = false;
var SIZEV = 100;
var VIDLE = 70;
var VPRESS = 35;
var SCRMODE = 0;
var SCRNAMES = ["WINDOW", "FULLSCREEN", "16:9"];
var SCRFULL = "SCREEN: WINDOW";
var SCROLDTXT = "SCREEN: WINDOW";
var SCROLDLEN = 14;
var SCRANIM = 1.0;
var SIZP = 1.0;
var SIZEFROM = 100;
var SCR_OLD = null; var SCR_DOT = null; var SCR_CLIP = null;
var SIZE_DOT = null; var SIZE_CLIP = null;

var FL = 1.0; var FLs = 1.0; var FLt = 1.0; var FLp = 1.0;
var DIR = 0.0; var DIRs = 0.0; var DIRt = 0.0; var DIRp = 1.0;
var CATK = 1.0; var CATKs = 1.0; var CATKt = 1.0; var CATKp = 1.0;
var HH = 340.0; var HHs = 340.0; var HHt = 340.0; var HHp = 1.0;

var PANEL_TOP = null; var PANEL_MID = null; var PANEL_BOT = null;
var FOLD_I = null;
var CAT_L = null; var CAT_R = null; var CAT_TXT = null;
var SEG_ON = null;
var SEG_TXTS = [];
var SEG_GROUP = []; var SEG_RY = [];
var SEG_X = 0.0; var SEG_Y = 0.0; var SEG_W = 104.0;
var SIZE_TXT = null;
var SCR_TXT = null;
var ACT_IMG = [];
var ACT_TXT = [];
var G_DIR = [];
var G_BTNREST = [];
var G_HIT = [];
var G_HIT_BASE = [];
var GB_BASEY = [];
var IDLE_BTN = []; var PRESS_BTN = [];
var IDLE_HIT = []; var PRESS_HIT = [];
var MOVERS = [];
var BTN_IDS = []; var BTN_SPR = []; var BTN_SX = []; var BTN_SY = [];

var PREVP = false;
var DRAGC = false; var DRAG = false;
var DOX = 0.0; var DOY = 0.0; var DSX = 0.0; var DSY = 0.0;
var SLIDE = -1;
var PRESSID = "";
var PSCALE = 1.0; var PSCS = 1.0; var PSCT = 1.0; var PSCP = 1.0;

function eo(t) {
    if (t >= 1.0) return 1.0;
    return 1.0 - Math.pow(2, -10.0 * t);
}
function strip(x, y, frame, size) {
    var s = new FlxSprite(x, y);
    s.loadGraphic(Paths.image("mobile/ui/btn_strip"), true, 68, 68);
    s.animation.frameIndex = frame;
    s.antialiasing = true;
    s.updateHitbox();
    s.scale.set(size / 68, size / 68);
    s.updateHitbox();
    add(s);
    MOVERS.push(s);
    return s;
}
function img(name, x, y, w, h) {
    var s = new FlxSprite(x, y);
    s.loadGraphic(Paths.image("mobile/ui/" + name));
    s.antialiasing = true;
    s.updateHitbox();
    s.scale.set(w / s.frameWidth, h / s.frameHeight);
    s.updateHitbox();
    add(s);
    MOVERS.push(s);
    return s;
}
function txt(str, x, y, w, size, color, align) {
    var t = new FlxText(x, 0, w, str, size);
    t.setFormat(Paths.font("uniform-ultra.ttf"), size, color, align);
    t.antialiasing = true;
    t.y = y;
    add(t);
    MOVERS.push(t);
    return t;
}
function vline(x, y) {
    var s = new FlxSprite(x, y);
    s.makeGraphic(1, 34, 0xFF1B2434);
    add(s);
    MOVERS.push(s);
    return s;
}
function clampv(v, a, b) {
    if (v < a) return a;
    if (v > b) return b;
    return v;
}
function regBtn(id, sp) {
    BTN_IDS.push(id); BTN_SPR.push(sp);
    BTN_SX.push(sp.scale.x); BTN_SY.push(sp.scale.y);
}
function scaleBtn(id, k) {
    for (i in 0...BTN_IDS.length) {
        if (BTN_IDS[i] == id) {
            BTN_SPR[i].scale.set(BTN_SX[i] * k, BTN_SY[i] * k);
        }
    }
}
function setGroup(arr, a) {
    var v = a > 0.001;
    for (i in 0...arr.length) {
        arr[i].visible = v;
        arr[i].alpha = a;
    }
}
function updSlider(own, y, val) {
    var x = own[1].x;
    var w = 120 * val / 100;
    if (w < 10) w = 10;
    own[0].y = y;
    own[1].y = y;
    own[2].y = y;
    own[3].x = x + 4; own[3].y = y;
    own[3].setGraphicSize(w - 8, 8); own[3].updateHitbox();
    own[4].x = x + w - 4; own[4].y = y;
    own[5].y = y;
    own[5].text = "" + Std.int(val);
}
function makeSlider(x, y, val, pre, name, own) {
    var lab = txt(name, x - 116, y, 104, 9, 0xFF9FB3C8, "left");
    var trk = img("track", x, y, 120, 8);
    var l = img(pre + "_l", x, y, 4, 8);
    var m = img(pre + "_m", x + 4, y, 8, 8);
    var r = img(pre + "_r", x + 4, y, 4, 8);
    var v = txt("", x + 126, y, 26, 10, 0xFFC9D6E4, "right");
    own.push(lab); own.push(trk); own.push(l); own.push(m); own.push(r); own.push(v);
    updSlider(own, y, val);
}
function setVals() {
    var drop = 44.0 * (1.0 - DIR);
    var ab = FL * CATK;
    updSlider(IDLE_BTN, OY + 220 - drop, VIDLE);
    updSlider(PRESS_BTN, OY + 248 - drop, VPRESS);
    setGroup(IDLE_BTN, ab);
    setGroup(PRESS_BTN, ab);
    var ah = FL * (1.0 - CATK);
    updSlider(IDLE_HIT, OY + 94, VIDLE);
    updSlider(PRESS_HIT, OY + 122, VPRESS);
    setGroup(IDLE_HIT, ah);
    setGroup(PRESS_HIT, ah);
}
// SCREEN 切换：旧文本向左滑出淡出；新文本从左侧快速揭示（前沿是青色半圆光点）
function setScrText() {
    var actB = FL * CATK;
    if (SCRANIM >= 1.0) {
        SCR_TXT.text = SCRFULL;
        SCR_TXT.clipRect = null;
        SCR_TXT.color = 0xFF22D3EE;
        SCR_TXT.alpha = actB;
        SCR_OLD.visible = false;
        SCR_DOT.visible = false;
        return;
    }
    var t = SCRANIM;
    // 旧文本：向左滑出并淡出（前 45%）
    var q = t / 0.45;
    if (q > 1.0) q = 1.0;
    SCR_OLD.visible = actB > 0.01;
    SCR_OLD.text = SCROLDTXT;
    SCR_OLD.x = SCR_TXT.x - 26.0 * q;
    SCR_OLD.y = SCR_TXT.y;
    SCR_OLD.alpha = (1.0 - q) * actB;
    // 新文本：从左快速揭示，起始闪白一下
    var e = 1.0 - Math.pow(1.0 - t, 3.0);
    SCR_TXT.text = SCRFULL;
    SCR_TXT.color = (t < 0.18) ? 0xFFFFFFFF : 0xFF22D3EE;
    SCR_TXT.alpha = actB;
    var tw = SCR_TXT.textWidth;
    if (tw < 1.0) tw = 300.0;
    var clipX = (312.0 - tw) * 0.5 - 3.0;
    var w = (tw + 6.0) * Math.pow(t, 0.55);
    if (w < 0.5) w = 0.5;
    if (w > tw + 6.0) w = tw + 6.0;
    SCR_CLIP.x = clipX; SCR_CLIP.y = 0.0;
    SCR_CLIP.width = w; SCR_CLIP.height = 80.0;
    SCR_TXT.clipRect = SCR_CLIP;
    // 前沿青色半圆光点随揭示从左扫到右，后 30% 淡出
    var fade = 1.0 - (t - 0.55) / 0.30;
    if (fade < 0.0) fade = 0.0;
    if (fade > 1.0) fade = 1.0;
    SCR_DOT.visible = (t < 0.86) && actB > 0.01;
    SCR_DOT.x = SCR_TXT.x + clipX + w - 6.0;
    SCR_DOT.y = SCR_TXT.y + 2.0;
    SCR_DOT.alpha = fade * actB;
}
// SIZE 值变化：数字快速滚动；新数字从左侧揭示（前沿青色半圆光点）
function setSizeText() {
    var actB = FL * CATK;
    if (SIZP >= 1.0) {
        SIZE_TXT.text = "" + SIZEV + "%";
        SIZE_TXT.clipRect = null;
        SIZE_TXT.color = 0xFFE6EDF6;
        SIZE_DOT.visible = false;
        return;
    }
    var t = SIZP;
    var e = 1.0 - Math.pow(1.0 - t, 3.0);
    var cur = Math.round(SIZEFROM + (SIZEV - SIZEFROM) * e);
    SIZE_TXT.text = "" + cur + "%";
    SIZE_TXT.color = (t < 0.18) ? 0xFFFFFFFF : 0xFFE6EDF6;
    var tw = SIZE_TXT.textWidth;
    if (tw < 1.0) tw = 40.0;
    var clipX = (244.0 - tw) * 0.5 - 3.0;
    var w = (tw + 6.0) * Math.pow(t, 0.55);
    if (w < 0.5) w = 0.5;
    if (w > tw + 6.0) w = tw + 6.0;
    SIZE_CLIP.x = clipX; SIZE_CLIP.y = 0.0;
    SIZE_CLIP.width = w; SIZE_CLIP.height = 80.0;
    SIZE_TXT.clipRect = SIZE_CLIP;
    var fade = 1.0 - (t - 0.55) / 0.30;
    if (fade < 0.0) fade = 0.0;
    if (fade > 1.0) fade = 1.0;
    SIZE_DOT.visible = (t < 0.86) && actB > 0.01;
    SIZE_DOT.x = SIZE_TXT.x + clipX + w - 6.0;
    SIZE_DOT.y = SIZE_TXT.y + 3.0;
    SIZE_DOT.alpha = fade * actB;
}
function layoutAll() {
    // 面板三段九宫格：顶/底固定，中段随内容高 HH 拉伸（顶部固定、底边连续移动）
    var midH = HH - 64.0;
    if (midH < 1.0) midH = 1.0;
    PANEL_TOP.origin.set(0, 0); PANEL_TOP.offset.set(0, 0);
    PANEL_TOP.scale.set(0.5, 0.5);
    PANEL_TOP.x = PX; PANEL_TOP.y = PY;
    PANEL_MID.origin.set(0, 0); PANEL_MID.offset.set(0, 0);
    PANEL_MID.scale.set(0.5, midH / 640.0);
    PANEL_MID.x = PX; PANEL_MID.y = PY + 92.0;
    PANEL_BOT.origin.set(0, 0); PANEL_BOT.offset.set(0, 0);
    PANEL_BOT.scale.set(0.5, 0.5);
    PANEL_BOT.x = PX; PANEL_BOT.y = PY + 92.0 + midH;

    var actB = FL * CATK;
    var actH = FL * (1.0 - CATK);
    var aDir = actB * DIR;
    setGroup(G_DIR, aDir);
    setGroup(G_BTNREST, actB);
    setGroup(G_HIT, actH);
    setGroup(SEG_GROUP, CATK);

    var drop = 44.0 * (1.0 - DIR);
    for (i in 0...G_BTNREST.length) G_BTNREST[i].y = OY + GB_BASEY[i] - drop;
    for (i in 0...G_HIT.length) G_HIT[i].y = OY + G_HIT_BASE[i];
    for (i in 0...SEG_GROUP.length) SEG_GROUP[i].y = OY + 94 + SEG_RY[i];

    CAT_TXT.text = (CAT == 1) ? "Button" : "Hitbox";

    var expY = 330.0 - drop;
    var foldY = 136.0;
    if (CAT == 0) { expY = 198.0; foldY = 90.0; }

    FOLD_I.animation.frameIndex = (FL < 0.5) ? 6 : 5;

    var actY = OY + foldY + (expY - foldY) * FL;
    for (i in 0...3) {
        var aim = ACT_IMG[i];
        var atx = ACT_TXT[i];
        if (aim != null) {
            aim.y = actY;
            atx.y = actY + 11.0;
        }
    }

    setVals();
    setSizeText();
}
function syncAnim() {
    var tf = FOLDED ? 0.0 : 1.0;
    if (FLt != tf) { FLs = FL; FLt = tf; FLp = 0.0; }
    var td = 0.0;
    if (CAT == 1 && !FOLDED && SEL == 2) td = 1.0;
    if (DIRt != td) { DIRs = DIR; DIRt = td; DIRp = 0.0; }
    var tc = (CAT == 1) ? 1.0 : 0.0;
    if (CATKt != tc) { CATKs = CATK; CATKt = tc; CATKp = 0.0; }
    var th = 340.0;
    if (FOLDED) { if (CAT == 1) th = 190.0; else th = 144.0; }
    else if (CAT == 0) th = 252.0;
    else if (SEL == 2) th = 384.0;
    if (HHt != th) {
        HHs = HH; HHt = th; HHp = 0.0;
    }
}
function shiftAll(dx, dy) {
    for (i in 0...MOVERS.length) {
        MOVERS[i].x += dx;
        MOVERS[i].y += dy;
    }
}
function hitSlider(mx, my) {
    if (FL < 0.5) return -1;
    if (mx < OX + 130 || mx > OX + 250) return -1;
    var y1 = 94.0; var y2 = 122.0;
    if (CAT == 1) {
        var drop = 44.0 * (1.0 - DIR);
        y1 = 220.0 - drop; y2 = 248.0 - drop;
    }
    if (my >= OY + y1 - 8 && my <= OY + y1 + 16) return 1;
    if (my >= OY + y2 - 8 && my <= OY + y2 + 16) return 2;
    return -1;
}
function hitBtn(mx, my) {
    if (mx >= OX + 290 && mx <= OX + 326 && my >= OY + 6 && my <= OY + 42) return "fold";
    if (mx >= OX + 8 && mx <= OX + 50 && my >= OY + 46 && my <= OY + 88) return "catL";
    if (mx >= OX + 286 && mx <= OX + 328 && my >= OY + 46 && my <= OY + 88) return "catR";
    var drop = 44.0 * (1.0 - DIR);
    var expY = 330.0 - drop;
    var foldY = 136.0;
    if (CAT == 0) { expY = 198.0; foldY = 90.0; }
    var ay = OY + foldY + (expY - foldY) * FL;
    for (i in 0...3) {
        var bx = OX + 18 + i * 104;
        if (mx >= bx && mx <= bx + 96 && my >= ay && my <= ay + 38) {
            if (i == 0) return "save";
            if (i == 1) return "reset";
            return "exit";
        }
    }
    if (FL < 0.5) return "";
    if (CAT == 1) {
        for (i in 0...3) {
            var sx2 = OX + 14 + i * SEG_W;
            if (mx >= sx2 && mx <= sx2 + SEG_W && my >= OY + 94 && my <= OY + 128) {
                if (i == 0) return "seg0";
                if (i == 1) return "seg1";
                return "seg2";
            }
        }
        if (DIR > 0.5) {
            for (i in 0...4) {
                var dx = OX + 90 + i * 42;
                if (mx >= dx && mx <= dx + 34 && my >= OY + 136 && my <= OY + 170) {
                    if (i == 0) return "dir0";
                    if (i == 1) return "dir1";
                    if (i == 2) return "dir2";
                    return "dir3";
                }
            }
        }
        if (mx >= OX + 14 && mx <= OX + 48 && my >= OY + 178 - drop && my <= OY + 212 - drop) return "sizeM";
        if (mx >= OX + 292 && mx <= OX + 326 && my >= OY + 178 - drop && my <= OY + 212 - drop) return "sizeP";
        if (mx >= OX + 14 && mx <= OX + 326 && my >= OY + 282 - drop && my <= OY + 316 - drop) return "screen";
    }
    return "";
}
function doReset() {
    SIZEV = 100;
    VIDLE = 70;
    VPRESS = 35;
    SEL = 0;
    SCRMODE = 0;
    SCRFULL = "SCREEN: WINDOW";
    SCRANIM = 1.0;
    SIZP = 1.0;
    SIZEFROM = 100;
    setScrText();
    setSizeText();
    SEG_ON.x = SEG_X;
    for (j in 0...3) {
        SEG_TXTS[j].color = (j == 0) ? 0xFF22D3EE : 0xFF8CA3BA;
    }
    syncAnim();
    layoutAll();
}
function create() {
    var bg = new FlxSprite(0, 0).makeGraphic(FlxG.width, FlxG.height, 0xFF000000);
    add(bg);
    PX = (FlxG.width - 460) / 2;
    PY = (FlxG.height - 504) / 2;
    OX = PX + 60; OY = PY + 60;

    PANEL_TOP = img("panel_top", PX, PY, 460, 92);
    PANEL_MID = img("panel_mid", PX, PY + 92, 460, HH - 64.0);
    PANEL_BOT = img("panel_bot", PX, PY + 92 + (HH - 64.0), 460, 92);

    txt("MOBILE CONTROLS", OX + 16, OY + 14, 240, 13, 0xFF22D3EE, "left");
    FOLD_I = strip(OX + 296, OY + 10, 5, 24);
    regBtn("fold", FOLD_I);

    CAT_L = strip(OX + 14, OY + 52, 1, 30);
    regBtn("catL", CAT_L);
    CAT_TXT = txt("Button", OX + 48, OY + 58, 244, 17, 0xFFE6EDF6, "center");
    CAT_R = strip(OX + 292, OY + 52, 2, 30);
    regBtn("catR", CAT_R);

    var names = ["Pad Left", "Pad Right", "Free"];
    var segBar = img("bar", OX + 14, OY + 94, 312, 34);
    SEG_GROUP.push(segBar); SEG_RY.push(0.0);
    SEG_X = OX + 14; SEG_Y = OY + 94; SEG_W = 104;
    var ln1 = vline(OX + 14 + 104, OY + 94);
    SEG_GROUP.push(ln1); SEG_RY.push(0.0);
    var ln2 = vline(OX + 14 + 208, OY + 94);
    SEG_GROUP.push(ln2); SEG_RY.push(0.0);
    SEG_ON = img("seg_on", OX + 14, OY + 94, 104, 34);
    SEG_GROUP.push(SEG_ON); SEG_RY.push(0.0);
    for (i in 0...3) {
        var sx = OX + 14 + i * SEG_W;
        var tt = txt(names[i], sx, OY + 103, SEG_W, 11, (i == 0) ? 0xFF22D3EE : 0xFF8CA3BA, "center");
        SEG_GROUP.push(tt); SEG_RY.push(9.0);
        SEG_TXTS.push(tt);
    }
    regBtn("seg0", SEG_TXTS[0]);
    regBtn("seg1", SEG_TXTS[1]);
    regBtn("seg2", SEG_TXTS[2]);

    var nx = OX + 90;
    var d0 = strip(nx, OY + 136, 9, 34);
    var d1 = strip(nx + 42, OY + 136, 8, 34);
    var d2 = strip(nx + 84, OY + 136, 7, 34);
    var d3 = strip(nx + 126, OY + 136, 10, 34);
    G_DIR.push(d0); G_DIR.push(d1); G_DIR.push(d2); G_DIR.push(d3);
    regBtn("dir0", d0); regBtn("dir1", d1); regBtn("dir2", d2); regBtn("dir3", d3);

    var sm = strip(OX + 14, OY + 178, 3, 34);
    G_BTNREST.push(sm); GB_BASEY.push(178.0);
    regBtn("sizeM", sm);
    SIZE_TXT = txt("100%", OX + 48, OY + 184, 244, 14, 0xFFE6EDF6, "center");
    G_BTNREST.push(SIZE_TXT); GB_BASEY.push(184.0);
    SIZE_DOT = img("fill_l", OX + 48, OY + 190, 12, 14);
    SIZE_DOT.visible = false;
    var sp = strip(OX + 292, OY + 178, 4, 34);
    G_BTNREST.push(sp); GB_BASEY.push(178.0);
    regBtn("sizeP", sp);

    makeSlider(OX + 130, OY + 220, VIDLE, "fill", "IDLE ALPHA", IDLE_BTN);
    makeSlider(OX + 130, OY + 248, VPRESS, "fillp", "PRESSED ALPHA", PRESS_BTN);
    makeSlider(OX + 130, OY + 94, VIDLE, "fill", "IDLE ALPHA", IDLE_HIT);
    makeSlider(OX + 130, OY + 122, VPRESS, "fillp", "PRESSED ALPHA", PRESS_HIT);

    var scb = img("bar", OX + 14, OY + 282, 312, 34);
    G_BTNREST.push(scb); GB_BASEY.push(282.0);
    SCR_TXT = txt(SCRFULL, OX + 14, OY + 292, 312, 12, 0xFF22D3EE, "center");
    G_BTNREST.push(SCR_TXT); GB_BASEY.push(292.0);
    regBtn("screen", SCR_TXT);
    SCR_OLD = txt("", OX + 14, OY + 292, 312, 12, 0xFF22D3EE, "center");
    SCR_OLD.visible = false;
    SCR_DOT = img("fill_l", OX + 14, OY + 296, 12, 14);
    SCR_DOT.visible = false;
    SCR_CLIP = Type.createInstance(Type.resolveClass("flixel.math.FlxRect"), [0.0, 0.0, 1.0, 80.0]);
    SIZE_CLIP = Type.createInstance(Type.resolveClass("flixel.math.FlxRect"), [0.0, 0.0, 1.0, 80.0]);

    var stb = img("bar", OX + 14, OY + 156, 312, 34);
    G_HIT.push(stb); G_HIT_BASE.push(156.0);
    var stt = txt("STYLE: WHITE", OX + 14, OY + 166, 312, 12, 0xFF22D3EE, "center");
    G_HIT.push(stt); G_HIT_BASE.push(166.0);

    var an = ["SAVE", "RESET", "EXIT"];
    var ai = ["btn_save", "btn_reset", "btn_exit"];
    var ac = [0xFF34D399, 0xFFFBBF24, 0xFFF472B6];
    var aid = ["save", "reset", "exit"];
    for (i in 0...3) {
        var bx = OX + 18 + i * 104;
        var ai2 = img(ai[i], bx, OY + 330, 96, 38);
        var at2 = txt(an[i], bx, OY + 341, 96, 12, ac[i], "center");
        ACT_IMG.push(ai2);
        ACT_TXT.push(at2);
        regBtn(aid[i], ai2);
        regBtn(aid[i], at2);
    }

    layoutAll();
}
function update(elapsed) {
    var mx = FlxG.mouse.x;
    var my = FlxG.mouse.y;
    var pressed = FlxG.mouse.pressed;

    var dz = elapsed / 0.2;
    if (FLp < 1.0) {
        FLp += dz;
        if (FLp >= 1.0) { FLp = 1.0; FL = FLt; }
        else FL = FLs + (FLt - FLs) * eo(FLp);
    }
    if (DIRp < 1.0) {
        DIRp += dz;
        if (DIRp >= 1.0) { DIRp = 1.0; DIR = DIRt; }
        else DIR = DIRs + (DIRt - DIRs) * eo(DIRp);
    }
    if (CATKp < 1.0) {
        CATKp += dz;
        if (CATKp >= 1.0) { CATKp = 1.0; CATK = CATKt; }
        else CATK = CATKs + (CATKt - CATKs) * eo(CATKp);
    }
    if (HHp < 1.0) {
        HHp += dz;
        if (HHp >= 1.0) { HHp = 1.0; HH = HHt; }
        else HH = HHs + (HHt - HHs) * eo(HHp);
    }
    if (PSCP < 1.0) {
        PSCP += elapsed / 0.12;
        if (PSCP >= 1.0) { PSCP = 1.0; PSCALE = PSCT; }
        else PSCALE = PSCS + (PSCT - PSCS) * eo(PSCP);
    }
    if (PRESSID != "") {
        scaleBtn(PRESSID, PSCALE);
        if (PSCT == 1.0 && PSCP >= 1.0) {
            scaleBtn(PRESSID, 1.0);
            PRESSID = "";
        }
    }
    if (SCRANIM < 1.0) {
        SCRANIM += elapsed / 0.22;
        if (SCRANIM > 1.0) SCRANIM = 1.0;
    }
    if (SIZP < 1.0) {
        SIZP += elapsed / 0.18;
        if (SIZP > 1.0) SIZP = 1.0;
    }

    layoutAll();
    setScrText();

    if (pressed && !PREVP) {
        SLIDE = -1; DRAGC = false; DRAG = false;
        DSX = mx; DSY = my;
        if (my >= PY + 60 && my <= PY + 104 && mx >= PX && mx <= PX + 460) {
            DRAGC = true;
            DOX = mx - PX; DOY = my - PY;
        } else {
            SLIDE = hitSlider(mx, my);
            if (SLIDE <= 0) {
                var hid = hitBtn(mx, my);
                if (hid != "") {
                    PRESSID = hid;
                    PSCS = PSCALE; PSCT = 0.85; PSCP = 0.0;
                }
            }
        }
    }
    if (pressed && DRAGC && !DRAG) {
        if (Math.abs(mx - DSX) > 4 || Math.abs(my - DSY) > 4) DRAG = true;
    }
    if (pressed && DRAG) {
        var npx = mx - DOX;
        var npy = my - DOY;
        shiftAll(npx - PX, npy - PY);
        PX = npx; PY = npy; OX = PX + 60; OY = PY + 60;
        layoutAll();
    }
    if (pressed && SLIDE > 0) {
        var v = clampv(Math.round((mx - (OX + 130)) / 120 * 100), 0, 100);
        if (SLIDE == 1) VIDLE = v; else VPRESS = v;
    }

    if (FlxG.mouse.justReleased) {
        if (PRESSID != "") {
            PSCS = PSCALE; PSCT = 1.0; PSCP = 0.0;
        }
        if (DRAG) {
            DRAG = false; DRAGC = false; SLIDE = -1;
            PREVP = pressed;
            return;
        }
        SLIDE = -1;
        if (mx < 80 && my > FlxG.height - 60) {
            FlxG.resetState();
            return;
        }
        if (mx >= OX + 290 && mx <= OX + 326 && my >= OY + 6 && my <= OY + 42) {
            FOLDED = !FOLDED;
            syncAnim();
            return;
        }
        if (mx >= OX + 8 && mx <= OX + 50 && my >= OY + 46 && my <= OY + 88) {
            CAT = 1 - CAT;
            syncAnim();
            return;
        }
        if (mx >= OX + 286 && mx <= OX + 328 && my >= OY + 46 && my <= OY + 88) {
            CAT = 1 - CAT;
            syncAnim();
            return;
        }

        var drop = 44.0 * (1.0 - DIR);
        var fldY = 136.0;
        var expYb = 330.0 - drop;
        if (CAT == 0) { fldY = 90.0; expYb = 198.0; }
        var ay = OY + fldY + (expYb - fldY) * FL;
        for (i in 0...3) {
            var bx = OX + 18 + i * 104;
            if (mx >= bx && mx <= bx + 96 && my >= ay && my <= ay + 38) {
                if (i == 1) doReset();
                return;
            }
        }

        if (CAT == 1) {
            for (i in 0...3) {
                var sx2 = OX + 14 + i * SEG_W;
                if (mx >= sx2 && mx <= sx2 + SEG_W && my >= OY + 94 && my <= OY + 128) {
                    SEL = i;
                    SEG_ON.x = sx2;
                    for (j in 0...3) {
                        SEG_TXTS[j].color = (j == i) ? 0xFF22D3EE : 0xFF8CA3BA;
                    }
                    syncAnim();
                    return;
                }
            }
        }
        if (CAT == 1 && FL > 0.5) {
            if (mx >= OX + 14 && mx <= OX + 48 && my >= OY + 178 - drop && my <= OY + 212 - drop) {
                SIZEFROM = SIZEV;
                SIZEV = clampv(SIZEV - 5, 50, 200);
                SIZP = 0.0;
                return;
            }
            if (mx >= OX + 292 && mx <= OX + 326 && my >= OY + 178 - drop && my <= OY + 212 - drop) {
                SIZEFROM = SIZEV;
                SIZEV = clampv(SIZEV + 5, 50, 200);
                SIZP = 0.0;
                return;
            }
            if (mx >= OX + 14 && mx <= OX + 326 && my >= OY + 282 - drop && my <= OY + 316 - drop) {
                SCROLDTXT = SCRFULL;
                SCROLDLEN = SCRFULL.length;
                SCRMODE = SCRMODE + 1;
                if (SCRMODE >= 3) SCRMODE = 0;
                SCRFULL = "SCREEN: " + SCRNAMES[SCRMODE];
                SCRANIM = 0.0;
                return;
            }
        }
    }
    PREVP = pressed;
}
