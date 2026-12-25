# PotPlayer feature gap — Debian/Ubuntu `.deb`

## Scope and evidence

This comparison is limited to the Linux `.deb` product. Windows-only,
macOS, Snap, Flatpak, Arch/AUR, and portable packaging are excluded. The PDF
set is in `PotPlayer/` (18 PDFs); the checked-in spelling is case-sensitive.
[`PotPlayer/Main.pdf`](../PotPlayer/Main.pdf) contains 81 screenshot pages;
`Tools.pdf` contains 15 screenshot pages. All supplied PDFs are screenshot-
based and have no searchable text layer. See
[`inventory/Main.md`](inventory/Main.md) and
[`inventory/Tools.md`](inventory/Tools.md) for the main-menu and Tools
inventories.

Status means code-level support, not that a screenshot/menu entry exists:

- **Ada**: implemented in the tracked Linux-capable application code.
- **Sebagian**: part of the feature exists; the PotPlayer behavior set is not
  complete or relevant paths are not wired.
- **Belum**: no corresponding implementation found.
- **Tidak bisa di Linux**: exact Windows-specific behavior/API has no Linux
  counterpart; a functional alternative may still be possible.

Evidence below comes from Dart sources, `pubspec.yaml`, the Debian package
control file and `dist/build.sh`—not README claims. The baseline source files
required by current Linux playback, tools, and playlist integrations have
since been restored and wired into the Flutter application. The Navigate
group and the English (US)/Indonesian language restriction are implemented.

## Architecture and build flow verified from source

- The UI is Flutter/Dart organized by feature under `lib/features/`; the
  assembled menu is in
  [`menu_items.dart`](../lib/features/settings/views/menu/menu_items.dart).
- Keyboard handling is in
  [`keyboard_shortcut_controller.dart`](../lib/features/player_frame/controller/keyboard_shortcut_controller.dart),
  with remappable bindings persisted through the keyboard-preferences
  controller and settings model.
- Playback uses the `media_kit`/mpv player through
  [`video_player.dart`](../lib/core/video_player.dart). Linux also has a native
  Flutter MethodChannel backend in
  [`rein_player_backend_plugin.cc`](../linux/rein_player_backend_plugin.cc)
  for GStreamer and VLC, selected through the playback backend controller.
- The Debian package's runtime dependencies are declared in
  [`dist/deb/DEBIAN/control`](../dist/deb/DEBIAN/control). The actual package
  staging/build steps are in [`dist/build.sh`](../dist/build.sh); Linux CI
  runs `flutter build linux --release` before `./dist/build.sh deb`
  ([`ci-fast.yaml`](../.github/workflows/ci-fast.yaml)).
- Package creation removes `build/deb_package`, strips release-bundle
  libraries, and edits the source control file's version in place. Stage 2
  checks those paths and the current version before running it.

## Feature comparison

| Fitur | PDF dan halaman | Status (Linux) | Bukti di kode | Cara implementasi (proposal) | Kesulitan | Prioritas |
|---|---|---|---|---|---|---|
| Main menu, playback/window basics | `Main.pdf` p. 1–2; `Playback.pdf` p. 1; `Window Size.pdf` p. 1 | Sebagian | [`menu_items.dart`](../lib/features/settings/views/menu/menu_items.dart): open, playback, subtitles, audio, window size, preferences, playlist, bookmarks and A-B loop. [`window_actions_controller.dart`](../lib/features/player_frame/controller/window_actions_controller.dart): minimize/maximize/fullscreen. | Preserve existing menu/actions; add only missing items when their feature group is approved. | Rendah | P1 |
| Keyboard shortcut configuration | `Main.pdf` p. 2; `Preferences.pdf` p. 1 | Ada | [`keyboard_preferences_controller.dart`](../lib/features/settings/controller/keyboard_preferences_controller.dart) persists remappable bindings and shortcut enablement; [`keyboard_bindings_modal.dart`](../lib/features/settings/views/keyboard_bindings_modal.dart) provides the UI. Current shortcuts are not identical to PotPlayer's. | Keep current bindings and remapping; add only individual missing actions in the feature group that owns them. | Rendah | P2 |
| Navigate: File/Album/URL/Menu Navigator; chapters, bookmarks, seek navigation | `Main.pdf` p. 2; `Navigate.pdf` p. 1; `Playback.pdf` p. 1 | Sebagian | [`navigator_dialog.dart`](../lib/features/player_frame/views/navigator_dialog.dart) implements File, Album, URL, and Menu Navigator sections; F3 opens it from [`keyboard_shortcut_controller.dart`](../lib/features/player_frame/controller/keyboard_shortcut_controller.dart). Playback menu offers next/previous chapter through mpv chapter commands, GStreamer TOC boundaries, and LibVLC chapter APIs. Chapter-list browsing and title matching are not implemented. | Preserve current navigation; use native chapter metadata where each backend exposes it and report media without chapter data. | Sedang | P1 |
| Open sources and external media | `Main.pdf` p. 2; `Open.pdf` pp. 1–16 | Sebagian | [`controls_controller.dart`](../lib/features/playback/controller/controls_controller.dart), [`linux_disc_image.dart`](../lib/utils/helpers/linux_disc_image.dart), [`remote_backend.dart`](../lib/core/remote_backend.dart), [`iptv_service.dart`](../lib/utils/helpers/iptv_service.dart), [`linux_dvb.dart`](../lib/utils/helpers/linux_dvb.dart), and [`linux_video_devices.dart`](../lib/utils/helpers/linux_video_devices.dart) implement V4L2, DVB, disc structures, direct VLC DVD/Blu-ray ISO playback and read-only UDisks mounting for other supported backends, FTP/FTPS/WebDAV/HTTP, S3-compatible and rclone remote browsing, plus IPTV M3U/Xtream/XMLTV. | Preserve device/kernel ownership and backend-specific constraints. Remaining gaps: URL Process subtitles, guaranteed MPLS title selection, GStreamer Blu-ray input, Xtream VOD/catch-up/provider EPG, and physical-device/service verification. Windows BDA/drive-letter features have no direct Linux equivalent. | Sedang–tinggi | P1 |
| Album and favorites | `Main.pdf` p. 2; [`Album or Favorite.pdf`](inventory/Album-or-Favorite.md) pp. 1–7 | Sebagian | [`album_controller.dart`](../lib/features/playlist/controller/album_controller.dart) persists albums and handles favorite selection/removal; [`edit_favorites_modal.dart`](../lib/features/playlist/views/edit_favorites_modal.dart) stages add file/folder/URL, delete, rename, reorder, add-to-playlist, play, OK and Cancel. [`keyboard_shortcut_controller.dart`](../lib/features/player_frame/controller/keyboard_shortcut_controller.dart) handles remappable Alt+Insert and Ctrl+Insert actions. | Preserve album storage and existing selection; native Linux file/folder pickers replace Windows picker chrome. PotPlayer's **This PC** view has no exact Linux equivalent and remains represented by the existing local album/file navigation. | Sedang | P2 |
| Playback transport, speed, and seeking | `Playback.pdf` pp. 1, 7–11 | Sebagian | [`controls_controller.dart`](../lib/features/playback/controller/controls_controller.dart) and keyboard bindings provide play/pause, seek and previous/next. [`playback_speed_controller.dart`](../lib/features/playback/controller/playback_speed_controller.dart) steps through 0.25x–2.0x via backend rate APIs. Seek intervals are configurable; frame/keyframe, subtitle and scene jumps are not implemented as a unified PotPlayer set. | Keep current transport/speed/seek behavior. Add only confirmed Linux-backend navigation and speed options; do not claim Windows audio time-stretch modes where the backend has no equivalent. | Sedang | P1 |
| Playback repeat and shuffle modes | `Playback.pdf` pp. 1, 60–62, 66–73 | Sebagian | [`video_and_controls_controller.dart`](../lib/features/playback/controller/video_and_controls_controller.dart) applies repeat-current/repeat-playlist and opt-in random-next at completion; [`playback_repeat_policy.dart`](../lib/features/playback/controller/playback_repeat_policy.dart) and [`playback_shuffle_queue.dart`](../lib/features/playback/controller/playback_shuffle_queue.dart) implement the index policies. The existing playlist shuffle action remains separate and unchanged. | Preserve existing end behavior when repeat is disabled; extend only where backend-neutral item-completion behavior is reliable. PotPlayer-specific repeat variants beyond these modes remain unsupported. | Sedang | P1 |
| Intro/outro and chapter skipping | `Playback.pdf` pp. 12–15 | Sebagian | [`video_and_controls_controller.dart`](../lib/features/playback/controller/video_and_controls_controller.dart) applies configured time-based intro seeking unless a saved position is restored, and advances at the configured outro threshold. Playback menu's previous/next chapter actions use each backend's chapter API; GStreamer uses reported TOC chapter boundaries. Automatic chapter-title matching and chapter list display are not implemented. | Keep time-based skips backend-neutral and bounded to 0–3600 seconds; chapter navigation is best-effort and reports unavailable when media/backend metadata is absent. | Sedang–tinggi | P2 |
| Seamless playback and preload | `Playback.pdf` pp. 63–65 | Sebagian | Playback Settings enables a GStreamer `playbin` `about-to-finish` callback that sets the next `uri` on the existing pipeline; app playlist state follows the native stream-start event. mpv and VLC retain normal completion/open fallback; unsupported GStreamer sources also fall back when no transition event occurs. | Keep the setting opt-in and backend-specific; do not promise gapless output across codecs, containers, network/live sources, or other backends. Do not switch the selected backend implicitly. | Tinggi | P2 |
| Playback settings and Windows-only actions | `Playback.pdf` pp. 1, 66–73 | Sebagian | [`playback_settings_modal.dart`](../lib/features/settings/views/playback_settings_modal.dart) and [`settings.dart`](../lib/features/settings/models/settings.dart) expose persisted repeat, shuffle, intro/outro seconds, GStreamer seamless playback, and hide-cursor preferences. Cursor hiding uses Flutter's Linux mouse cursor API while playing. Screen-saver inhibition, Windows Recycle Bin, Registry/INI and process-priority actions are not implemented. | Preserve Linux-native settings and defaults; do not claim screen-saver inhibition or Windows-only actions. | Sedang–tinggi | P2 |
| Bookmark/A-B and Playlist/Album content in Playback PDF | `Playback.pdf` pp. 2–6, 16–59 | Sebagian | Existing bookmarks and A-B loop segments are implemented; pages 16–56 overlap Album/Playlist inventories. See [`Playback.md`](inventory/Playback.md), [`Album or Favorite.md`](inventory/Album-or-Favorite.md), and the Playlist gap row below. | Do not duplicate these implementations. Verify only additional bookmark/A-B timing settings in their owning feature group; handle Playlist/Album actions in their separately approved stages. | Sedang | P2 |
| Playlist sorting and controls | `Main.pdf` p. 30–81; `Playlist.pdf` p. 1 | Sebagian | Playlist and album controllers and playlist UI exist; menu exposes playlist type, load behavior, shuffle and control panel. | Implement missing sort modes and playlist operations using existing playlist state/UI. | Sedang | P2 |
| Subtitles: loading, display and styling | `Main.pdf` p. 3–14; `Subtitles.pdf` p. 1; `Open.pdf` p. 1 | Sebagian | [`subtitle_controller.dart`](../lib/features/playback/controller/subtitle_controller.dart) loads/reloads SRT/VTT/ASS/SSA and combines multiple SRT/WebVTT files on mpv; [`subtitle_settings_modal.dart`](../lib/features/settings/views/subtitle_settings_modal.dart) and `subtitle_styling_controller.dart` provide style/position controls. | Preserve current behavior; remaining subtitle track selection, timing/encoding, translation and ASS/SSA combination need separate backend validation. | Sedang–tinggi | P1 |
| Audio tracks and external audio | `Main.pdf` p. 2, 22–29; `Audio.pdf` p. 1 | Sebagian | [`audio_track_controller.dart`](../lib/features/playback/controller/audio_track_controller.dart) selects tracks and loads external audio on mpv; `media_kit` is already a dependency. | Add the missing supported audio controls through existing backend APIs; gate backend-specific capabilities clearly. | Sedang | P2 |
| Audio equalizer, presets, output/channel and effects | `Main.pdf` p. 22–29; `Audio.pdf` p. 1 | Belum | No equalizer/effects controller or working UI exists in tracked `lib/`; current audio code only covers track selection/loading. | First confirm mpv/libmpv filter and channel capabilities on target Debian packages; implement supported controls without promising Windows device/driver options. | Tinggi | P2 |
| Video processing and display controls | `Main.pdf` p. 10–14, 22–29; `Video.pdf` p. 1 | Sebagian | [`video_processing_controller.dart`](../lib/features/playback/controller/video_processing_controller.dart) applies brightness/contrast/saturation/hue through the selected native backend; [`video_and_controls_controller.dart`](../lib/features/playback/controller/video_and_controls_controller.dart) wires settings into backend switching. | Verify each property on GStreamer/VLC and retain explicit backend limits; add controls only for confirmed supported processing. | Tinggi | P1 |
| Resolution and high-resolution playback | `Main.pdf` pp. 10–14, 22–29 | Sebagian | No explicit application resolution cap is present. [`video_player.dart`](../lib/core/video_player.dart) currently sets mpv `hwdec=no`; native GStreamer/VLC frames are copied through [`rein_player_backend_plugin.cc`](../linux/rein_player_backend_plugin.cc). | Accept supported media resolutions without promising that every codec or machine can decode them in real time. Hardware decoding and 8K need per-backend testing. | Tinggi | P1 |
| Aspect ratio, frame size and window sizing | `Main.pdf` p. 2; `Aspect Ratio.pdf` p. 1; `Frame Size.pdf` p. 1; `Window Size.pdf` p. 1 | Sebagian | Window minimize/maximize/fullscreen exists. No aspect-ratio/frame-size menu implementation found in tracked Dart sources. | Add mpv-backed aspect/scale modes and window sizing separately; preserve current fullscreen/window actions. | Sedang | P2 |
| Filters and decoder selection | `Main.pdf` p. 2; `Filters.pdf` p. 1; `Video.pdf` p. 1 | Sebagian | `VideoPlayer` has a `setProperty` wrapper, but startup forces `hwdec=no`; no filter/decoder selection UI exists. | Expose only properties supported by the selected backend; provide safe defaults and make unsupported filters explicit. Exact DirectShow/Windows filter components are **tidak bisa di Linux**. | Tinggi | P2 |
| Skins, UI behavior and miscellaneous playback options | `Main.pdf` p. 2; `Skins.pdf` p. 1; `Misc.pdf` p. 1 | Sebagian | Flutter theme and custom menu exist, but no PotPlayer skin import/selector or broad misc-options dialog was found. | Map portable visual/player preferences to Flutter settings; do not reproduce Windows skin binaries or OS-specific hooks. | Sedang–tinggi | P3 |
| Tools: Browser window and navigator tabs | `Main.pdf` p. 2; `Tools.pdf` pp. 1–12; `Navigate.pdf` p. 1 | Sebagian | [`tools_controller.dart`](../lib/features/tools/controller/tools_controller.dart) opens HTTP(S) pages in an application-owned GTK/WebKitGTK browser window on Linux; the native window supports tabs, address entry, back/forward, and reload. F9 remains remappable. [`navigator_dialog.dart`](../lib/features/player_frame/views/navigator_dialog.dart) provides File/Album/URL/Menu navigation. The PDF's PotPlayer menu/subtitle integration, online-subtitle database, and Scenes tabs are not implemented. | Keep browser and player as separate native windows owned by Rein Player; restrict browser navigation to HTTP(S). Online subtitle and scene sources need a separately approved provider/source scope. | Sedang–tinggi | P2 |
| Tools: screen capture and PIP options | `Main.pdf` p. 2; `Tools.pdf` pp. 1–2, 12–15 | Sebagian | [`tools_controller.dart`](../lib/features/tools/controller/tools_controller.dart) keeps portal-based full-screen/rectangular PNG capture and adds screenshot-preview region selection, persisted area coordinates, and two-region PIP PNG composition. [`screen_capture_settings_modal.dart`](../lib/features/settings/views/screen_capture_settings_modal.dart) persists area/PIP settings; Ctrl+Alt+F1/F2 select regions, Ctrl+Alt+F3/F4 choose the PIP primary region, and **Capture PIP Screenshot** creates the composition. This is a preview selection mask, not a persistent desktop overlay; a global overlay is not portable across Wayland compositors. Cursor inclusion, broadcaster split, capture H/W mode, branded smooth filters, and other Windows-specific capture controls remain out of scope. | Preserve the desktop screenshot portal. Describe the selection mask and exported PIP screenshot as Linux behavior; do not claim parity with persistent Windows capture-window overlays or Windows-only capture options. | Sedang–tinggi | P1 |
| Control Panel | `Main.pdf` p. 2, pp. 22–29; `Tools.pdf` p. 1 | Sebagian | [`control_panel_modal.dart`](../lib/features/settings/views/control_panel_modal.dart) exposes only brightness, contrast, saturation, and hue. Main.pdf shows Audio, Video, Subtitle, and Playback tabs. F7 is not wired in the current keyboard handler. | Extend the existing panel one tab at a time using current controllers/settings; add only backend-supported controls and retain existing video sliders. | Tinggi | P1 |
| Preferences, shortcuts and dialogs | `Main.pdf` p. 2; `Preferences.pdf` p. 1 | Sebagian | [`keyboard_preferences_controller.dart`](../lib/features/settings/controller/keyboard_preferences_controller.dart) persists configurable bindings; settings cover language, click action, seek, backend and playlist behavior. English (US) and Indonesian are the only supported app languages. The broad PotPlayer preferences dialog is not present. | Add preference pages incrementally, reusing current settings/storage; preserve existing keyboard preferences and the two-language allowlist. | Tinggi | P2 |
| Playback/system information | `Main.pdf` p. 2; `System Info.pdf` (55 pages) | Sebagian | [`playback_system_info_dialog.dart`](../lib/features/settings/views/playback_system_info_dialog.dart) is wired to the menu; it reports available Linux playback/system metadata. | Compare displayed fields with the PDF and add only available Linux-relevant diagnostics, excluding Windows-only drivers/APIs. | Sedang | P3 |
| PotPlayer-specific Windows decoders and graphics APIs | `Video.pdf`, `Filters.pdf`, `System Info.pdf` (family screenshots; verify the exact page in the relevant PDF before implementation) | Tidak bisa di Linux (exact Windows APIs) | The Linux target is Flutter desktop with mpv/GStreamer/VLC package dependencies, not DirectShow/Direct3D. | Where feasible, offer an mpv/libav equivalent; do not add a Windows-only dependency or represent it as identical functionality. | Tinggi | P3 |

## Debian package and dependencies

The `.deb` build is implemented by `dist/build.sh deb`: it expects a completed
Flutter Linux release bundle under `build/linux/x64/release/bundle`, stages it,
normalizes staged directory/file permissions for Debian, and invokes
`dpkg-deb --build`. CI's Linux job runs `flutter build linux --release` before
that script.

`dist/deb/DEBIAN/control` currently declares these apt runtime packages:
`libgtk-3-0`, `libmpv2`, `libgstreamer1.0-0`,
`libgstreamer-plugins-base1.0-0`, `gstreamer1.0-plugins-base`,
`gstreamer1.0-plugins-good`, `gstreamer1.0-plugins-bad`,
`gstreamer1.0-plugins-ugly`, `gstreamer1.0-libav`, `libvlc5`, `vlc`,
`xdg-user-dirs`, `xdg-desktop-portal`, `xdg-desktop-portal-gtk`, `curl`,
`libsecret-tools`, `libdvdnav4`, `libbluray2`, `v4l-utils`, `dvb-tools`,
`rclone`, and `udisks2`.
The in-app Linux browser additionally requires the runtime package
`libwebkit2gtk-4.1-0`. When building against WebKitGTK ABI 4.0 instead, the
Debian package staging step substitutes `libwebkit2gtk-4.0-37` and labels the
artifact with `_webkit4.0`; CMake selects ABI 4.1 when available and falls back
to 4.0.
`v4l-utils` provides `v4l2-ctl` for V4L2 device controls; `dvb-tools` provides
`dvbv5-scan` and DVB scan tables. The Flutter package `path_provider`
(`^2.1.5`) stores scan results in the app support directory; it is resolved
through `flutter pub get` and has no separate apt package. The `rclone` apt
package supports configured remotes and the direct S3-compatible connection
form; S3 secret keys are passed to rclone in the child process environment.
The `udisks2` package provides `udisksctl` for mounting selected ISO images
read-only as loop devices.

The restored remote playlist/WebDAV implementation uses the `curl` executable
and `secret-tool`; these are supplied by the apt packages `curl` and
`libsecret-tools`, respectively. The Dart `xml` package (`xml: ^6.5.0`) parses
WebDAV responses; it is fetched by `flutter pub get` and has no separate apt
package. `curl` and `libsecret-tools` are available in the configured
Debian/Ubuntu apt repositories.

## Validation and packaging notes

1. The Open-stage focused tests pass, including the Open-key defaults, remote
   protocol/port defaults, playlist parser, native backend, language, and
   Navigator tests. Targeted analysis found no errors or warnings; it reports
   existing non-fatal lint infos in the playlist and keyboard-binding widgets.
   The full suite still fails on the repository's
   stale template `test/widget_test.dart`, which expects a counter app and
   constructs the player before the app's normal player initialization.
   Full-repository analysis also reports existing warnings/info in unrelated
   files.
2. The Open follow-up focused tests pass for settings serialization, subtitle
   cue merging, Linux media URI selection, shortcuts, playlist parsing, native
   backends, remote connections, and language coverage. Targeted analysis
   reports no errors or warnings; the existing keyboard modal deprecation info
   was fixed as part of the touched UI.
3. `flutter build linux --release` and `dist/build.sh deb` succeeded after the
   Open follow-up. Package metadata includes `libdvdnav4` and `libbluray2`;
   `libdvdread` is installed transitively by `libdvdnav4`.
4. `dist/build.sh deb` removes `build/deb_package`, strips libraries in the
   release bundle, and edits the source control file's version in place.
   Preserve and restore `dist/deb/DEBIAN/control` when validating a package,
   and do not overwrite unrelated user changes.
5. In this Open continuation, all 11 targeted DVB/V4L2/Open tests passed,
   targeted Dart analysis reported no issues, `flutter build linux --release`
   succeeded, and `./dist/build.sh deb` produced a Debian package whose
   metadata includes `v4l-utils`, `dvb-tools`, and `rclone`. Physical DVB,
   tuner, DVD, and Blu-ray hardware was not available for runtime validation.
6. S3/rclone/IPTV validation: all 10 focused tests passed, `dart analyze`
   completed without errors (existing informational lint notices remain in
   the remote form), the Linux release and `.deb` builds succeeded, and the
   package metadata includes `rclone`. Live S3, rclone, Xtream, and IPTV
   provider services were not available for integration testing.
7. DVD/Blu-ray ISO support: focused structure-validation tests and targeted
   Dart analysis passed; Linux release and `.deb` builds include the new
   `udisks2` dependency. VLC uses direct DVD/Blu-ray ISO source URIs; direct
   playback still requires manual validation with real images. Physical `.iso`
   playback and desktop polkit mounting for other backends need validation on
   a Debian/Ubuntu desktop.

## Current staged plan

The approved Tools stage now includes the in-app Linux Browser window, screenshot
preview area selection, and two-region PIP composition in addition to F9 and
Ctrl+Alt+F5. The Browser is a separate GTK/WebKitGTK window owned by the player
process. Capture-area selection dims the screenshot preview outside the
selection; it does not create a persistent global overlay. The PIP result is a
composed PNG, not live picture-in-picture playback. Other Tools menu groups
were not changed.

Validation on Flutter 3.35.1 / Ubuntu 24.04: focused capture-composition,
settings persistence, shortcut and localization tests passed; targeted Dart
analysis reported no issues; the Linux release build and `.deb` packaging
succeeded. The generated package depends on `libwebkit2gtk-4.1-0`. Its
build-time headers are supplied by apt package `libwebkit2gtk-4.1-dev`; the
existing native build headers are also build-only and are not `.deb`
dependencies. Desktop interaction could not be tested in the headless
environment.

Continue one menu group at a time, preserving implemented behavior and
validating with static analysis, focused tests, a Linux release build, `.deb`
packaging, and manual test steps before moving on.

1. **Tools (P1):** implemented for this stage. Keep the WebKitGTK browser,
   preview-based region selection, portal capture, and PNG PIP composition.
   Remaining Windows-specific capture options and empty online-subtitle/scene
   tabs are not Linux requirements.
2. **Playback (P1, implemented for this stage):** repeat-current/repeat-playlist,
   opt-in random-next playback, bounded time-based intro/outro skipping,
   previous/next chapter navigation using each backend's native support, and
   portable playback preferences are implemented. Opt-in seamless transitions
   use GStreamer's same-pipeline preload where available; mpv, VLC, and
   unsupported GStreamer sources use normal transitions. Preserve current
   transport, position restoration, playlist-end options, shuffle action,
   bookmarks and A-B loops. Screen-saver inhibition and Windows-only Registry/
   INI, Recycle Bin, and process-priority actions are excluded.
   Playlist/Album pages and operations in Playback.pdf remain in those groups.
3. **Album/Favorites:** implemented editor management using existing album
   storage. Verify add/edit/order/play flows, URL favorites, and the Linux
   picker behavior before moving on.
4. **Playlist:** implement missing sorting and playlist actions without
   rewriting playlist storage.
5. **Subtitles:** incrementally cover missing track/timing/encoding/translation
   actions after verifying their Linux/backend support; preserve loading and
   styling.
6. **Audio:** add supported equalizer/output/effect controls only after
   confirming the selected backend and apt runtime capabilities.
7. **Video:** expose only supported mpv-side processing controls.
8. **Filters:** add supported filters; replace exact Windows-only filters with
   clearly labeled Linux alternatives where feasible.
9. **Frame Size:** add supported scaling/margin controls.
10. **Aspect Ratio:** add supported aspect-ratio modes.
11. **Control Panel (P1):** as a separate menu group, extend the existing
    video-adjustment dialog with only controls supported by their owning
    feature groups; do not duplicate or rewrite those controls.
12. **Skins:** map portable visual preferences to Flutter theming; exclude
    Windows-only skin formats.
13. **Misc:** add portable player behavior options.
14. **Preferences:** add preference pages without replacing current settings.
15. **Playback/System Info:** add Linux-relevant diagnostics, excluding
    Windows-only driver/API fields.

The Navigate/Open groups and English (US)/Indonesian language restriction
already exist; preserve them and change them only to resolve a directly caused
conflict.

The approved Tools stage adds apt runtime dependency `libwebkit2gtk-4.1-0`
(or `libwebkit2gtk-4.0-37` for an ABI 4.0 build). The corresponding `-dev`
package is used only to build the Linux runner and is not a `.deb` runtime
dependency. No new Dart package was added.

## Manual verification — Tools implementation

The current environment has no interactive desktop session, so these checks
remain for a Debian/Ubuntu desktop:

1. Install the `.deb` on Ubuntu 24.04/26.04 and confirm apt resolves
   `libwebkit2gtk-4.1-0`; launch Rein Player and press F9. Open an HTTPS page,
   use back/forward/reload, add a tab, close a tab, and confirm non-HTTP(S)
   navigation is rejected. Verify the browser is internal to Rein Player and
   not launched in the external system browser.
2. Press Ctrl+Alt+F5, choose each **Select from screen** control, drag a
   rectangle in the captured screenshot preview, and confirm the saved pixel
   coordinates update. Cancel selection once and confirm existing settings
   remain unchanged. Repeat under both X11 and Wayland portal implementations.
3. Enable PIP and configure two non-overlapping screen regions. Use Ctrl+Alt+F3
   and F4 to select the primary region without taking a screenshot; confirm
   the menu indicates the selected primary. **Capture PIP Screenshot** should
   use that selection and save the composition to the configured directory.
   Confirm size/position sliders affect the secondary region.
4. Confirm the existing full-screen and configured-area portal captures still
   work, including cancellation/error handling. Verify F9 and Ctrl+Alt+F1–F5
   can be remapped and do not trigger while editing text.
5. Debian 12/Ubuntu 22.04 builds using WebKitGTK ABI 4.0 should declare
   `libwebkit2gtk-4.0-37` and use the `_webkit4.0` package suffix. The CI
   release path targets ABI 4.1.

## Planned manual verification — Control Panel

When the Control Panel group is approved, confirm F7 opens the panel, existing
video sliders still persist and operate on supported backends, and each added
tab exposes only controls that work on its selected backend. Check that the
dedicated Audio, Video, and Subtitle menu actions continue to work unchanged.

## Manual verification — Navigate, Open, and languages

1. On a Debian/Ubuntu desktop, launch Rein Player and switch between English
   (US) and Bahasa Indonesia in Preferences. Confirm that these are the only
   offered language choices and that Navigator/Open labels follow the selection.
2. Press **F3** or choose **Navigate** from the main menu. Confirm that File,
   Album, URL, and Menu Navigator sections are available.
3. In File Navigator, browse into a folder, return to its parent, search for a
   media filename, and confirm unsupported files are filtered. Open a file and
   use the playlist-add action.
4. In Album Navigator, select a configured album and verify its items appear.
   In URL Navigator, enter a valid media URL or select a saved remote/playlist
   entry. In Menu Navigator, expand a submenu and verify actions still invoke
   the corresponding player menu behavior.
5. From Open, use **Open File(s)** to select an audio file and a supported M3U,
   M3U8, or PLS playlist. Confirm the first media item starts and the remaining
   selected/playlist entries are queued. Verify **Ctrl+O**, **Ctrl+U**, **F2**,
   **Ctrl+V**, and **Ctrl+Y**; when a text field is focused, Ctrl+V must paste
   instead of opening the global clipboard action.
6. Use **Open FTP/WebDAV/HTTP** or **Alt+F12** to configure a test server.
   Verify protocol/SSL port defaults, credentials handling, the remote folder
   listing, and that the connection appears in Album Navigator. Do not enter
   production credentials for a test.
7. With the mpv backend selected, load a subtitle with **Alt+O**, change its
   file contents, and invoke **Reload Subtitle**/**Ctrl+Alt+Y**. Confirm that a
   non-mpv backend reports that external subtitle loading is unsupported.
8. Use **Open Screen Capture**/**Ctrl+S** and verify a screenshot is written
   to the configured output folder. Ctrl+S should not shuffle the playlist;
   the unmodified shuffle shortcut should continue to work.
9. In Open, change File Type Filter through All supported, Video, Audio,
   Playlist, and All files. Press F12 after selecting each Default Open Action
   and confirm the corresponding UI opens. Verify folder selection offers
   Include subfolders and queues supported nested media when checked.
10. Open the URL dialog, verify recent/file URL lists, history persistence,
    clipboard prefill, clear history, and local file location. Confirm URLs with
    embedded credentials are not retained in history.
11. With mpv selected, combine at least two SRT/WebVTT files and reload them.
    Confirm ASS/SSA files are not offered by the combine picker.
12. With a Linux webcam, test Open Webcam/Video Device with each available
    backend and check device permissions. If a V4L2 analog tuner is present,
    confirm the app detects its driver, opens its controls, and applies a
    supported frequency/control.
13. With a supported DVB adapter, choose an installed or custom scan table,
    scan for services, select a saved channel, and confirm GStreamer playback.
    DVB tables, signal, and services are region- and hardware-dependent.
14. Try DVD/Blu-ray drives and VIDEO_TS/BDMV folders or IFO/MPLS files only
    with backend support present. Confirm DVD playback separately on GStreamer,
    mpv, and VLC; Blu-ray and exact MPLS playlist selection remain backend
    dependent. No such hardware is available in CI.
15. Use Open Remote Storage to create a direct S3-compatible connection and
    browse a configured rclone remote. Verify opening a media object and that
    the S3 secret key is stored in the Linux keyring, not in saved album data.
    Confirm the `.deb` installs the `rclone` apt dependency.
16. Use Open IPTV with a test M3U/M3U8 URL and local file; verify group filters,
    channel playback, and current/next XMLTV data. Test Xtream live channels
    with a test account; verify credentials are absent from URL history and
    persisted media locations. Provider services/codecs vary, so use test
    accounts only.

## Manual verification — Playback

1. Open **Playback > Repeat Mode** and select Off, Repeat Playlist, then Repeat
   Current Item. Verify the current item repeats only in the last mode and the
   playlist wraps only in Repeat Playlist. With Off, confirm the existing
   playlist-end behavior remains unchanged.
2. Toggle **Playback > Shuffle Playback** and finish a playlist with at least
   four distinct items. Confirm each item is selected once before the shuffled
   cycle ends; enable Repeat Playlist and confirm another cycle starts without
   immediately repeating the item that just ended. The existing **Shuffle
   Playlist** action should still reorder playlist contents separately.
3. In **Playback Settings**, set Skip Intro to a small interval and open an
   item with no saved position; confirm it seeks past the intro. Reopen an item
   with a saved playback position and confirm the saved position takes
   precedence. Set Skip Outro and confirm playback advances at the configured
   threshold; set both skip values to 0 to disable them.
4. Enable **Hide mouse cursor during playback** and confirm the cursor hides
   only while media is playing, returning when paused. Disable it and confirm
   normal cursor behavior.
5. Use **Playback > Previous Chapter** and **Next Chapter** on media with
   embedded chapter metadata using mpv, GStreamer, and VLC. Confirm the current
   chapter changes and that media without chapters reports that navigation is
   unavailable.
6. Enable **Seamless playback (GStreamer)**, select GStreamer, and play two
   compatible local media items. Confirm the next item starts through the same
   playback pipeline and the playlist state follows it. Then test a live or
   unsupported source and confirm ordinary completion/open behavior remains
   available. On mpv and VLC, confirm the setting does not switch backends and
   playback uses normal transitions. This is best-effort, not a guarantee of
   gapless output for every codec/container.
7. Repeat the repeat, skip, chapter, and cursor checks with each available
   backend. Backend availability and chapter metadata vary by host. Screen-
   saver inhibition is not implemented.

### Package validation

Build locally with `flutter build linux --release` and `./dist/build.sh deb`;
package installation automatically pulls in declared apt dependencies,
including `v4l-utils` and `dvb-tools` for V4L2 controls and DVB scanning, plus
`rclone` for S3-compatible and rclone-backed remote storage, and `udisks2`
for mounting ISO images through UDisks.
The Linux build host also needs the apt package `libmpv-dev` so CMake can find
the mpv headers and `mpv.pc`; the generated application continues to declare
the runtime package `libmpv2`, and `libmpv-dev` is not added to the `.deb`.
Existing apt dependencies include `curl`, `libsecret-tools`, `libdvdnav4`, and
`libbluray2`; apt installs the matching `libdvdread` ABI transitively. Flutter
packages `xml` and `path_provider` are resolved by `flutter pub get` and have
no separate apt packages.
