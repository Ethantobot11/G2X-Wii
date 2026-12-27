package wii;

/**
   Wii has no ProcUI. This stub keeps the G2Game API shape.
**/
class ProcUI {
	public static inline var STATUS_IN_FOREGROUND:Int = 0;
	public static inline var STATUS_RELEASE_FOREGROUND:Int = 1;
	public static inline var STATUS_EXITING:Int = 2;

	public static function init():Void {}
	public static function processMessages(block:Bool = true):Int return STATUS_IN_FOREGROUND;
	public static function drawDoneRelease():Void {}
	public static function shutdown():Void {}
}
