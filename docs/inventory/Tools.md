# PotPlayer `Tools.pdf` inventory

## Source and scope

[`PotPlayer/Tools.pdf`](../../PotPlayer/Tools.pdf) has 15 screenshot pages and
no searchable text layer. This inventory records the visible Tools menu,
Browser window, and Screen Capture Settings. Checkmarks, highlighted options,
and numeric values are screenshot states, not proof of factory defaults.

## Tools menu

The menu is visible on pp. 1–2 and 12. `>` indicates a submenu or secondary
screen.

| Menu item | Shortcut shown | Screenshot state / notes |
|---|---:|---|
| Browser Window... | F9 | Opens the Browser window shown on pp. 3–11. |
| Show/Hide Capture 1 Area | Ctrl+Alt+F1 | Disabled in the captured menu. |
| Show/Hide Capture 2 Area | Ctrl+Alt+F2 | Disabled in the captured menu. |
| PIP Primary Screen: Capture 1 Area | Ctrl+Alt+F3 | Checked in the captured menu. |
| PIP Primary Screen: Capture 2 Area | Ctrl+Alt+F4 | Unchecked in the captured menu. |
| Set Capture 1 Area... | — | Disabled in the captured menu. |
| Set Capture 2 Area... | — | Disabled in the captured menu. |
| Screen Capture Settings... | Ctrl+Alt+F5 | Opens the settings dialog on pp. 13–15. |

The surrounding main menu also displays Navigate (F3), Close Playback (F4),
Fullscreen (Keep AR) (Enter), Fullscreen (Stretch) (Ctrl+Enter), Preferences
(F5), Playlist (F6), Control Panel (F7), Playback/System Info (Ctrl+F1), About
(F1), and Exit (Alt+F4). These are recorded in [`Main.md`](Main.md).

## Browser window

| PDF page(s) | Visible screen / controls | Values and state shown |
|---|---|---|
| 3 | Browser window with Navigate, Menu, Subtitles, Online Subs Database, and additional-tab controls. Navigate lists File Navigator, Album Navigator, URL Navigator, and Menu Navigator. The title bar shows a slider, pin, and close controls. | No selected preference or default is established. |
| 4–5 | Menu tab displaying the main menu hierarchy, including the Tools submenu and other player menus. | Menu rows show their shortcuts where available; see `Main.md` and the other menu inventories. |
| 6 | Subtitles tab toolbar and menu: Add/Select Subtitles (L submenu); Show/Hide Subtitles (Alt+H); Browse/Edit/Sync Subtitles (Alt+E); Input Subtitles (Alt+P); Display on Video (TV-OUT) (Alt+I); Display on Overlay/VMR/EVR Surface (Alt+I); font renderer, style, sync, saving, stereo 3D mode, searching, translation, audio-to-subtitle creation (including real-time), copy current subtitle, bitmap/text display placement, ASS/SSA animations, opaque box border, fade, smooth output, and Subtitle Processing Settings. | Show/Hide Subtitles is checked; Overlay/VMR/EVR is selected; bitmap subtitles outside the video is checked; text subtitles inside the video is selected. These are captured states only. |
| 7–8 | Online Subs Database and Scenes (Time-based) tabs. | Empty result area says `File not found.` |
| 9–10 | Scenes (Time-based) and Scenes (Marker-based) tabs. | Empty result area; no defaults shown. |
| 11–12 | Scenes (Marker-based) and Scenes (Sub-based) tabs; p. 12 returns to the Tools menu. | Empty result area; no defaults shown. |

The subtitle menu is inventoried here only as it appears inside the Browser
window. Its broader subtitle behavior is covered by `Subtitles.pdf`; the empty
online-subtitle and scene views do not establish a provider, database, or
default source.

## Screen Capture Settings

| PDF page(s) | Option | State/value shown |
|---|---|---|
| 13–15 | Include mouse cursor | Unchecked on p. 13. |
| 13–15 | Divide screen into two frames in broadcasting mode | Unchecked on p. 13. |
| 13–15 | Always keep 1st Capture Window on top | Checked on p. 13. |
| 13–15 | Always keep 2nd Capture Window on top | Checked on p. 13. |
| 13–15 | Include translucent windows | Unchecked on p. 13. |
| 13–15 | Use H/W mode in screen capturing | Checked on p. 13. |
| 13–14 | Smooth Filter | `Daum PotPlayer low-quality smooth filter` is selected on p. 13. Choices shown on p. 14: Do not use; Windows basic smooth filter (slow); Daum PotPlayer low-, basic-, medium-, and high-quality smooth filters. |
| 13, 15 | Use PIP (Picture In Picture) | Unchecked on p. 13; checked on p. 15. The dialog explains that PIP captures two screen areas at the same time. |
| 13, 15 | Primary Screen | `Capture1 Area` is shown; p. 15 also shows `Capture2 Area` as the other choice. |
| 13, 15 | PIP Window Size | 50%. |
| 13, 15 | PIP H Position / PIP V Position | 50% / 50%. |

The PDF does not identify which settings are factory defaults: pages 13–15
show different states of the same dialog. In particular, the PIP checkbox is
unchecked on p. 13 and checked on p. 15.

## Linux `.deb` implementation comparison

- **Implemented for Linux `.deb`:** the Tools submenu has an in-app Browser
  window, full-screen capture, two configured rectangular capture actions,
  screenshot-preview region selection, two-region PIP PNG composition, and
  Screen Capture Settings. The browser is a separate GTK/WebKitGTK window
  owned by the player process (not the external system browser); it supports
  HTTP(S), multiple tabs, address entry, back/forward, and reload. F9 opens
  this window. Capture still uses the desktop screenshot portal over GDBus.
  The area picker dims the screenshot preview outside the selected rectangle
  and persists desktop-pixel coordinates. Ctrl+Alt+F1/F2 select capture areas;
  Ctrl+Alt+F3/F4 choose the PIP primary area; **Capture PIP Screenshot**
  creates the composition using that choice. Ctrl+Alt+F5 opens the settings
  dialog. Bindings remain remappable.
- **Linux adaptation / remaining differences:** the selector is an overlay on
  a screenshot preview, not a persistent overlay over the live desktop.
  Global overlays are not portable across Wayland compositors. PIP creates a
  composed PNG from two areas; it is not a live video PIP window. Existing
  rectangle fields default to 0 (disabled); PIP defaults off with Area 1
  primary and size/H/V at 50%. An empty output-directory setting falls back to
  `~/Pictures/ReinPlayer`. PotPlayer's menu/subtitle integration, online
  subtitle database and Scenes tabs are not implemented. Cursor inclusion,
  broadcaster split, capture H/W mode, branded smooth filters, and other
  Windows-specific capture controls are not claimed as Linux equivalents.
- **Portable implementation potential:** the GTK/WebKitGTK browser,
  configurable screen rectangles, and screenshot preview selection map to
  Linux desktop behavior. PotPlayer's Windows H/W capture mode, window
  transparency handling, and branded smooth filters have no direct
  one-to-one Linux API; any replacements must be described as Linux behavior,
  not exact parity. Online subtitle providers and scene databases require
  separate source/service decisions; the screenshots show only empty tabs.
- **Control Panel distinction:** the surrounding menu shows Control Panel
  (F7), but the current Rein Player dialog is a video-adjustment panel only.
  The Audio, Video, Subtitle, and Playback tabs visible in `Main.pdf` pp. 22–29
  are not all implemented.

### Existing-code evidence

- `lib/features/settings/views/menu/menu_items.dart`: Tools menu entries and
  Control Panel action.
- `lib/features/tools/controller/tools_controller.dart`: Browser Window
  dispatch, capture-area selection, PIP composition, and screenshot requests.
- `lib/features/settings/views/screen_capture_settings_modal.dart` and
  `lib/features/settings/models/settings.dart`: rectangle coordinates and
  output-directory settings/defaults.
- `linux/rein_player_backend_plugin.cc`: WebKitGTK browser window and desktop
  screenshot portal request, PNG save, and rectangle crop.
- `lib/features/settings/views/control_panel_modal.dart`: current
  brightness/contrast/saturation/hue controls.
- `lib/features/player_frame/controller/keyboard_shortcut_controller.dart`:
  remappable F9 and Ctrl+Alt+F1–F5 Browser/capture bindings.

## Dependencies and feasibility

The `.deb` adds runtime dependency `libwebkit2gtk-4.1-0` to host the in-app
browser using GTK/WebKitGTK. On systems built against WebKitGTK ABI 4.0,
packaging substitutes runtime package `libwebkit2gtk-4.0-37` and adds
`_webkit4.0` to the artifact filename. The CI Linux build installs header
package `libwebkit2gtk-4.1-dev`; Debian/Ubuntu ABI 4.0 builders need
`libwebkit2gtk-4.0-dev`. These `-dev` packages are build-time dependencies,
not `.deb` runtime dependencies. No new Dart package was added. The existing
native build headers are `libgtk-3-dev`, `libgstreamer1.0-dev`,
`libgstreamer-plugins-base1.0-dev`, `libvlc-dev`,
`libgdk-pixbuf-2.0-dev`, `libcurl4-openssl-dev`, and `libsecret-1-dev`.
