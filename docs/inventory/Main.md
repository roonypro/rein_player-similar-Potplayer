# PotPlayer `Main.pdf` inventory

## Source and scope

The requested path `docs/potplayer/Main.pdf` is not present in this checkout.
The supplied file is [`PotPlayer/Main.pdf`](../../PotPlayer/Main.pdf), a
screen-capture PDF with 81 pages and no searchable text layer. The other
PotPlayer menu PDFs are in the same `PotPlayer/` directory. This inventory
records the main menu and the visible related screens; detailed submenus are
also captured in the separately named PDFs.

## Main menu and visible shortcuts

The menu is shown in the main-menu screenshots (including page 2 and the
category screenshots in the companion PDFs). `>` indicates a submenu. Items
without a displayed shortcut have no shortcut legible in the screenshot.

| Menu item | Submenu / dialog | Displayed shortcut |
|---|---|---|
| Navigate | Navigation actions; see `Navigate.pdf` | F3 |
| Open | File, URL and other source-opening actions; see `Open.pdf` | — |
| Tools | Browser and capture actions; see [`Tools.md`](Tools.md) | — |
| Album/Favorites | Favorite album and folder actions; see `Album or Favorite.pdf` | — |
| Close Playback | — | F4 |
| Playback | Transport, seek, speed, repeat and playlist actions; see `Playback.pdf` | — |
| Subtitles | Subtitle selection, appearance and processing; see `Subtitles.pdf` | — |
| Video | Video output and processing; see `Video.pdf` | — |
| Audio | Audio tracks and processing; see `Audio.pdf` | — |
| Filters | Decoder/filter actions; see `Filters.pdf` | — |
| Skins | Skin selection and UI options; see `Skins.pdf` | — |
| Misc | Miscellaneous player behavior; see `Misc.pdf` | — |
| Frame Size | Frame scaling and margins; see `Frame Size.pdf` | — |
| Aspect Ratio | Aspect-ratio modes; see `Aspect Ratio.pdf` | — |
| Window Size | Window dimensions and display modes; see `Window Size.pdf` | — |
| Fullscreen (Keep AR) | Fullscreen while preserving aspect ratio | Enter |
| Fullscreen (Stretch) | Fullscreen with stretched output | Ctrl+Enter |
| Preferences... | Preferences dialog; see `Preferences.pdf` | F5 |
| Playlist... | Playlist window; see `Playlist.pdf` | F6 |
| Control Panel... | Audio, video, subtitle and playback controls | F7 |
| Playback/System Info... | Playback/system information; see `System Info.pdf` | Ctrl+F1 |
| About... | About dialog | F1 |
| Exit | — | Alt+F4 |

## Screens, options, and visible defaults

The PDF contains screenshots of the player, menu states, the control panel,
playlist, and playback UI. The visible options below are those legible in the
screenshots; the source images do not expose a separate machine-readable
defaults table. A checkmark or selected radio item is a screenshot state, not
proof that it is the factory default.

| Screen / page(s) | Visible contents | Default/value evidence |
|---|---|---|
| Main player and menu (p. 1–2) | Player window, main menu, menu accelerators listed above | p. 1 is an idle player screenshot; no global setting defaults established |
| Additional menus, submenus and option states (p. 3–14) | Further player menu states | Individual selected items are state-specific; do not treat them as universal defaults |
| Control panel (p. 22–29) | Audio tab with equalizer/preset controls; preset list includes `(Default)`, `Classical`, `Club`, `Dance`, `Full Bass`, `Full Bass & Treble`, `Full Treble`, `Laptop`, `Large Hall`, `Live`, `Loudness`, `Party`, `Pop`, `Reggae`, `Rock`, `Ska`, `Soft`, `Soft Rock`, and `Techno`; video, subtitle and playback tabs also appear | `(Default)` is selected in the audio preset screenshot; the other screenshots show changed presets/settings |
| Playlist and playback UI (p. 30–81) | Player/playlist states, sorting menu, on-screen controls and tooltips | Sorting screenshot shows `Ascending order (A to Z)` selected; other visible states are examples, not defaults |

## Dialogs and controls captured outside the main menu

- **Control Panel** (`F7`): Audio, Video, Subtitle, and Playback tabs. Screenshots
  show audio equalizer/preset selection and sliders, video adjustments, subtitle
  controls, and playback controls. The exact option behavior/defaults should be
  verified against the individual control-panel screenshots before
  implementation.
- **Playlist** (`F6`): playlist tabs (including `Default` and `This PC`), list
  controls, add/delete/sort/search actions. The sort submenu screenshot shows
  ascending/descending order, title, name, extension, size, duration, date,
  random order, release date, and folder sort, with displayed shortcuts
  Ctrl+1 through Ctrl+9 and Ctrl+0.
- **Playback/System Info** (`Ctrl+F1`): covered by `System Info.pdf`; the main
  menu screenshot establishes the entry and shortcut.
- **Preferences** (`F5`): covered by the 742-page `Preferences.pdf`; the main
  menu screenshot establishes the entry and shortcut.

## Limitations of the inventory

The reference files are screenshots rather than text documents. Options and
defaults that are not legible in a screenshot are intentionally not inferred.
The detailed menu PDFs (for example `Audio.pdf`, `Video.pdf`, and
`Subtitles.pdf`) are separate references and are compared with the code in
[`../FEATURE_GAP.md`](../FEATURE_GAP.md). No feature is considered implemented
just because its menu entry is visible in PotPlayer.
