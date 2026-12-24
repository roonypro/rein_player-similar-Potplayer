enum PlaylistType {
  defaultPlaylistType,
  potPlayerPlaylistType,
}

enum DoubleClickAction {
  toggleWindowSize,
  playPause,
}

enum SeekMode {
  adaptive,
  fixed,
}

enum PlaylistLoadBehavior {
  clearAndReplace,
  appendToExisting,
}

enum ActionContext { player, playlist }

enum PlaylistEndBehavior {
  showHomeScreen,
  shutdown,
}

enum PlaybackRepeatMode {
  off,
  playlist,
  currentItem,
}

enum OpenFileFilter {
  supported,
  video,
  audio,
  playlists,
  all,
}

enum DefaultOpenAction {
  files,
  url,
  folder,
  navigator,
}
