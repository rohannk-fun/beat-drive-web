# Apple Music native integration
This Swift service uses Apple's MusicKit ApplicationMusicPlayer for catalog search and playback. It does not scrape, download or extract audio.

The Godot-facing singleton must be named MusicKitBridge and expose:
request_authorization(), search_catalog(term), play_catalog_song(id), play(), pause(), skip_next(), skip_previous(), get_playback_time(), is_playing(), get_current_title().

The plugin wrapper must marshal async Swift calls back to Godot's main thread. GDScript reads get_playback_time() for the rhythm clock.

Build steps:
1. Add NSAppleMusicUsageDescription to the exported app Info.plist.
2. Enable MusicKit App Service for the app identifier.
3. Build a Godot iOS plugin static library/XCFramework using headers matching the project Godot version.
4. Include the .gdip descriptor and debug/release binaries in res://ios/plugins/.
5. Enable the plugin in the iOS export preset, export to Xcode, and build on macOS with Xcode.

This Swift file is the MusicKit service source, not a compiled Godot plugin binary or IPA. Godot needs a compiled native wrapper to register the singleton.
