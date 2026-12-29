# BEAT//DRIVE Godot rebuild
Portrait-first Godot 4 project with procedural 3D neon city/highway, perspective note travel, 2/3/4 lanes, hold/slide chart generation, scoring, combo, accuracy, touch/keyboard input and animated hit feedback.

## Run
Install Godot 4.3+, import project.godot from this folder, and run the main scene.

## Controls
Touch/click a lane, or use A/S/D/F and arrow keys.

## Implemented foundation
- Procedural 3D road, emissive lane lines and neon skyline.
- Configurable 2/3/4 lanes.
- Hold and slide note visuals and chart generation.
- Timing windows, scoring, combo, accuracy, hit flashes and camera punch.
- Apple Music Swift service source and singleton contract.

## Still required
Hold sustain validation and slide-path tracking are not fully implemented yet. Chart generation is procedural, not automatic beat detection. The Apple Music Swift source is not yet compiled into a Godot iOS plugin. No IPA has been built.

Godot iOS export requires macOS, Xcode, export templates and a compiled plugin XCFramework. See ios/README.md.
