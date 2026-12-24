# Album or Favorite.pdf inventory

This inventory covers the seven pages of `PotPlayer/Album or Favorite.pdf`.
The screenshots are Windows UI references; Windows-specific picker chrome is
not a Linux implementation requirement.

## Pages 1–2: Album/Favorites menu

| Item | Screenshot detail | Shortcut / default |
|---|---|---|
| Default | Current default album is selected | Default album |
| This PC | Opens the local computer/file view | No shortcut shown |
| Add Current Item to Favorites | Disabled in the screenshot because no media is playing | `Alt+Insert` |
| Add Current Folder to Favorites | Disabled in the screenshot because no media is playing | `Ctrl+Insert` |
| Edit Favorites... | Opens Favorites Editor | No shortcut shown |

Page 2 shows the same submenu with **Edit Favorites...** highlighted.

## Page 3: Favorites Editor

The editor displays favorite **Title** and **Path** columns and these actions:

| Action | Default / behavior visible in PDF |
|---|---|
| Add file(s)... | Opens a multi-file picker |
| Add folder... | Opens a folder picker |
| Add URL... | Opens the URL dialog on pages 6–7 |
| Delete | Removes the selected favorite |
| Edit... | Edits the selected favorite |
| Up / Down | Reorders the selected favorite |
| Add to playlist | Adds the selected favorite to the playlist |
| Play | Plays the selected favorite |
| OK / Cancel | Confirms or discards editor changes |

The screenshot shows an empty list, so no initial favorite or selected-row
defaults are specified.

## Pages 4–5: File and folder pickers

- Page 4 is a multi-file picker. Its filter choices are **All supported files**
  (selected/default), **Video files**, **Audio files**, **Playlist files**, and
  **All files (*.*)**.
- Page 5 is a folder picker with **Select Folder** and **Cancel**. No default
  folder is specified.

These native dialogs are supplied by the existing Linux `file_picker` plugin;
their Windows navigation chrome is not reproduced.

## Pages 6–7: Add URL dialog and history

The dialog includes a URL input and these options:

| Option / control | Default shown |
|---|---|
| Store only entered URLs (prevents storing URLs played in playlist) | Unchecked |
| Auto paste URLs from clipboard | Unchecked |
| Process subtitles | Unchecked |
| File URL List / Recent URL List | File URL List is selected on page 6; Recent URL List on page 7 |
| Open file location | Shown for a selected file URL |
| Clear all / Delete selected | Shown for Recent URL List |
| OK / Cancel | Confirm or dismiss |

No default URL is entered in either screenshot. The two history lists do not
show entries in the captured states.

## Linux implementation notes

- The editor supports adding files, folders, and URL favorites; deleting,
  renaming, reordering, adding to the current playlist, and playing a selected
  favorite. Changes are staged until **OK**; **Cancel** discards editor
  changes.
- The URL picker reuses the app's recent/file URL history, without opening or
  playing the URL while adding it as a favorite.
- PotPlayer's **This PC** and Windows picker chrome have no exact Linux UI
  equivalent. The app's existing album/file navigation remains the Linux
  navigation path.
- No new system package is required. `file_picker` and URL-history storage are
  already present in the application.
