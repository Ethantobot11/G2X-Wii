package wii;

/**
   Time helpers for Wii. Uses SDL ticks/delay when SDL is present.
**/
@:headerCode('
#include <stdint.h>
#ifdef __WII__
#include <ogc/lwp_watchdog.h>
#include <ogc/system.h>
#include <unistd.h>
static inline double g2x_time_millis() { return (double)(gettime() / TB_TIMER_CLOCK) * 1000.0; }
static inline void g2x_time_sleep(double seconds) { usleep((useconds_t)(seconds * 1000000.0)); }
#else
#include <SDL2/SDL.h>
static inline double g2x_time_millis() { return (double)SDL_GetTicks(); }
static inline void g2x_time_sleep(double seconds) { SDL_Delay((Uint32)(seconds * 1000.0)); }
#endif
')
class Time {
	public static function millis():Float return untyped __cpp__('g2x_time_millis()');
	public static function sleep(seconds:Float):Void untyped __cpp__('g2x_time_sleep({0})', seconds);
}
