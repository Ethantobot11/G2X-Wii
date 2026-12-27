package wii;

/**
   Storage helpers for Wii (SD card / romfs stub).
**/
@:headerCode('
#ifdef __WII__
// Defined by hxcpp-wiiu\'s Wii main() (HxcppMain.h): 1 if fatInitDefault()
// mounted the SD/USB file systems in main(), 0 otherwise.
extern int hx_wii_sd_mounted;
#endif
')
class Storage {
	public static function romfsInit():Bool return false;
	public static function romfsExit():Void {}

	/** True when the Wii SD/USB file system is mounted (sd:/ paths usable). */
	public static function hasSd():Bool {
		#if wii
		return untyped __cpp__('hx_wii_sd_mounted != 0');
		#else
		return false;
		#end
	}
}
