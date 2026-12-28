package wii;

/**
   Native Wii input: GameCube PAD and Wiimote (WPAD) with Nunchuk/Classic.

   Exposes the same API surface as the Wii U backend so G2Input can stay
   mostly unchanged. The Wiimote IR pointer is surfaced through the
   "touch" API (touchX/Y/touchPressed) so the cursor-based UI works.
   Nunchuk/Classic analog sticks map to the left/right stick API, and
   Classic buttons map into the VPAD-style bit layout G2Input uses.
**/
@:headerCode('
#ifdef __WII__
#include <gccore.h>
#include <wiiuse/wpad.h>

// Last Wiimote IR pointer state (channel 0), mapped to 640x480 screen space.
static float g2x_ir_x = 320.0f;
static float g2x_ir_y = 240.0f;
static int g2x_ir_valid = 0;

// Button state is tracked here from the held bits. The SDL2 Wii event pump
// calls WPAD_ReadPending() before our update, which clears the libogc
// "buttons just pressed" (btns_d) before we can read it; computing the edges
// ourselves from the held state makes presses work on real hardware.
static unsigned int g2x_wpad_cur = 0, g2x_wpad_prev = 0;
static unsigned int g2x_classic_cur = 0, g2x_classic_prev = 0;

static void g2x_input_init() {
    PAD_Init();
    WPAD_Init();
    WPAD_SetDataFormat(WPAD_CHAN_0, WPAD_FMT_BTNS_ACC_IR);
    // Make libogc report the IR pointer directly in the 640x480 screen space
    // (its default virtual resolution is 560x420, which made the on-screen
    // cursor not match the TV/mouse position).
    WPAD_SetVRes(WPAD_CHAN_0, 640, 480);
}

// libogc maps its 560x420 IR box onto the virtual screen, but the actual
// pointing range of the sensor bar (what Wii games and the Dolphin mouse use)
// is narrower: ir.x covers ~60.7..578.3 and ir.y ~26..434 for the screen.
// Scale that range back to the full 640x480 screen so the cursor lands where
// the player points (and under the mouse in Dolphin).
static float g2x_map_ir_x(float x)
{
    float v = x * 1.2366f - 75.1f;
    if (v < 0.0f) v = 0.0f;
    if (v > 639.0f) v = 639.0f;
    return v;
}
static float g2x_map_ir_y(float y)
{
    float v = y * 1.1765f - 30.6f;
    if (v < 0.0f) v = 0.0f;
    if (v > 479.0f) v = 479.0f;
    return v;
}

static void g2x_input_update() {
    PAD_ScanPads();
    WPAD_ScanPads();
    WPADData *wd = WPAD_Data(WPAD_CHAN_0);
    g2x_wpad_prev = g2x_wpad_cur;
    g2x_wpad_cur = WPAD_ButtonsHeld(WPAD_CHAN_0);
    g2x_classic_prev = g2x_classic_cur;
    g2x_classic_cur = (wd && wd->exp.type == WPAD_EXP_CLASSIC) ? wd->exp.classic.btns_held : 0;
    if (wd && wd->ir.valid)
    {
        // WPAD_SetVRes(0, 640, 480) -> ir.x/ir.y are 0..639 x 0..479.
        g2x_ir_x = g2x_map_ir_x((float)wd->ir.x);
        g2x_ir_y = g2x_map_ir_y((float)wd->ir.y);
        g2x_ir_valid = 1;
    }
    else
    {
        g2x_ir_valid = 0;
    }
}

static void g2x_input_shutdown() {}

static u16 g2x_pad_held(int ch) { return PAD_ButtonsHeld(ch); }
static u16 g2x_pad_down(int ch) { return PAD_ButtonsDown(ch); }
static u16 g2x_pad_up(int ch) { return PAD_ButtonsUp(ch); }
static s8 g2x_pad_stickx(int ch) { return PAD_StickX(ch); }
static s8 g2x_pad_sticky(int ch) { return PAD_StickY(ch); }
static s8 g2x_pad_subx(int ch) { return PAD_SubStickX(ch); }
static s8 g2x_pad_suby(int ch) { return PAD_SubStickY(ch); }

static u32 g2x_wpad_held(int ch) { return ch == 0 ? g2x_wpad_cur : 0; }
static u32 g2x_wpad_down(int ch) { return ch == 0 ? (g2x_wpad_cur & ~g2x_wpad_prev) : 0; }
static u32 g2x_wpad_up(int ch) { return ch == 0 ? (g2x_wpad_prev & ~g2x_wpad_cur) : 0; }

// Wiimote mode: 0 = Normal (vertical remote, pointer + normal D-pad),
//               1 = Gaming (horizontal/sideways remote, rotated D-pad,
//                   no pointer). 2 = confirm (A), 1 = back (B).
static int g2x_wpad_horizontal = 0;
static void g2x_set_wpad_horizontal(int h) { g2x_wpad_horizontal = h ? 1 : 0; }

// Wiimote IR pointer, exposed as the "touch" surface. Only in vertical mode.
static int g2x_touch_pressed() { return g2x_ir_valid && !g2x_wpad_horizontal; }
static int g2x_touch_x() { return (int)g2x_ir_x; }
static int g2x_touch_y() { return (int)g2x_ir_y; }

// ---- Nunchuk / Classic analog sticks ----
static float g2x_stick_x(const struct joystick_t *js)
{
    float dx = (js->pos.x - js->center.x) / (js->max.x - js->center.x);
    if (dx > 1) dx = 1; if (dx < -1) dx = -1; return dx;
}
static float g2x_stick_y(const struct joystick_t *js)
{
    // Raw pos.y grows downward; G2Input/VPAD convention is up = +1.
    float dy = (js->pos.y - js->center.y) / (js->max.y - js->center.y);
    if (dy > 1) dy = 1; if (dy < -1) dy = -1; return -dy;
}
static int g2x_wpad_ext(int ch)
{
    WPADData *wd = WPAD_Data(ch);
    return wd ? wd->exp.type : WPAD_EXP_NONE;
}
static float g2x_remote_stick_x(int ch)
{
    WPADData *wd = WPAD_Data(ch); if (!wd) return 0;
    if (wd->exp.type == WPAD_EXP_NUNCHUK) return g2x_stick_x(&wd->exp.nunchuk.js);
    if (wd->exp.type == WPAD_EXP_CLASSIC) return g2x_stick_x(&wd->exp.classic.ljs);
    return 0;
}
static float g2x_remote_stick_y(int ch)
{
    WPADData *wd = WPAD_Data(ch); if (!wd) return 0;
    if (wd->exp.type == WPAD_EXP_NUNCHUK) return g2x_stick_y(&wd->exp.nunchuk.js);
    if (wd->exp.type == WPAD_EXP_CLASSIC) return g2x_stick_y(&wd->exp.classic.ljs);
    return 0;
}
static float g2x_remote_right_x(int ch)
{
    WPADData *wd = WPAD_Data(ch);
    if (wd && wd->exp.type == WPAD_EXP_CLASSIC) return g2x_stick_x(&wd->exp.classic.rjs);
    return 0;
}
static float g2x_remote_right_y(int ch)
{
    WPADData *wd = WPAD_Data(ch);
    if (wd && wd->exp.type == WPAD_EXP_CLASSIC) return g2x_stick_y(&wd->exp.classic.rjs);
    return 0;
}

// Classic Controller buttons -> VPAD-style bits.
static unsigned int g2x_classic_map(u32 held)
{
    unsigned int m = 0;
    if (held & WPAD_CLASSIC_BUTTON_A) m |= 0x8000;
    if (held & WPAD_CLASSIC_BUTTON_B) m |= 0x4000;
    if (held & WPAD_CLASSIC_BUTTON_X) m |= 0x2000;
    if (held & WPAD_CLASSIC_BUTTON_Y) m |= 0x1000;
    if (held & WPAD_CLASSIC_BUTTON_LEFT) m |= 0x0800;
    if (held & WPAD_CLASSIC_BUTTON_RIGHT) m |= 0x0400;
    if (held & WPAD_CLASSIC_BUTTON_UP) m |= 0x0200;
    if (held & WPAD_CLASSIC_BUTTON_DOWN) m |= 0x0100;
    if (held & WPAD_CLASSIC_BUTTON_ZL) m |= 0x0080;
    if (held & WPAD_CLASSIC_BUTTON_ZR) m |= 0x0040;
    if (held & WPAD_CLASSIC_BUTTON_FULL_L) m |= 0x0020;
    if (held & WPAD_CLASSIC_BUTTON_FULL_R) m |= 0x0010;
    if (held & WPAD_CLASSIC_BUTTON_PLUS) m |= 0x0008;
    if (held & WPAD_CLASSIC_BUTTON_MINUS) m |= 0x0004;
    return m;
}
static unsigned int g2x_classic_held() { return g2x_classic_map(g2x_classic_cur); }
static unsigned int g2x_classic_down() { return g2x_classic_map(g2x_classic_cur & ~g2x_classic_prev); }
static unsigned int g2x_classic_up() { return g2x_classic_map(g2x_classic_prev & ~g2x_classic_cur); }
#else
static void g2x_input_init() {}
static void g2x_input_update() {}
static void g2x_input_shutdown() {}
static unsigned short g2x_pad_held(int) { return 0; }
static unsigned short g2x_pad_down(int) { return 0; }
static unsigned short g2x_pad_up(int) { return 0; }
static signed char g2x_pad_stickx(int) { return 0; }
static signed char g2x_pad_sticky(int) { return 0; }
static signed char g2x_pad_subx(int) { return 0; }
static signed char g2x_pad_suby(int) { return 0; }
static unsigned int g2x_wpad_held(int) { return 0; }
static unsigned int g2x_wpad_down(int) { return 0; }
static unsigned int g2x_wpad_up(int) { return 0; }
static int g2x_touch_pressed() { return 0; }
static int g2x_touch_x() { return 0; }
static int g2x_touch_y() { return 0; }
static int g2x_wpad_ext(int) { return 0; }
static float g2x_remote_stick_x(int) { return 0; }
static float g2x_remote_stick_y(int) { return 0; }
static float g2x_remote_right_x(int) { return 0; }
static float g2x_remote_right_y(int) { return 0; }
static unsigned int g2x_classic_held() { return 0; }
static unsigned int g2x_classic_down() { return 0; }
static unsigned int g2x_classic_up() { return 0; }
#endif

// Map Wii PAD/WPAD/Classic buttons into the same VPAD-style bit layout G2Input uses.
// VPAD bits (from G2Input expectations): A=0x8000,B=0x4000,X=0x2000,Y=0x1000,
// LEFT=0x0800,RIGHT=0x0400,UP=0x0200,DOWN=0x0100,ZL=0x0080,ZR=0x0040,L=0x0020,R=0x0010,
// PLUS=0x0008,MINUS=0x0004

static unsigned int g2x_wpad_map(unsigned int w)
{
#ifdef __WII__
    unsigned int m = 0;
    if (w & WPAD_BUTTON_A) m |= 0x8000;              // A
    if (w & WPAD_BUTTON_B) m |= 0x4000;              // B
    if (w & WPAD_BUTTON_1) m |= 0x1000 | 0x4000;     // 1 = back (B)
    if (w & WPAD_BUTTON_2) m |= 0x2000 | 0x8000;     // 2 = confirm (A)
    if (g2x_wpad_horizontal) {
        // Sideways remote: the D-pad is rotated 90 deg, so the button the
        // player sees as UP is the physical LEFT one.
        if (w & WPAD_BUTTON_LEFT)  m |= 0x0200;      // UP
        if (w & WPAD_BUTTON_RIGHT) m |= 0x0100;      // DOWN
        if (w & WPAD_BUTTON_UP)    m |= 0x0400;      // RIGHT
        if (w & WPAD_BUTTON_DOWN)  m |= 0x0800;      // LEFT
    } else {
        if (w & WPAD_BUTTON_LEFT)  m |= 0x0800;      // LEFT
        if (w & WPAD_BUTTON_RIGHT) m |= 0x0400;      // RIGHT
        if (w & WPAD_BUTTON_UP)    m |= 0x0200;      // UP
        if (w & WPAD_BUTTON_DOWN)  m |= 0x0100;      // DOWN
    }
    if (w & WPAD_BUTTON_PLUS)  m |= 0x0008;
    if (w & WPAD_BUTTON_MINUS) m |= 0x0004;
    if (w & WPAD_BUTTON_HOME)  m |= 0x0002;
    return m;
#else
    (void)w; return 0;
#endif
}

static unsigned int g2x_gamepad_hold() {
#ifdef __WII__
    unsigned int m = 0;
    u16 h = g2x_pad_held(0);
    if (h & PAD_BUTTON_A) m |= 0x8000;
    if (h & PAD_BUTTON_B) m |= 0x4000;
    if (h & PAD_BUTTON_X) m |= 0x2000;
    if (h & PAD_BUTTON_Y) m |= 0x1000;
    if (h & PAD_BUTTON_LEFT) m |= 0x0800;
    if (h & PAD_BUTTON_RIGHT) m |= 0x0400;
    if (h & PAD_BUTTON_UP) m |= 0x0200;
    if (h & PAD_BUTTON_DOWN) m |= 0x0100;
    if (h & PAD_TRIGGER_L) m |= 0x0020;
    if (h & PAD_TRIGGER_R) m |= 0x0010;
    if (h & PAD_TRIGGER_Z) m |= 0x0040;
    if (h & PAD_BUTTON_START) m |= 0x0008;
    unsigned int wm = g2x_wpad_map(g2x_wpad_held(0));
    return m | wm | g2x_classic_held();
#else
    return 0;
#endif
}
static unsigned int g2x_gamepad_down() {
#ifdef __WII__
    unsigned int m = 0;
    u16 h = g2x_pad_down(0);
    if (h & PAD_BUTTON_A) m |= 0x8000;
    if (h & PAD_BUTTON_B) m |= 0x4000;
    if (h & PAD_BUTTON_X) m |= 0x2000;
    if (h & PAD_BUTTON_Y) m |= 0x1000;
    if (h & PAD_BUTTON_LEFT) m |= 0x0800;
    if (h & PAD_BUTTON_RIGHT) m |= 0x0400;
    if (h & PAD_BUTTON_UP) m |= 0x0200;
    if (h & PAD_BUTTON_DOWN) m |= 0x0100;
    if (h & PAD_TRIGGER_L) m |= 0x0020;
    if (h & PAD_TRIGGER_R) m |= 0x0010;
    if (h & PAD_TRIGGER_Z) m |= 0x0040;
    if (h & PAD_BUTTON_START) m |= 0x0008;
    unsigned int wm = g2x_wpad_map(g2x_wpad_down(0));
    return m | wm | g2x_classic_down();
#else
    return 0;
#endif
}
static unsigned int g2x_gamepad_up() {
#ifdef __WII__
    unsigned int m = 0;
    u16 h = g2x_pad_up(0);
    if (h & PAD_BUTTON_A) m |= 0x8000;
    if (h & PAD_BUTTON_B) m |= 0x4000;
    if (h & PAD_BUTTON_X) m |= 0x2000;
    if (h & PAD_BUTTON_Y) m |= 0x1000;
    if (h & PAD_BUTTON_LEFT) m |= 0x0800;
    if (h & PAD_BUTTON_RIGHT) m |= 0x0400;
    if (h & PAD_BUTTON_UP) m |= 0x0200;
    if (h & PAD_BUTTON_DOWN) m |= 0x0100;
    if (h & PAD_TRIGGER_L) m |= 0x0020;
    if (h & PAD_TRIGGER_R) m |= 0x0010;
    if (h & PAD_TRIGGER_Z) m |= 0x0040;
    if (h & PAD_BUTTON_START) m |= 0x0008;
    unsigned int wm = g2x_wpad_map(g2x_wpad_up(0));
    return m | wm | g2x_classic_up();
#else
    return 0;
#endif
}
static float g2x_left_stick_x() {
#ifdef __WII__
    float v = (float)g2x_pad_stickx(0) / 128.0f; if (v > 1) v = 1; if (v < -1) v = -1; return v;
#else
    return 0;
#endif
}
static float g2x_left_stick_y() {
#ifdef __WII__
    float v = (float)g2x_pad_sticky(0) / 128.0f; if (v > 1) v = 1; if (v < -1) v = -1; return v;
#else
    return 0;
#endif
}
static float g2x_right_stick_x() {
#ifdef __WII__
    float v = (float)g2x_pad_subx(0) / 128.0f; if (v > 1) v = 1; if (v < -1) v = -1; return v;
#else
    return 0;
#endif
}
static float g2x_right_stick_y() {
#ifdef __WII__
    float v = (float)g2x_pad_suby(0) / 128.0f; if (v > 1) v = 1; if (v < -1) v = -1; return v;
#else
    return 0;
#endif
}
')
class Input {
	public static function init():Void untyped __cpp__('g2x_input_init()');
	public static function update():Void untyped __cpp__('g2x_input_update()');
	/** Wiimote mode: true = horizontal (gaming), false = vertical (pointer/normal). */
	public static function setHorizontalMode(v:Bool):Void untyped __cpp__('g2x_set_wpad_horizontal({0} ? 1 : 0)', v);
	public static function shutdown():Void untyped __cpp__('g2x_input_shutdown()');

	// ---- GamePad-compatible API (mapped from PAD/WPAD/Classic) ----
	public static function gamepadHold():Int return untyped __cpp__('(int)g2x_gamepad_hold()');
	public static function gamepadPressed():Int return untyped __cpp__('(int)g2x_gamepad_down()');
	public static function gamepadReleased():Int return untyped __cpp__('(int)g2x_gamepad_up()');
	public static function leftStickX():Float return untyped __cpp__('g2x_left_stick_x()');
	public static function leftStickY():Float return untyped __cpp__('g2x_left_stick_y()');
	public static function rightStickX():Float return untyped __cpp__('g2x_right_stick_x()');
	public static function rightStickY():Float return untyped __cpp__('g2x_right_stick_y()');

	// Wiimote IR pointer as the "touch" surface (640x480 screen space).
	public static function touchPressed():Bool return untyped __cpp__('g2x_touch_pressed() != 0');
	public static function touchX():Int return untyped __cpp__('(int)g2x_touch_x()');
	public static function touchY():Int return untyped __cpp__('(int)g2x_touch_y()');
	public static function rawTouchX():Int return untyped __cpp__('(int)g2x_touch_x()');
	public static function rawTouchY():Int return untyped __cpp__('(int)g2x_touch_y()');
	public static function gamepadBattery():Int return 0;

	// ---- Wiimote / Nunchuk / Classic ----
	public static function remoteHold(ch:Int = 0):Int return untyped __cpp__('(int)g2x_wpad_held({0})', ch);
	public static function remotePressed(ch:Int = 0):Int return untyped __cpp__('(int)g2x_wpad_down({0})', ch);
	public static function remoteReleased(ch:Int = 0):Int return untyped __cpp__('(int)g2x_wpad_up({0})', ch);
	public static function remoteConnected(ch:Int = 0):Bool return untyped __cpp__('WPAD_Probe({0}, 0) == WPAD_ERR_NONE', ch);
	public static function remoteFormat(ch:Int = 0):Int return -1;
	public static function remoteExtension(ch:Int = 0):Int return untyped __cpp__('(int)g2x_wpad_ext({0})', ch);
	public static function remoteStickX(ch:Int = 0):Float return untyped __cpp__('g2x_remote_stick_x({0})', ch);
	public static function remoteStickY(ch:Int = 0):Float return untyped __cpp__('g2x_remote_stick_y({0})', ch);
	public static function remoteRightStickX(ch:Int = 0):Float return untyped __cpp__('g2x_remote_right_x({0})', ch);
	public static function remoteRightStickY(ch:Int = 0):Float return untyped __cpp__('g2x_remote_right_y({0})', ch);
}
