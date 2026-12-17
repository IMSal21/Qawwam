# Plan: widgets v2

From [SPEC-widgets-v2.md](../../SPEC-widgets-v2.md).

1. Core: the date lines, next adhan and progress, the week of dots and today's palm in `WidgetState`, test-first (Linux CI).
2. Shared views: the seven new faces and the improved ones; no countdown text anywhere.
3. Widget extension: eight widget kinds from one helper; the farm widgets read the saved farm picture.
4. App: save the 3D farm as a picture in the App Group whenever the farm changes.
5. Gallery pages (home, farm, lock) and UI tests with AR and EN screenshots.

Risk: rendering the RealityKit farm off screen. The widgets fall back to the flat plot grid if no picture exists.
