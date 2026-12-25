# Playback.pdf inventory

This inventory covers all 73 screenshot pages in `PotPlayer/Playback.pdf`.
The screenshots show Windows UI. Windows-specific shell, registry, driver,
priority, and Recycle Bin behavior is not a Linux `.deb` requirement. A
checkbox or selected value below records the screenshot state only; it is not
assumed to be Rein Player's default.

## Pages 1–6: Playback menu and bookmarks

### Playback menu (p. 1)

| Item | Screenshot detail | Shortcut / state shown |
|---|---|---|
| Play/Pause Playback | Toggle playback | `Space` |
| Play Previous/Next Item | Playlist navigation | `PgUp` / `PgDn` |
| Chapter/Bookmark | Bookmark submenu | `H` |
| Jump (to) | Seek and frame navigation submenu | No shortcut shown |
| Speed | Playback-rate submenu | No submenu shortcut shown |
| Skip | Skip controls and setup submenu | No submenu shortcut shown |
| Playlist | Playlist actions | No shortcut shown |
| A-B Repeat | Set/operate repeat segment | `B` |
| Repeat Playback | Disable, repeat playlist, or repeat current item | No shortcut shown |
| Seamless Playback | Multi-file preload/combine options | No shortcut shown |
| Use shuffle playback mode | Toggle-style menu item | Screenshot unchecked |
| Remember playback positions | Toggle-style menu item | Screenshot unchecked |
| Hide mouse cursor during playback | Toggle-style menu item | Screenshot checked |
| Prevent screen saver during playback | Toggle-style menu item | Screenshot checked |
| Close playback when playlist ends | Toggle-style menu item | Screenshot unchecked |
| Send played and related files to Recycle Bin | Windows shell integration | Screenshot unchecked; no exact Linux equivalent |
| Show time info on tooltip when seeking | Navigation-bar tooltip option | Screenshot unchecked |
| Show thumbnail previews on navigation bar | Thumbnail option | Screenshot unchecked |
| Show markers of bookmark/chapter on nav bar | Navigation-bar marker option | Screenshot checked |
| Playback Settings... | Opens Playback Settings | No shortcut shown |

The enclosing PotPlayer menu also shows window sizing/fullscreen actions,
Preferences (`F5`), Playlist (`F6`), Control Panel (`F7`), Playback/System Info
(`Ctrl+F1`), About (`F1`), and Exit (`Alt+F4`). Those are not all Playback
features and are inventoried in their respective feature groups.

### Chapter/Bookmark submenu and editor (pp. 2–6)

- Pages 2–3 show **View bookmarks as thumbnails** (checked),
  **Auto delete the selected bookmarks** (unchecked),
  **Store bookmarks into .pbf files instead of Registry/INI** (unchecked),
  **Prompt before adding a bookmark** (unchecked),
  **Show bookmark list in this menu** (checked), and **Edit Bookmarks...**.
- Pages 4–6 show Bookmark Editor: Find field; Filter choices **List only files
  in current playlist** and **List only playing file**; bookmark list and
  thumbnail; **Add**, **Edit**, **Delete**, **Batch change time**, **Clear**,
  **Up**, **Down**, **Check bookmark**, **Edit Time**, **Edit Title**, and
  **Close**.
- The title choices visible on p. 5 are **Prologue**, **Opening**, **Ending**,
  and **Preview**. No bookmark list contents or time/title defaults are shown.
- This overlaps the already implemented Bookmark/A-B group and should not be
  reimplemented as a separate Playback feature.

## Pages 7–9: Jump (to)

The submenu includes previous/next frame and keyframe, fixed backward/forward
seeks of 5 seconds, 30 seconds, 1 minute, and 5 minutes, jump to start/middle/
end and 30 seconds before the end, subtitle navigation/position, **Time Jump**,
and scene browsing by time, marker, or subtitle. Page 8 shows the Time Jump
dialog with interval choices **5 / 30 / 60 / 300 seconds** and **Jump to
keyframe** checked. The displayed intervals are screenshot choices, not
confirmed application defaults. No shortcut is legible for the individual
commands.

## Pages 10–11: Speed

- **Default/Last used** (`Z`)
- **Decrease speed** (`X`)
- **Increase speed** (`C`)
- Audio time-stretch choices: default quality, high quality (recommended),
  audio pitch shifting, and FFmpeg audio time stretching. The screenshot
  selects FFmpeg time stretching.
- **Keep playback speed changes** is checked.

These are screenshot selections, not asserted Rein Player defaults.

## Pages 12–15: Skip

- The submenu shows **Enable skip feature** (`Shift+grave`), **Skip Intro 0 Sec.**,
  **Skip Ending 0 Sec.**, **Skip chapter(s)**, and **Skip Setup...** (pp. 12–13).
- Skip Setup covers enabling/disabling skip, intro and ending intervals,
  chapter-title matching, and interval/list management (pp. 14–15). Visible
  interval fields include start/end time, reverse, and length; the list has
  add/edit/delete-style controls and a storage-location field.
- The screenshots show zero seconds in the intro/ending actions; other numeric
  field defaults and chapter-title values are not specified.
- Linux implements bounded time-based intro/outro settings and previous/next
  chapter actions. mpv uses its native chapter command, GStreamer uses chapter
  boundaries from TOC messages, and VLC uses LibVLC chapter APIs. Chapter-title
  matching and chapter-list browsing are not implemented; availability depends
  on the media's chapter metadata and backend support.

## Pages 16–56: Album and Playlist menu/editor (overlap)

These screenshots cover Album Settings and local/remote file navigation
(pp. 16–28), followed by the Playback > Playlist submenu and its dialogs
(pp. 29–56). The playlist submenu has **Album**, **Playlist**, **Playback
Queue**, **Add & Edit**, **Remove**, **Sort by**, **Select**, **View as**, and
**Playlist Settings...** (p. 16).

Playlist Settings (pp. 42–44) shows:

- View items as **List (Recommended)** or thumbnails with at least 2–7 lines
  of details; thumbnail position **10%**, font **Segoe UI**, size **9**.
- Show/overlay icons, numbers, extensions, durations, and tooltips; override
  thumbnails with icons.
- Remember default playlist/recent URLs; sort by folder; auto-add similar
  files; detect durations after adding; insert dragged files at drop point;
  instantly play selected albums; open external DPL files as a temporary
  album; append rather than clear; reject duplicates; move focus to main
  window on manual play; sort dropped files; support FTP/WebDAV deletion; and
  filter playlist searches.
- A Hotkeys list with Add/Delete/Edit/Up/Down controls.

The page 42 screenshot has Show/overlay icons, numbers, extensions, durations,
tooltips, Remember default playlist/recent URLs, Open external DPL files as a
temporary album, and filtered playlist search checked; other visible toggles
are unchecked. These are screenshot states, not product defaults.

Pages 45–56 show a Custom Hotkey dialog organized around Playback Queue,
Add & Edit, Remove, Sort by, Select, View as, file durations, and file
information. The examples include add/open/edit/copy/paste/reorder/delete,
sorting by name/title/extension/size/duration/date and selecting items. The
key assignments are user-customizable in the screenshot and are not treated
as Rein Player defaults. Album Settings, file pickers, and URL dialogs overlap
the separately inventoried Album/Favorites and Open groups; implement or
extend them only in those owning stages.

## Pages 57–59: A-B / section repeat (overlap)

The menu covers setting/resetting points A and B; moving either point and both
points by 0.1 seconds; changing loop count; repeating previous/current/next
subtitle or marked sections; repeating 5 seconds behind the current point;
starting/stopping section repeat; remembering the A-B list; preventing
backward navigation before A; and toggling repeat-current-section (checked).
The displayed bindings include A `[`, B `]`, reset `Shift+[` / `Shift+]`,
start/stop `\`, and list setup `Shift+\` (p. 57).

Section Repeat Settings (p. 59) contains separate subtitle-section,
marked-section, and general A-B controls: number of loops, repeat delay,
start/end shift, delay-at-end toggles, and repeat-next-section toggles. The
general quick-repeat interval is shown as **5000 ms**. The screenshot shows
zero for loop counts, delays, and shifts; this is not a confirmed application
default. The feature overlaps the existing A-B loop editor, segments, and
`ABLoopController`; preserve that behavior and compare these additional
controls before proposing any extension.

## Pages 60–62: Repeat Playback

The submenu provides **Cycle Repeat Playback**, **Disable**, **Enable: Repeat
playlist**, and **Enable: Repeat playing item**. The screenshot selects
**Disable**. This is a distinct repeat mode and is not the same as the current
playlist-end choices (show home screen or shut down).

## Pages 63–65: Seamless Playback

- Modes: **Disable (Recommended)**, **Enable: Preload Multiple Files**, and
  **Enable: Preload & Combine Multiple Files**; the screenshot selects Disable.
- Settings show a maximum of **5 files**, a preload option, stream time-shift
  enabled with **10 min**, and audio storage-location controls.
- Screenshot values are not confirmed application defaults. Combining files
  without interruption depends on codec/container/backend behavior; parity
  cannot be promised across mpv, GStreamer, and VLC.
- Rein Player offers an opt-in GStreamer best-effort transition by setting the
  next URI on the existing playbin pipeline's `about-to-finish` signal. mpv, VLC,
  and unsupported GStreamer sources retain normal transitions; no backend is
  switched implicitly, and gapless output is not guaranteed for every format.

## Pages 66–73: Playback Settings

The settings dialog contains General, Playback, and navigation/progress
options, including:

- Window sizing and aspect ratio, audio speed/time-stretch, and handling of
  playback failures.
- Repeat video/audio, shuffle video/audio, and auto-load adjacent files or
  external audio.
- Window position/centering, rotation, title display, remembering video/audio
  positions, cursor hiding, and screen-saver prevention.
- Closing playback and deleting played/related files; display of time units,
  seeking tooltips, thumbnail previews, bookmark/chapter markers, and pause
  while seeking.
- Process priority and Recycle Bin operations depend on Windows APIs and have
  no exact Linux counterpart.

Pages 66–73 capture different tabs/dialog states, not one canonical default
configuration. Linux should retain existing window, saved-position, and
navigation behavior and add only portable options with clear semantics.

## Linux implementation notes

- Implemented with the current architecture: repeat-current/repeat-playlist,
  backend-native previous/next chapter actions, bounded time-based intro/outro
  skips, and best-effort same-pipeline GStreamer transitions. Playback speed
  remains available through existing backend rate APIs.
- Existing behavior to preserve: basic play/pause, previous/next playlist
  item, speed stepping, seek intervals, saved playback positions, bookmarks,
  A-B segments, and playlist-end behavior.
- Shuffle currently randomizes playlist order; it is not a persistent random
  next-item playback mode. Changing that would alter semantics and needs an
  explicit implementation stage.
- Seamless preload/combine outside GStreamer and detailed audio time-stretch
  choices remain unsupported; use ordinary backend transitions as fallback.
- Registry/INI storage, Windows shell dialogs, Recycle Bin and process
  priority are Windows-specific. Linux alternatives should use existing app
  storage and Linux desktop APIs only where there is a meaningful equivalent.
- No new application dependency is proposed at the analysis stage.
