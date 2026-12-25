import '../locale_keys.dart';
import 'en.dart';

class IdTranslations {
  IdTranslations._();

  static final Map<String, String> translations = Map<String, String>.from(
      EnTranslations.translations)
    ..addAll({
      LocaleKeys.success: 'Berhasil',
      LocaleKeys.error: 'Kesalahan',
      LocaleKeys.info: 'Informasi',
      LocaleKeys.warning: 'Peringatan',
      LocaleKeys.close: 'Tutup',
      LocaleKeys.cancel: 'Batal',
      LocaleKeys.confirm: 'Konfirmasi',
      LocaleKeys.ok: 'Oke',
      LocaleKeys.save: 'Simpan',
      LocaleKeys.delete: 'Hapus',
      LocaleKeys.clearAll: 'Hapus Semua',
      LocaleKeys.noVideoPlaying: 'Tidak ada video yang sedang diputar',
      LocaleKeys.menuNavigate: 'Navigasi',
      LocaleKeys.menuOpenFile: 'Buka File',
      LocaleKeys.menuOpenRemote: 'Buka Penyimpanan Jarak Jauh',
      LocaleKeys.menuLoadSubtitle: 'Muat Subtitle',
      LocaleKeys.menuReloadSubtitle: 'Muat Ulang Subtitle',
      LocaleKeys.menuOpenScreenCapture: 'Buka Tangkapan Layar',
      LocaleKeys.menuConnect: 'Hubungkan',
      LocaleKeys.remoteConnectionName: 'Nama koneksi',
      LocaleKeys.remoteHostRootPath: 'Host / Jalur akar',
      LocaleKeys.remoteUsername: 'Nama pengguna',
      LocaleKeys.remotePassword: 'Kata sandi',
      LocaleKeys.remotePort: 'Port',
      LocaleKeys.remoteSsl: 'SSL',
      LocaleKeys.remotePassive: 'Pasif',
      LocaleKeys.remoteInvalidPort:
          'Masukkan port yang valid dari 1 sampai 65535.',
      LocaleKeys.remoteInvalidAddress:
          'Masukkan host dan jalur jarak jauh yang valid: @error',
      LocaleKeys.remoteCredentialStoreFailed:
          'Tidak dapat menyimpan kredensial jarak jauh: @error',
      LocaleKeys.remoteS3Bucket: 'Bucket S3',
      LocaleKeys.remoteS3Endpoint: 'Endpoint kompatibel S3 (opsional)',
      LocaleKeys.remoteS3Region: 'Wilayah',
      LocaleKeys.remoteS3AccessKey: 'ID access key',
      LocaleKeys.remoteS3SecretKey: 'Secret access key',
      LocaleKeys.remoteS3CredentialHint:
          'Kredensial disimpan di keyring Linux. Akses S3 menggunakan paket rclone.',
      LocaleKeys.remoteRcloneName: 'Nama remote rclone yang dikonfigurasi',
      LocaleKeys.remotePathPrefix: 'Prefiks jalur (opsional)',
      LocaleKeys.openUrlInvalid:
          'Masukkan URL dengan skema, misalnya https://.',
      LocaleKeys.openUrlInvalidHost: 'Host URL tidak valid.',
      LocaleKeys.openUrlRememberHistory: 'Simpan URL ke riwayat terbaru',
      LocaleKeys.openUrlAutoPasteClipboard:
          'Tempel URL dari clipboard secara otomatis',
      LocaleKeys.openUrlRecent: 'URL Terbaru',
      LocaleKeys.openUrlClearHistory: 'Hapus riwayat',
      LocaleKeys.openUrlFileList: 'Daftar URL File',
      LocaleKeys.openUrlRecentList: 'Daftar URL Terbaru',
      LocaleKeys.openUrlOpenFileLocation: 'Buka lokasi file',
      LocaleKeys.openUrlCouldNotOpenLocation:
          'Tidak dapat membuka lokasi file: @error',
      LocaleKeys.menuDefaultOpenAction: 'Aksi Buka Default',
      LocaleKeys.menuDefaultOpenFiles: 'File',
      LocaleKeys.menuDefaultOpenUrl: 'Buka URL',
      LocaleKeys.menuDefaultOpenFolder: 'Buka Folder',
      LocaleKeys.menuDefaultOpenNavigator: 'Buka Penjelajah File',
      LocaleKeys.menuOpenFileFilter: 'Filter Jenis File',
      LocaleKeys.openFilterSupported: 'Semua file yang didukung',
      LocaleKeys.openFilterVideo: 'File video',
      LocaleKeys.openFilterAudio: 'File audio',
      LocaleKeys.openFilterPlaylists: 'File daftar putar',
      LocaleKeys.openFilterAll: 'Semua file',
      LocaleKeys.openOptionSelected: 'dipilih',
      LocaleKeys.openFolderIncludeSubfolders: 'Sertakan subfolder',
      LocaleKeys.openFolderSelect: 'Pilih Folder',
      LocaleKeys.openFolderListFailed:
          'Tidak dapat menampilkan media di subfolder: @error',
      LocaleKeys.menuOpenVideoDevice: 'Buka Webcam/Perangkat Video',
      LocaleKeys.menuOpenAnalogTv: 'Buka TV Analog',
      LocaleKeys.menuOpenDigitalTv: 'Buka TV Digital (DVB)',
      LocaleKeys.menuOpenIptv: 'Buka IPTV',
      LocaleKeys.iptvTitle: 'Buka IPTV',
      LocaleKeys.iptvM3uUrl: 'URL playlist M3U/M3U8',
      LocaleKeys.iptvPlaylistFile: 'File playlist M3U/M3U8',
      LocaleKeys.iptvXtream: 'Xtream Codes',
      LocaleKeys.iptvServer: 'URL server',
      LocaleKeys.iptvUsername: 'Nama pengguna',
      LocaleKeys.iptvPassword: 'Kata sandi',
      LocaleKeys.iptvEpg: 'URL atau file EPG XMLTV (opsional)',
      LocaleKeys.iptvLoad: 'Muat kanal',
      LocaleKeys.iptvLoading: 'Memuat kanal dan panduan…',
      LocaleKeys.iptvNoChannels: 'Kanal IPTV tidak ditemukan.',
      LocaleKeys.iptvNow: 'Sekarang: @title',
      LocaleKeys.iptvNext: 'Berikutnya: @title',
      LocaleKeys.iptvSourceRequired: 'Masukkan atau pilih sumber IPTV.',
      LocaleKeys.iptvLoadFailed:
          'Tidak dapat memuat kanal IPTV. Periksa sumber lalu coba lagi.',
      LocaleKeys.iptvPlaybackFailed:
          'Tidak dapat memulai streaming IPTV. Periksa URL dan ketersediaan penyedia.',
      LocaleKeys.menuOpenDvd: 'Buka DVD',
      LocaleKeys.menuOpenBluRay: 'Buka Blu-ray',
      LocaleKeys.menuOpenDvdFiles: 'Buka file DVD (*.IFO)...',
      LocaleKeys.menuOpenBluRayFiles: 'Buka daftar putar Blu-ray (*.MPLS)...',
      LocaleKeys.menuOpenDiscFolder: 'Buka folder DVD/Blu-ray...',
      LocaleKeys.menuOpenDvdIso: 'Buka ISO DVD...',
      LocaleKeys.menuOpenBluRayIso: 'Buka ISO Blu-ray...',
      LocaleKeys.linuxMediaInputOnly: 'Sumber ini hanya tersedia di Linux.',
      LocaleKeys.linuxVideoDeviceNote:
          'Pilih perangkat V4L2. Pengguna harus memiliki izin untuk mengaksesnya.',
      LocaleKeys.linuxAnalogTunerNote:
          'Pilih TV tuner V4L2 yang terdeteksi. Atur frekuensi dan kontrolnya melalui Pengaturan Perangkat.',
      LocaleKeys.linuxNoVideoDevices: 'Perangkat /dev/video* tidak ditemukan.',
      LocaleKeys.linuxNoAnalogTuners:
          'Perangkat V4L2 yang melaporkan TV tuner tidak ditemukan.',
      LocaleKeys.linuxNoOpticalDevices:
          'Drive DVD atau Blu-ray tidak ditemukan.',
      LocaleKeys.linuxDeviceSettings: 'Pengaturan Perangkat',
      LocaleKeys.linuxDeviceDriver: 'Driver Linux: @driver',
      LocaleKeys.linuxNoAdjustableControls:
          'Perangkat ini tidak menyediakan kontrol integer yang dapat diubah.',
      LocaleKeys.linuxDeviceControlsUnavailable:
          'Tidak dapat membaca kontrol V4L2. Pastikan v4l-utils terpasang dan perangkat dapat diakses: @error',
      LocaleKeys.linuxControlSetFailed: 'Tidak dapat mengubah @control: @error',
      LocaleKeys.linuxTunerFrequency: 'Frekuensi tuner (MHz)',
      LocaleKeys.linuxSetTunerFrequency: 'Atur',
      LocaleKeys.linuxNoDvbFrontends:
          'Perangkat frontend DVB Linux tidak ditemukan.',
      LocaleKeys.linuxDvbDevice: 'Perangkat DVB',
      LocaleKeys.linuxDvbFrontend:
          'Adaptor @adapter / Frontend @frontend (@driver, @path)',
      LocaleKeys.linuxNoDvbScanTables:
          'Tabel frekuensi DVB tidak ditemukan. Pasang dvb-tools atau pilih file pemindaian.',
      LocaleKeys.linuxSelectDvbScanTable: 'Tabel pemindaian frekuensi',
      LocaleKeys.linuxChooseDvbScanTable: 'Pilih file pemindaian',
      LocaleKeys.linuxDvbScan: 'Pindai kanal',
      LocaleKeys.linuxDvbScanning: 'Memindai frekuensi DVB…',
      LocaleKeys.linuxDvbChannels: 'Kanal ditemukan',
      LocaleKeys.linuxDvbSavedScans: 'Hasil pemindaian tersimpan',
      LocaleKeys.linuxDvbNoChannels: 'Pemindaian tidak menemukan layanan.',
      LocaleKeys.linuxDvbScanFailed: 'Pemindaian DVB gagal: @error',
      LocaleKeys.linuxDvbScanHint:
          'Pilih tabel frekuensi wilayah/standar yang didukung tuner. Pemindaian DVB memerlukan akses perangkat.',
      LocaleKeys.linuxMediaInputFailed:
          'Tidak dapat membuka perangkat. Periksa dukungan backend, izin perangkat, dan pustaka media yang terpasang: @error',
      LocaleKeys.subtitleBackendRequired:
          'Pemuatan subtitle memerlukan backend pemutaran mpv.',
      LocaleKeys.subtitleLoadFailed: 'Tidak dapat memuat subtitle: @error',
      LocaleKeys.subtitleCombineSelectTwo:
          'Pilih setidaknya dua file subtitle SRT atau WebVTT.',
      LocaleKeys.snackSubtitleCombined: 'File subtitle digabungkan dan dimuat.',
      LocaleKeys.snackNoSupportedFilesToOpen:
          'Tidak ada file media atau daftar putar yang didukung dipilih.',
      LocaleKeys.openPlaylistTooLarge:
          'Ukuran file daftar putar terlalu besar untuk dibuka.',
      LocaleKeys.openPlaylistReadFailed:
          'Tidak dapat membaca daftar putar @file: @error',
      LocaleKeys.menuOpenUrl: 'Buka URL',
      LocaleKeys.menuOpenFolder: 'Buka Folder',
      LocaleKeys.menuOpenClipboard: 'Buka File/URL dari Clipboard',
      LocaleKeys.menuLoadExternalAudio: 'Muat Audio Eksternal',
      LocaleKeys.menuReopenCurrentItem: 'Buka Ulang Item Terakhir',
      LocaleKeys.keyboardHoldAlt: 'Tekan Alt + tombol',
      LocaleKeys.keyboardHoldCtrlAlt: 'Tekan Ctrl + Alt + tombol',
      LocaleKeys.kbdOpenFile: 'Buka File',
      LocaleKeys.kbdAddCurrentItemToFavorites:
          'Tambahkan Item Saat Ini ke Favorit',
      LocaleKeys.kbdAddCurrentFolderToFavorites:
          'Tambahkan Folder Saat Ini ke Favorit',
      LocaleKeys.kbdDefaultOpenAction: 'Aksi Buka Default',
      LocaleKeys.kbdOpenVideoDevice: 'Buka Webcam/Perangkat Video',
      LocaleKeys.kbdOpenAnalogTv: 'Buka TV Analog',
      LocaleKeys.kbdOpenDigitalTv: 'Buka TV Digital (DVB)',
      LocaleKeys.kbdOpenBluRay: 'Buka Blu-ray',
      LocaleKeys.kbdOpenUrl: 'Buka URL',
      LocaleKeys.kbdOpenFolder: 'Buka Folder',
      LocaleKeys.kbdOpenRemote: 'Buka Penyimpanan Jarak Jauh',
      LocaleKeys.kbdOpenClipboard: 'Buka File/URL dari Clipboard',
      LocaleKeys.kbdReopenCurrentItem: 'Buka Ulang Item Saat Ini/Terakhir',
      LocaleKeys.kbdLoadSubtitle: 'Muat Subtitle',
      LocaleKeys.kbdReloadSubtitle: 'Muat Ulang Subtitle',
      LocaleKeys.kbdOpenScreenCapture: 'Buka Tangkapan Layar',
      LocaleKeys.kbdBrowserWindow: 'Jendela Browser',
      LocaleKeys.kbdScreenCaptureSettings: 'Pengaturan Tangkapan Layar',
      LocaleKeys.kbdSelectCaptureArea1: 'Atur Area Tangkapan 1',
      LocaleKeys.kbdSelectCaptureArea2: 'Atur Area Tangkapan 2',
      LocaleKeys.kbdCapturePipArea1: 'Atur Area Tangkapan 1 sebagai Utama PIP',
      LocaleKeys.kbdCapturePipArea2: 'Atur Area Tangkapan 2 sebagai Utama PIP',
      LocaleKeys.snackSubtitleReloadUnavailable:
          'Tidak ada file subtitle yang dapat dimuat ulang.',
      LocaleKeys.menuAlbumFavorites: 'Album/Favorit',
      LocaleKeys.menuAddCurrentItemToFavorites:
          'Tambahkan Item Saat Ini ke Favorit',
      LocaleKeys.menuAddCurrentFolderToFavorites:
          'Tambahkan Folder Saat Ini ke Favorit',
      LocaleKeys.menuEditFavorites: 'Edit Favorit',
      LocaleKeys.favoriteEditorTitle: 'Editor Favorit',
      LocaleKeys.favoriteEditorEmpty: 'Belum ada favorit yang disimpan.',
      LocaleKeys.favoriteTitle: 'Judul',
      LocaleKeys.favoritePath: 'Jalur',
      LocaleKeys.favoriteAddFiles: 'Tambahkan file...',
      LocaleKeys.favoriteAddFolder: 'Tambahkan folder...',
      LocaleKeys.favoriteAddUrl: 'Tambahkan URL...',
      LocaleKeys.favoriteEdit: 'Edit...',
      LocaleKeys.favoriteMoveUp: 'Naik',
      LocaleKeys.favoriteMoveDown: 'Turun',
      LocaleKeys.favoriteAddToPlaylist: 'Tambahkan ke daftar putar',
      LocaleKeys.favoritePlay: 'Putar',
      LocaleKeys.favoriteRename: 'Ubah Nama Favorit',
      LocaleKeys.favoriteName: 'Nama',
      LocaleKeys.favoriteNameRequired: 'Nama favorit tidak boleh kosong.',
      LocaleKeys.favoriteInvalidUrl: 'Masukkan URL valid dengan skema.',
      LocaleKeys.favoriteAlreadyExists: 'Favorit ini sudah ada dalam daftar.',
      LocaleKeys.favoriteActionFailed: 'Aksi favorit gagal: @error',
      LocaleKeys.menuTools: 'Alat',
      LocaleKeys.menuBrowserWindow: 'Jendela Browser',
      LocaleKeys.menuCaptureFullScreen: 'Tangkap Layar Penuh',
      LocaleKeys.menuCaptureArea1: 'Tangkap Area 1',
      LocaleKeys.menuCaptureArea2: 'Tangkap Area 2',
      LocaleKeys.menuSelectCaptureArea1: 'Atur Area Tangkapan 1...',
      LocaleKeys.menuSelectCaptureArea2: 'Atur Area Tangkapan 2...',
      LocaleKeys.menuCapturePip: 'Tangkap Layar PIP',
      LocaleKeys.menuCapturePipArea1: 'PIP Layar Utama: Area Tangkapan 1',
      LocaleKeys.menuCapturePipArea2: 'PIP Layar Utama: Area Tangkapan 2',
      LocaleKeys.menuScreenCaptureSettings: 'Pengaturan Tangkapan Layar',
      LocaleKeys.browserWindowTitle: 'Buka Jendela Browser',
      LocaleKeys.browserAddress: 'Alamat web',
      LocaleKeys.browserInvalidAddress:
          'Masukkan alamat HTTP atau HTTPS yang valid.',
      LocaleKeys.browserCancel: 'Batal',
      LocaleKeys.browserOpen: 'Buka',
      LocaleKeys.browserOpenFailed:
          'Tidak dapat membuka alamat browser: @error',
      LocaleKeys.captureSelectOnScreen: 'Pilih dari layar',
      LocaleKeys.captureUsePip: 'Gunakan komposisi PIP',
      LocaleKeys.captureSettingsSaved: 'Pengaturan tangkapan layar disimpan.',
      LocaleKeys.captureSettingsSave: 'Simpan',
      LocaleKeys.captureAreaDisableValidation:
          'Atur lebar dan tinggi ke 0 untuk menonaktifkan area.',
      LocaleKeys.captureAreaNumberValidation: 'Masukkan angka nol atau lebih',
      LocaleKeys.captureOutputFolder:
          'Folder keluaran (kosongkan untuk ~/Pictures/ReinPlayer)',
      LocaleKeys.captureOutputFolderHint: 'Folder Pictures bawaan',
      LocaleKeys.captureChooseOutputFolder: 'Pilih folder keluaran',
      LocaleKeys.captureAreaCoordinatesHelp:
          'Area memakai koordinat piksel desktop: X, Y, lebar, dan tinggi. Atur lebar dan tinggi ke 0 untuk menonaktifkan area.',
      LocaleKeys.capturePipPrimaryScreen: 'Layar utama',
      LocaleKeys.capturePipPrimaryAreaSelected:
          'Area utama PIP diatur ke Area Tangkapan @area.',
      LocaleKeys.capturePipWindowSize: 'Ukuran jendela PIP',
      LocaleKeys.capturePipHorizontalPosition: 'Posisi horizontal PIP',
      LocaleKeys.capturePipVerticalPosition: 'Posisi vertikal PIP',
      LocaleKeys.captureSelectionTitle: 'Pilih area layar',
      LocaleKeys.captureSelectionInstructions:
          'Seret pada tangkapan layar untuk menentukan area.',
      LocaleKeys.captureSelectionLoadFailed:
          'Tidak dapat memuat tangkapan layar: @error',
      LocaleKeys.captureUseSelection: 'Gunakan Pilihan',
      LocaleKeys.captureAreaSaved:
          'Area tangkapan @area disimpan (@width × @height px).',
      LocaleKeys.capturePipDisabled:
          'Aktifkan komposisi PIP di Pengaturan Tangkapan Layar.',
      LocaleKeys.capturePipConfigureAreas:
          'Atur kedua area tangkapan sebelum mengambil gambar PIP.',
      LocaleKeys.capturePipSaved: 'Tangkapan PIP disimpan ke @path',
      LocaleKeys.capturePipFailed: 'Tangkapan layar PIP gagal: @error',
      LocaleKeys.captureAreaSelectionFailed:
          'Tidak dapat memilih area tangkapan: @error',
      LocaleKeys.captureAreaSelectionUnsupported:
          'Pemilihan area layar hanya tersedia di Linux.',
      LocaleKeys.capturePipUnsupported:
          'Tangkapan layar PIP hanya tersedia di Linux.',
      LocaleKeys.menuClosePlayback: 'Tutup Pemutaran',
      LocaleKeys.menuPlayback: 'Pemutaran',
      LocaleKeys.playbackRepeatMode: 'Ulangi Pemutaran',
      LocaleKeys.playbackRepeatOff: 'Nonaktif',
      LocaleKeys.playbackRepeatPlaylist: 'Ulangi Daftar Putar',
      LocaleKeys.playbackRepeatCurrentItem: 'Ulangi Item Saat Ini',
      LocaleKeys.playbackShuffleMode: 'Mode Pemutaran Acak',
      LocaleKeys.playbackSettingsTitle: 'Pengaturan Pemutaran',
      LocaleKeys.playbackSkipIntroSeconds: 'Lewati intro (0–3600 detik)',
      LocaleKeys.playbackSkipOutroSeconds: 'Lewati outro (0–3600 detik)',
      LocaleKeys.playbackHideMouseCursor: 'Sembunyikan kursor saat memutar',
      LocaleKeys.playbackSeamless: 'Pemutaran tanpa jeda (GStreamer)',
      LocaleKeys.playbackSeamlessHelp:
          'Upaya terbaik di GStreamer jika item selanjutnya tersedia; backend lain memakai transisi normal.',
      LocaleKeys.playbackNextChapter: 'Bab Berikutnya',
      LocaleKeys.playbackPreviousChapter: 'Bab Sebelumnya',
      LocaleKeys.playbackChapterUnavailable:
          'Navigasi bab tidak tersedia untuk media ini.',
      LocaleKeys.playbackSkipHelp:
          'Skip intro berlaku saat memulai item baru, kecuali posisi tersimpan dipulihkan. Skip outro melanjutkan pemutaran sesuai mode ulang. Isi 0 untuk menonaktifkan.',
      LocaleKeys.playbackSecondsValidation:
          'Masukkan bilangan bulat dari 0 sampai 3600.',
      LocaleKeys.playbackSettingsSaved: 'Pengaturan pemutaran disimpan.',
      LocaleKeys.menuSubtitles: 'Subtitle',
      LocaleKeys.menuAddSubtitle: 'Tambah Subtitle',
      LocaleKeys.menuCombineSubtitle: 'Gabungkan Subtitle',
      LocaleKeys.menuDisableSubtitle: 'Nonaktifkan Subtitle',
      LocaleKeys.menuSubtitleSettings: 'Pengaturan Subtitle',
      LocaleKeys.navigatorFile: 'Penjelajah File',
      LocaleKeys.navigatorAlbum: 'Penjelajah Album',
      LocaleKeys.navigatorUrl: 'Penjelajah URL',
      LocaleKeys.navigatorMenu: 'Penjelajah Menu',
      LocaleKeys.navigatorHome: 'Beranda',
      LocaleKeys.navigatorDesktop: 'Desktop',
      LocaleKeys.navigatorDownloads: 'Unduhan',
      LocaleKeys.navigatorVideos: 'Video',
      LocaleKeys.navigatorMusic: 'Musik',
      LocaleKeys.navigatorParentFolder: 'Folder induk',
      LocaleKeys.navigatorLocation: 'Lokasi',
      LocaleKeys.navigatorGoToLocation: 'Buka lokasi',
      LocaleKeys.navigatorAddSupportedFiles:
          'Tambahkan file yang didukung ke daftar putar',
      LocaleKeys.navigatorSearchFilesFolders: 'Cari file dan folder',
      LocaleKeys.navigatorNoSupportedItems:
          'Tidak ada file atau folder yang didukung.',
      LocaleKeys.navigatorCouldNotList:
          'Tidak dapat menampilkan @path:\n@error',
      LocaleKeys.navigatorNoMediaInFolder:
          'Tidak ada file media yang didukung di folder ini.',
      LocaleKeys.navigatorAddedFilesToPlaylist:
          '@count file media ditambahkan ke daftar putar.',
      LocaleKeys.navigatorCouldNotOpenFile: 'Tidak dapat membuka @file: @error',
      LocaleKeys.navigatorMediaUrl: 'URL Media',
      LocaleKeys.navigatorOpen: 'Buka',
      LocaleKeys.navigatorNoSavedNavigators:
          'Tidak ada penjelajah URL atau jarak jauh yang tersimpan.',
      LocaleKeys.navigatorNoAlbumItems: 'Tidak ada item di album ini.',
      LocaleKeys.navigatorCouldNotOpenUrl: 'Tidak dapat membuka URL: @error',
    });
}
