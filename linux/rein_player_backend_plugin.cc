#include "rein_player_backend_plugin.h"

#include "backend_texture.h"

#include <flutter_linux/flutter_linux.h>
#include <gio/gio.h>
#include <gst/app/gstappsink.h>
#include <gst/video/video.h>
#include <gdk-pixbuf/gdk-pixbuf.h>
#include <vlc/vlc.h>
#include <webkit2/webkit2.h>

#include <algorithm>
#include <array>
#include <atomic>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <mutex>
#include <string>
#include <utility>
#include <vector>

namespace {

constexpr char kChannelName[] = "rein_player/native_playback";
constexpr char kPluginDataKey[] = "rein-player-native-playback-plugin";

struct FrameUpdate {
  FlTextureRegistrar* registrar;
  BackendTexture* texture;
  std::vector<uint8_t> pixels;
  uint32_t width;
  uint32_t height;
};

enum class Backend { kMpv, kGStreamer, kVlc };

struct Plugin {
  FlMethodChannel* channel = nullptr;
  FlTextureRegistrar* texture_registrar = nullptr;
  BackendTexture* texture = nullptr;
  Backend backend = Backend::kMpv;
  GstElement* pipeline = nullptr;
  GstElement* video_balance = nullptr;
  std::string source_device;
  guint bus_watch_id = 0;
  gulong about_to_finish_handler = 0;
  std::mutex transition_mutex;
  std::string pending_next_uri;
  bool transition_armed = false;
  uint64_t transition_count = 0;
  std::vector<gint64> chapter_starts;
  libvlc_instance_t* vlc_instance = nullptr;
  libvlc_media_player_t* vlc_player = nullptr;
  std::mutex vlc_frame_mutex;
  std::vector<uint8_t> vlc_frame;
  uint32_t vlc_width = 0;
  uint32_t vlc_height = 0;
  double brightness = 0;
  double contrast = 0;
  double saturation = 0;
  double hue = 0;
  bool completed = false;
  std::string error;
};

struct CaptureRequest {
  FlMethodCall* call;
  GDBusConnection* connection;
  gchar* output_path;
  gchar* expected_request_path;
  guint signal_subscription = 0;
  int references = 2;
  bool signal_reference_active = true;
  bool finished = false;
  int x;
  int y;
  int width;
  int height;
};

struct BrowserTab {
  GtkWidget* notebook;
  GtkWidget* page;
  GtkWidget* address_entry;
  WebKitWebView* web_view;
  GtkWidget* title_label;
};

GtkWidget* browser_window = nullptr;
GtkWidget* browser_notebook = nullptr;

void respond(FlMethodCall* call, FlValue* value) {
  g_autoptr(FlMethodResponse) response =
      FL_METHOD_RESPONSE(fl_method_success_response_new(value));
  fl_method_call_respond(call, response, nullptr);
}

void respond_error(FlMethodCall* call,
                   const char* code,
                   const std::string& message) {
  g_autoptr(FlMethodResponse) response =
      FL_METHOD_RESPONSE(fl_method_error_response_new(
          code, message.c_str(), nullptr));
  fl_method_call_respond(call, response, nullptr);
}

bool normalize_browser_uri(std::string* uri, std::string* error_message) {
  if (uri->find("://") == std::string::npos) {
    *uri = "https://" + *uri;
  }
  GError* error = nullptr;
  GUri* parsed = g_uri_parse(uri->c_str(), G_URI_FLAGS_NONE, &error);
  if (parsed == nullptr) {
    *error_message = error == nullptr ? "Enter a valid web address."
                                      : error->message;
    g_clear_error(&error);
    return false;
  }
  const gchar* scheme = g_uri_get_scheme(parsed);
  const gchar* host = g_uri_get_host(parsed);
  const bool valid = scheme != nullptr && host != nullptr && *host != '\0' &&
                     (g_ascii_strcasecmp(scheme, "http") == 0 ||
                      g_ascii_strcasecmp(scheme, "https") == 0);
  g_uri_unref(parsed);
  if (!valid) {
    *error_message = "Only HTTP and HTTPS addresses are supported.";
  }
  return valid;
}

bool is_http_uri(const gchar* uri) {
  if (uri == nullptr) {
    return false;
  }
  GError* error = nullptr;
  GUri* parsed = g_uri_parse(uri, G_URI_FLAGS_NONE, &error);
  if (parsed == nullptr) {
    g_clear_error(&error);
    return false;
  }
  const gchar* scheme = g_uri_get_scheme(parsed);
  const gchar* host = g_uri_get_host(parsed);
  const bool valid = scheme != nullptr && host != nullptr && *host != '\0' &&
                     (g_ascii_strcasecmp(scheme, "http") == 0 ||
                      g_ascii_strcasecmp(scheme, "https") == 0);
  g_uri_unref(parsed);
  return valid;
}

void on_browser_address_activate(GtkEntry* entry, gpointer user_data) {
  auto* tab = static_cast<BrowserTab*>(user_data);
  std::string uri = gtk_entry_get_text(entry);
  std::string error;
  if (!normalize_browser_uri(&uri, &error)) {
    gtk_widget_set_tooltip_text(GTK_WIDGET(entry), error.c_str());
    return;
  }
  gtk_widget_set_tooltip_text(GTK_WIDGET(entry), nullptr);
  webkit_web_view_load_uri(tab->web_view, uri.c_str());
}

void on_browser_load_changed(WebKitWebView* web_view,
                             WebKitLoadEvent event,
                             gpointer user_data) {
  auto* tab = static_cast<BrowserTab*>(user_data);
  if (event == WEBKIT_LOAD_COMMITTED) {
    const gchar* uri = webkit_web_view_get_uri(web_view);
    if (uri != nullptr) {
      gtk_entry_set_text(GTK_ENTRY(tab->address_entry), uri);
    }
  }
}

void on_browser_title_changed(GObject* object,
                              GParamSpec* property,
                              gpointer user_data) {
  static_cast<void>(property);
  auto* tab = static_cast<BrowserTab*>(user_data);
  const gchar* title =
      webkit_web_view_get_title(WEBKIT_WEB_VIEW(object));
  gtk_label_set_text(GTK_LABEL(tab->title_label),
                     title == nullptr || *title == '\0' ? "New Tab" : title);
}

gboolean on_browser_decide_policy(WebKitWebView* web_view,
                                  WebKitPolicyDecision* decision,
                                  WebKitPolicyDecisionType decision_type,
                                  gpointer user_data) {
  static_cast<void>(web_view);
  static_cast<void>(user_data);
  if (decision_type != WEBKIT_POLICY_DECISION_TYPE_NAVIGATION_ACTION) {
    return FALSE;
  }
  auto* navigation =
      WEBKIT_NAVIGATION_POLICY_DECISION(decision);
#if WEBKIT_CHECK_VERSION(2, 40, 0)
  WebKitNavigationAction* action =
      webkit_navigation_policy_decision_get_navigation_action(navigation);
  WebKitURIRequest* request = webkit_navigation_action_get_request(action);
#else
  WebKitURIRequest* request =
      webkit_navigation_policy_decision_get_request(navigation);
#endif
  if (is_http_uri(webkit_uri_request_get_uri(request))) {
    return FALSE;
  }
  webkit_policy_decision_ignore(decision);
  return TRUE;
}

void on_browser_go_back(GtkButton* button, gpointer user_data) {
  static_cast<void>(button);
  auto* tab = static_cast<BrowserTab*>(user_data);
  if (webkit_web_view_can_go_back(tab->web_view)) {
    webkit_web_view_go_back(tab->web_view);
  }
}

void on_browser_go_forward(GtkButton* button, gpointer user_data) {
  static_cast<void>(button);
  auto* tab = static_cast<BrowserTab*>(user_data);
  if (webkit_web_view_can_go_forward(tab->web_view)) {
    webkit_web_view_go_forward(tab->web_view);
  }
}

void on_browser_reload(GtkButton* button, gpointer user_data) {
  static_cast<void>(button);
  auto* tab = static_cast<BrowserTab*>(user_data);
  webkit_web_view_reload(tab->web_view);
}

void on_browser_tab_close(GtkButton* button, gpointer user_data) {
  static_cast<void>(button);
  auto* tab = static_cast<BrowserTab*>(user_data);
  GtkWidget* notebook = tab->notebook;
  const gint page = gtk_notebook_page_num(
      GTK_NOTEBOOK(notebook), tab->page);
  if (page >= 0) {
    gtk_notebook_remove_page(GTK_NOTEBOOK(notebook), page);
  }
  if (gtk_notebook_get_n_pages(GTK_NOTEBOOK(notebook)) == 0 &&
      browser_window != nullptr) {
    gtk_widget_destroy(browser_window);
  }
}

void destroy_browser_tab(gpointer user_data) {
  delete static_cast<BrowserTab*>(user_data);
}

BrowserTab* create_browser_tab(const gchar* uri) {
  GtkWidget* page = gtk_box_new(GTK_ORIENTATION_VERTICAL, 6);
  GtkWidget* toolbar = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 4);
  GtkWidget* back = gtk_button_new_from_icon_name(
      "go-previous", GTK_ICON_SIZE_BUTTON);
  GtkWidget* forward = gtk_button_new_from_icon_name(
      "go-next", GTK_ICON_SIZE_BUTTON);
  GtkWidget* reload = gtk_button_new_from_icon_name(
      "view-refresh", GTK_ICON_SIZE_BUTTON);
  GtkWidget* address_entry = gtk_entry_new();
  gtk_entry_set_placeholder_text(GTK_ENTRY(address_entry), "https://");
  GtkWidget* web_view = webkit_web_view_new();
  GtkWidget* scrolled = gtk_scrolled_window_new(nullptr, nullptr);
  GtkWidget* tab_header = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 4);
  GtkWidget* title_label = gtk_label_new("New Tab");
  GtkWidget* close = gtk_button_new_from_icon_name(
      "window-close", GTK_ICON_SIZE_MENU);

  auto* tab = new BrowserTab{
      browser_notebook, page, address_entry, WEBKIT_WEB_VIEW(web_view),
      title_label};
  g_object_set_data_full(
      G_OBJECT(page), "rein-player-browser-tab", tab, destroy_browser_tab);
  g_signal_connect(back, "clicked", G_CALLBACK(on_browser_go_back), tab);
  g_signal_connect(forward, "clicked", G_CALLBACK(on_browser_go_forward), tab);
  g_signal_connect(reload, "clicked", G_CALLBACK(on_browser_reload), tab);
  g_signal_connect(address_entry, "activate",
                   G_CALLBACK(on_browser_address_activate), tab);
  g_signal_connect(web_view, "load-changed",
                   G_CALLBACK(on_browser_load_changed), tab);
  g_signal_connect(web_view, "notify::title",
                   G_CALLBACK(on_browser_title_changed), tab);
  g_signal_connect(web_view, "decide-policy",
                   G_CALLBACK(on_browser_decide_policy), tab);
  g_signal_connect(close, "clicked", G_CALLBACK(on_browser_tab_close), tab);

  gtk_button_set_relief(GTK_BUTTON(close), GTK_RELIEF_NONE);
  gtk_box_pack_start(GTK_BOX(toolbar), back, FALSE, FALSE, 0);
  gtk_box_pack_start(GTK_BOX(toolbar), forward, FALSE, FALSE, 0);
  gtk_box_pack_start(GTK_BOX(toolbar), reload, FALSE, FALSE, 0);
  gtk_box_pack_start(GTK_BOX(toolbar), address_entry, TRUE, TRUE, 0);
  gtk_box_pack_start(GTK_BOX(page), toolbar, FALSE, FALSE, 0);
  gtk_container_add(GTK_CONTAINER(scrolled), web_view);
  gtk_box_pack_start(GTK_BOX(page), scrolled, TRUE, TRUE, 0);

  gtk_widget_set_hexpand(title_label, TRUE);
  gtk_box_pack_start(GTK_BOX(tab_header), title_label, TRUE, TRUE, 0);
  gtk_box_pack_start(GTK_BOX(tab_header), close, FALSE, FALSE, 0);
  const gint page_index =
      gtk_notebook_append_page(GTK_NOTEBOOK(browser_notebook), page, tab_header);
  gtk_notebook_set_current_page(GTK_NOTEBOOK(browser_notebook), page_index);
  gtk_widget_show_all(page);
  gtk_widget_show_all(tab_header);
  if (uri != nullptr && *uri != '\0') {
    gtk_entry_set_text(GTK_ENTRY(address_entry), uri);
    webkit_web_view_load_uri(tab->web_view, uri);
  } else {
    webkit_web_view_load_uri(tab->web_view, "about:blank");
  }
  return tab;
}

void on_browser_new_tab(GtkButton* button, gpointer user_data) {
  static_cast<void>(button);
  static_cast<void>(user_data);
  create_browser_tab(nullptr);
}

void on_browser_window_destroy(GtkWidget* window, gpointer user_data) {
  static_cast<void>(user_data);
  if (browser_window == window) {
    browser_window = nullptr;
    browser_notebook = nullptr;
  }
}

bool open_browser_window(const gchar* requested_uri,
                        std::string* error_message) {
  if (requested_uri == nullptr) {
    *error_message = "A web address is required.";
    return false;
  }
  std::string uri = requested_uri;
  if (!normalize_browser_uri(&uri, error_message)) {
    return false;
  }

  if (browser_window == nullptr) {
    browser_window = gtk_window_new(GTK_WINDOW_TOPLEVEL);
    gtk_window_set_title(GTK_WINDOW(browser_window), "Rein Player Browser");
    gtk_window_set_default_size(GTK_WINDOW(browser_window), 1100, 760);
    gtk_window_set_position(GTK_WINDOW(browser_window), GTK_WIN_POS_CENTER);
    g_signal_connect(browser_window, "destroy",
                     G_CALLBACK(on_browser_window_destroy), nullptr);
    GtkWidget* root = gtk_box_new(GTK_ORIENTATION_VERTICAL, 4);
    GtkWidget* toolbar = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 4);
    GtkWidget* new_tab = gtk_button_new_from_icon_name(
        "tab-new", GTK_ICON_SIZE_BUTTON);
    browser_notebook = gtk_notebook_new();
    gtk_notebook_set_scrollable(GTK_NOTEBOOK(browser_notebook), TRUE);
    g_signal_connect(new_tab, "clicked", G_CALLBACK(on_browser_new_tab), nullptr);
    gtk_box_pack_start(GTK_BOX(toolbar), new_tab, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(root), toolbar, FALSE, FALSE, 4);
    gtk_box_pack_start(GTK_BOX(root), browser_notebook, TRUE, TRUE, 0);
    gtk_container_add(GTK_CONTAINER(browser_window), root);
  }

  gtk_window_present(GTK_WINDOW(browser_window));
  create_browser_tab(uri.c_str());
  gtk_widget_show_all(browser_window);
  return true;
}

const gchar* get_string_argument(FlValue* arguments, const gchar* key) {
  FlValue* value = arguments == nullptr
                       ? nullptr
                       : fl_value_lookup_string(arguments, key);
  if (value == nullptr || fl_value_get_type(value) != FL_VALUE_TYPE_STRING) {
    return nullptr;
  }
  return fl_value_get_string(value);
}

double get_number_argument(FlValue* arguments,
                           const gchar* key,
                           double default_value) {
  FlValue* value = arguments == nullptr
                       ? nullptr
                       : fl_value_lookup_string(arguments, key);
  if (value == nullptr) {
    return default_value;
  }
  switch (fl_value_get_type(value)) {
    case FL_VALUE_TYPE_INT:
      return static_cast<double>(fl_value_get_int(value));
    case FL_VALUE_TYPE_FLOAT:
      return fl_value_get_float(value);
    default:
      return default_value;
  }
}

gboolean publish_frame_on_main_context(gpointer user_data) {
  auto* update = static_cast<FrameUpdate*>(user_data);
  backend_texture_set_pixels(update->texture, update->pixels.data(),
                             update->width, update->height);
  fl_texture_registrar_mark_texture_frame_available(
      update->registrar, FL_TEXTURE(update->texture));
  g_object_unref(update->texture);
  g_object_unref(update->registrar);
  delete update;
  return G_SOURCE_REMOVE;
}

void publish_frame(Plugin* plugin,
                   std::vector<uint8_t> pixels,
                   uint32_t width,
                   uint32_t height) {
  if (pixels.empty() || width == 0 || height == 0 ||
      width > G_MAXUINT / 4 ||
      height > G_MAXSIZE / (static_cast<size_t>(width) * 4) ||
      pixels.size() <
          static_cast<size_t>(width) * static_cast<size_t>(height) * 4) {
    return;
  }
  auto* update = new FrameUpdate{
      FL_TEXTURE_REGISTRAR(g_object_ref(plugin->texture_registrar)),
      BACKEND_TEXTURE(g_object_ref(plugin->texture)),
      std::move(pixels),
      width,
      height,
  };
  GSource* source = g_idle_source_new();
  g_source_set_callback(
      source, G_SOURCE_FUNC(publish_frame_on_main_context), update, nullptr);
  g_source_attach(source, g_main_context_default());
  g_source_unref(source);
}

void destroy_gstreamer_pipeline(Plugin* plugin) {
  if (plugin->pipeline == nullptr) {
    return;
  }
  if (plugin->about_to_finish_handler != 0) {
    g_signal_handler_disconnect(plugin->pipeline,
                                plugin->about_to_finish_handler);
    plugin->about_to_finish_handler = 0;
  }
  {
    std::lock_guard<std::mutex> lock(plugin->transition_mutex);
    plugin->pending_next_uri.clear();
    plugin->transition_armed = false;
  }
  gst_element_set_state(plugin->pipeline, GST_STATE_NULL);
  if (plugin->bus_watch_id != 0) {
    g_source_remove(plugin->bus_watch_id);
    plugin->bus_watch_id = 0;
  }
  gst_object_unref(plugin->pipeline);
  plugin->pipeline = nullptr;
  if (plugin->video_balance != nullptr) {
    gst_object_unref(plugin->video_balance);
    plugin->video_balance = nullptr;
  }
}

void on_gstreamer_about_to_finish(GstElement* playbin, gpointer user_data) {
  auto* plugin = static_cast<Plugin*>(user_data);
  std::lock_guard<std::mutex> lock(plugin->transition_mutex);
  if (plugin->pending_next_uri.empty()) {
    return;
  }
  g_object_set(playbin, "uri", plugin->pending_next_uri.c_str(), nullptr);
  plugin->transition_armed = true;
}

void append_chapter_starts(const GList* entries,
                           std::vector<gint64>* chapter_starts) {
  for (const GList* entry_node = entries; entry_node != nullptr;
       entry_node = entry_node->next) {
    auto* entry = static_cast<GstTocEntry*>(entry_node->data);
    if (gst_toc_entry_get_entry_type(entry) == GST_TOC_ENTRY_TYPE_CHAPTER) {
      gint64 start = -1;
      gint64 stop = -1;
      if (gst_toc_entry_get_start_stop_times(entry, &start, &stop) &&
          start >= 0) {
        chapter_starts->push_back(start);
      }
    }
    append_chapter_starts(gst_toc_entry_get_sub_entries(entry),
                          chapter_starts);
  }
}

bool skip_gstreamer_chapter(Plugin* plugin, bool forward) {
  if (plugin->pipeline == nullptr) {
    return false;
  }
  if (plugin->chapter_starts.size() < 2) {
    return false;
  }

  gint64 position = 0;
  if (!gst_element_query_position(plugin->pipeline, GST_FORMAT_TIME,
                                 &position)) {
    return false;
  }
  const gint64 tolerance = GST_SECOND / 2;
  gint64 target = -1;
  if (forward) {
    for (const auto start : plugin->chapter_starts) {
      if (start > position + tolerance) {
        target = start;
        break;
      }
    }
  } else {
    for (auto chapter = plugin->chapter_starts.rbegin();
         chapter != plugin->chapter_starts.rend(); ++chapter) {
      if (*chapter < position - tolerance) {
        target = *chapter;
        break;
      }
    }
  }
  return target >= 0 &&
         gst_element_seek_simple(
             plugin->pipeline, GST_FORMAT_TIME,
             static_cast<GstSeekFlags>(GST_SEEK_FLAG_FLUSH |
                                       GST_SEEK_FLAG_ACCURATE),
             target);
}

bool skip_vlc_chapter(Plugin* plugin, bool forward) {
  if (plugin->vlc_player == nullptr) {
    return false;
  }
  const int chapter_count =
      libvlc_media_player_get_chapter_count(plugin->vlc_player);
  const int current_chapter =
      libvlc_media_player_get_chapter(plugin->vlc_player);
  if (chapter_count < 2 || current_chapter < 0) {
    return false;
  }
  if (forward) {
    if (current_chapter + 1 >= chapter_count) return false;
    libvlc_media_player_next_chapter(plugin->vlc_player);
  } else {
    if (current_chapter <= 0) return false;
    libvlc_media_player_previous_chapter(plugin->vlc_player);
  }
  return true;
}

void apply_gstreamer_video_properties(Plugin* plugin) {
  if (plugin->video_balance == nullptr) {
    return;
  }
  g_object_set(plugin->video_balance,
               "brightness", plugin->brightness / 100.0,
               "contrast", 1.0 + plugin->contrast / 100.0,
               "saturation", 1.0 + plugin->saturation / 100.0,
               "hue", plugin->hue * G_PI / 180.0, nullptr);
}

void apply_vlc_video_properties(Plugin* plugin) {
  if (plugin->vlc_player == nullptr) {
    return;
  }
  const bool enabled = plugin->brightness != 0 || plugin->contrast != 0 ||
                       plugin->saturation != 0 || plugin->hue != 0;
  libvlc_video_set_adjust_int(plugin->vlc_player, libvlc_adjust_Enable,
                              enabled ? 1 : 0);
  if (!enabled) {
    return;
  }
  libvlc_video_set_adjust_float(
      plugin->vlc_player, libvlc_adjust_Brightness,
      static_cast<float>(1.0 + plugin->brightness / 100.0));
  libvlc_video_set_adjust_float(
      plugin->vlc_player, libvlc_adjust_Contrast,
      static_cast<float>(1.0 + plugin->contrast / 100.0));
  libvlc_video_set_adjust_float(
      plugin->vlc_player, libvlc_adjust_Saturation,
      static_cast<float>(1.0 + plugin->saturation / 100.0));
  libvlc_video_set_adjust_float(
      plugin->vlc_player, libvlc_adjust_Hue,
      static_cast<float>(plugin->hue + 180.0));
}

void on_gstreamer_source_setup(GstElement* playbin,
                               GstElement* source,
                               gpointer user_data) {
  static_cast<void>(playbin);
  auto* plugin = static_cast<Plugin*>(user_data);
  if (plugin->source_device.empty()) {
    return;
  }
  GParamSpec* device_property =
      g_object_class_find_property(G_OBJECT_GET_CLASS(source), "device");
  if (device_property != nullptr &&
      (device_property->flags & G_PARAM_WRITABLE) != 0 &&
      G_PARAM_SPEC_VALUE_TYPE(device_property) == G_TYPE_STRING) {
    g_object_set(source, "device", plugin->source_device.c_str(), nullptr);
  }
}

gboolean on_gstreamer_bus_message(GstBus* bus,
                                 GstMessage* message,
                                 gpointer user_data) {
  static_cast<void>(bus);
  auto* plugin = static_cast<Plugin*>(user_data);
  switch (GST_MESSAGE_TYPE(message)) {
    case GST_MESSAGE_STREAM_START: {
      std::lock_guard<std::mutex> lock(plugin->transition_mutex);
      if (plugin->transition_armed) {
        plugin->transition_armed = false;
        plugin->pending_next_uri.clear();
        ++plugin->transition_count;
      }
      break;
    }
    case GST_MESSAGE_TOC:
      {
        GstToc* toc = nullptr;
        gst_message_parse_toc(message, &toc, nullptr);
        if (toc != nullptr) {
          plugin->chapter_starts.clear();
          append_chapter_starts(gst_toc_get_entries(toc),
                                &plugin->chapter_starts);
          std::sort(plugin->chapter_starts.begin(),
                    plugin->chapter_starts.end());
          gst_toc_unref(toc);
        }
      }
      break;
    case GST_MESSAGE_EOS:
      plugin->completed = true;
      break;
    case GST_MESSAGE_ERROR: {
      GError* error = nullptr;
      gchar* debug = nullptr;
      gst_message_parse_error(message, &error, &debug);
      plugin->error = error == nullptr ? "GStreamer playback failed."
                                       : error->message;
      g_clear_error(&error);
      g_free(debug);
      break;
    }
    default:
      break;
  }
  return G_SOURCE_CONTINUE;
}

GstFlowReturn on_gstreamer_new_sample(GstAppSink* sink, gpointer user_data) {
  auto* plugin = static_cast<Plugin*>(user_data);
  GstSample* sample = gst_app_sink_pull_sample(sink);
  if (sample == nullptr) {
    return GST_FLOW_EOS;
  }

  GstCaps* caps = gst_sample_get_caps(sample);
  GstBuffer* buffer = gst_sample_get_buffer(sample);
  GstVideoInfo info;
  GstVideoFrame frame;
  if (caps == nullptr || buffer == nullptr ||
      !gst_video_info_from_caps(&info, caps) ||
      !gst_video_frame_map(&frame, &info, buffer, GST_MAP_READ)) {
    gst_sample_unref(sample);
    return GST_FLOW_ERROR;
  }

  const auto width = static_cast<uint32_t>(GST_VIDEO_FRAME_WIDTH(&frame));
  const auto height = static_cast<uint32_t>(GST_VIDEO_FRAME_HEIGHT(&frame));
  const auto* source =
      static_cast<const uint8_t*>(GST_VIDEO_FRAME_PLANE_DATA(&frame, 0));
  const auto stride = GST_VIDEO_FRAME_PLANE_STRIDE(&frame, 0);
  std::vector<uint8_t> pixels(static_cast<size_t>(width) * height * 4);
  for (uint32_t row = 0; row < height; ++row) {
    std::memcpy(pixels.data() + static_cast<size_t>(row) * width * 4,
                source + static_cast<ptrdiff_t>(row) * stride,
                static_cast<size_t>(width) * 4);
  }

  gst_video_frame_unmap(&frame);
  gst_sample_unref(sample);
  publish_frame(plugin, std::move(pixels), width, height);
  return GST_FLOW_OK;
}

gboolean initialize_gstreamer(Plugin* plugin, std::string* error) {
  static gsize initialized = 0;
  if (g_once_init_enter(&initialized)) {
    gst_init(nullptr, nullptr);
    g_once_init_leave(&initialized, 1);
  }

  GstElement* pipeline = gst_element_factory_make("playbin", nullptr);
  GstElement* sink = gst_element_factory_make("appsink", nullptr);
  GstElement* video_balance =
      gst_element_factory_make("videobalance", nullptr);
  if (pipeline == nullptr || sink == nullptr || video_balance == nullptr) {
    if (pipeline != nullptr) {
      gst_object_unref(pipeline);
    }
    if (sink != nullptr) {
      gst_object_unref(sink);
    }
    if (video_balance != nullptr) {
      gst_object_unref(video_balance);
    }
    *error = "GStreamer playbin, appsink, or videobalance plugin is "
             "unavailable.";
    return FALSE;
  }

  GstCaps* caps = gst_caps_new_simple(
      "video/x-raw", "format", G_TYPE_STRING, "RGBA", nullptr);
  gst_app_sink_set_caps(GST_APP_SINK(sink), caps);
  gst_caps_unref(caps);
  gst_app_sink_set_max_buffers(GST_APP_SINK(sink), 2);
  gst_app_sink_set_drop(GST_APP_SINK(sink), TRUE);
  g_object_set(sink, "sync", TRUE, nullptr);
  plugin->video_balance = video_balance;
  apply_gstreamer_video_properties(plugin);

  GstAppSinkCallbacks callbacks = {};
  callbacks.new_sample = on_gstreamer_new_sample;
  gst_app_sink_set_callbacks(GST_APP_SINK(sink), &callbacks, plugin, nullptr);
  g_object_set(pipeline, "video-sink", sink, nullptr);
  g_object_set(pipeline, "video-filter", video_balance, nullptr);
  g_signal_connect(pipeline, "source-setup",
                   G_CALLBACK(on_gstreamer_source_setup), plugin);
  plugin->about_to_finish_handler =
      g_signal_connect(pipeline, "about-to-finish",
                       G_CALLBACK(on_gstreamer_about_to_finish), plugin);
  gst_object_unref(sink);

  GstBus* bus = gst_element_get_bus(pipeline);
  plugin->bus_watch_id =
      gst_bus_add_watch(bus, on_gstreamer_bus_message, plugin);
  gst_object_unref(bus);
  plugin->pipeline = pipeline;
  return TRUE;
}

bool parse_media_uri(const gchar* location, gchar** uri, std::string* error) {
  if (location == nullptr || *location == '\0') {
    *error = "A media location is required.";
    return false;
  }
  gchar* scheme = g_uri_parse_scheme(location);
  if (scheme != nullptr) {
    *uri = g_strdup(location);
    g_free(scheme);
    return true;
  }

  GError* conversion_error = nullptr;
  *uri = g_filename_to_uri(location, nullptr, &conversion_error);
  if (*uri == nullptr) {
    *error = conversion_error == nullptr ? "Invalid media path."
                                         : conversion_error->message;
    g_clear_error(&conversion_error);
    return false;
  }
  return true;
}

GstStateChangeReturn open_gstreamer_media(Plugin* plugin,
                                          const gchar* location,
                                          std::string* error) {
  if (plugin->pipeline == nullptr &&
      !initialize_gstreamer(plugin, error)) {
    return GST_STATE_CHANGE_FAILURE;
  }
  gchar* uri = nullptr;
  if (!parse_media_uri(location, &uri, error)) {
    return GST_STATE_CHANGE_FAILURE;
  }
  plugin->completed = false;
  plugin->error.clear();
  plugin->chapter_starts.clear();
  g_object_set(plugin->pipeline, "uri", uri, nullptr);
  g_free(uri);
  const auto result =
      gst_element_set_state(plugin->pipeline, GST_STATE_PAUSED);
  if (result == GST_STATE_CHANGE_FAILURE) {
    *error = "GStreamer could not open the requested media.";
  }
  return result;
}

unsigned vlc_video_setup(void** opaque,
                        char* chroma,
                        unsigned* width,
                        unsigned* height,
                        unsigned* pitches,
                        unsigned* lines) {
  auto* plugin = static_cast<Plugin*>(*opaque);
  std::memcpy(chroma, "RV32", 4);
  const unsigned safe_width = std::max(1U, *width);
  const unsigned safe_height = std::max(1U, *height);
  if (safe_width > G_MAXUINT / 4 ||
      safe_height > G_MAXSIZE / (static_cast<size_t>(safe_width) * 4)) {
    return 0;
  }
  *width = safe_width;
  *height = safe_height;
  pitches[0] = safe_width * 4;
  lines[0] = safe_height;
  {
    std::lock_guard<std::mutex> lock(plugin->vlc_frame_mutex);
    plugin->vlc_width = safe_width;
    plugin->vlc_height = safe_height;
    plugin->vlc_frame.resize(static_cast<size_t>(safe_width) *
                             safe_height * 4);
  }
  return 1;
}

void* vlc_video_lock(void* opaque, void** planes) {
  auto* plugin = static_cast<Plugin*>(opaque);
  plugin->vlc_frame_mutex.lock();
  *planes = plugin->vlc_frame.data();
  return plugin->vlc_frame.data();
}

void vlc_video_unlock(void* opaque, void* picture, void* const* planes) {
  static_cast<void>(picture);
  static_cast<void>(planes);
  auto* plugin = static_cast<Plugin*>(opaque);
  plugin->vlc_frame_mutex.unlock();
}

void vlc_video_display(void* opaque, void* picture) {
  static_cast<void>(picture);
  auto* plugin = static_cast<Plugin*>(opaque);
  std::vector<uint8_t> rgba;
  uint32_t width;
  uint32_t height;
  {
    std::lock_guard<std::mutex> lock(plugin->vlc_frame_mutex);
    width = plugin->vlc_width;
    height = plugin->vlc_height;
    rgba.resize(plugin->vlc_frame.size());
    for (size_t index = 0; index + 3 < plugin->vlc_frame.size(); index += 4) {
      rgba[index] = plugin->vlc_frame[index + 2];
      rgba[index + 1] = plugin->vlc_frame[index + 1];
      rgba[index + 2] = plugin->vlc_frame[index];
      rgba[index + 3] = 255;
    }
  }
  publish_frame(plugin, std::move(rgba), width, height);
}

bool initialize_vlc(Plugin* plugin, std::string* error) {
  if (plugin->vlc_player != nullptr) {
    return true;
  }
  plugin->vlc_instance = libvlc_new(0, nullptr);
  if (plugin->vlc_instance == nullptr) {
    *error = "Could not initialize libVLC.";
    return false;
  }
  plugin->vlc_player = libvlc_media_player_new(plugin->vlc_instance);
  if (plugin->vlc_player == nullptr) {
    libvlc_release(plugin->vlc_instance);
    plugin->vlc_instance = nullptr;
    *error = "Could not create a libVLC media player.";
    return false;
  }
  libvlc_video_set_callbacks(plugin->vlc_player, vlc_video_lock,
                             vlc_video_unlock, vlc_video_display, plugin);
  libvlc_video_set_format_callbacks(plugin->vlc_player, vlc_video_setup,
                                    nullptr);
  apply_vlc_video_properties(plugin);
  return true;
}

bool open_vlc_media(Plugin* plugin,
                    const gchar* location,
                    std::string* error) {
  if (!initialize_vlc(plugin, error)) {
    return false;
  }
  gchar* uri = nullptr;
  if (!parse_media_uri(location, &uri, error)) {
    return false;
  }
  libvlc_media_t* media = nullptr;
  if (g_str_has_prefix(uri, "file://")) {
    gchar* file_path = g_filename_from_uri(uri, nullptr, nullptr);
    if (file_path != nullptr) {
      media = libvlc_media_new_path(plugin->vlc_instance, file_path);
      g_free(file_path);
    }
  } else {
    media = libvlc_media_new_location(plugin->vlc_instance, uri);
  }
  g_free(uri);
  if (media == nullptr) {
    *error = "libVLC could not open the requested media location.";
    return false;
  }

  plugin->completed = false;
  plugin->error.clear();
  libvlc_media_player_set_media(plugin->vlc_player, media);
  libvlc_media_release(media);
  return true;
}

bool player_is_playing(Plugin* plugin) {
  if (plugin->backend == Backend::kGStreamer &&
      plugin->pipeline != nullptr) {
    GstState state = GST_STATE_NULL;
    gst_element_get_state(plugin->pipeline, &state, nullptr, 0);
    return state == GST_STATE_PLAYING;
  }
  if (plugin->backend == Backend::kVlc &&
      plugin->vlc_player != nullptr) {
    return libvlc_media_player_get_state(plugin->vlc_player) ==
           libvlc_Playing;
  }
  return false;
}

FlValue* get_player_state(Plugin* plugin) {
  FlValue* result = fl_value_new_map();
  double position = 0;
  double duration = 0;

  if (plugin->backend == Backend::kGStreamer &&
      plugin->pipeline != nullptr) {
    gint64 value = 0;
    if (gst_element_query_position(plugin->pipeline, GST_FORMAT_TIME, &value)) {
      position = static_cast<double>(value) / GST_SECOND;
    }
    if (gst_element_query_duration(plugin->pipeline, GST_FORMAT_TIME,
                                   &value)) {
      duration = static_cast<double>(value) / GST_SECOND;
    }
  } else if (plugin->backend == Backend::kVlc &&
             plugin->vlc_player != nullptr) {
    const auto current = libvlc_media_player_get_time(plugin->vlc_player);
    const auto total = libvlc_media_player_get_length(plugin->vlc_player);
    if (current > 0) {
      position = static_cast<double>(current) / 1000.0;
    }
    if (total > 0) {
      duration = static_cast<double>(total) / 1000.0;
    }
    plugin->completed =
        libvlc_media_player_get_state(plugin->vlc_player) == libvlc_Ended;
  }

  fl_value_set_string_take(result, "backend",
                           fl_value_new_string(plugin->backend == Backend::kVlc
                                                   ? "vlc"
                                                   : plugin->backend ==
                                                             Backend::kGStreamer
                                                         ? "gstreamer"
                                                         : "mpv"));
  fl_value_set_string_take(result, "error",
                           fl_value_new_string(plugin->error.c_str()));
  fl_value_set_string_take(result, "isPlaying",
                           fl_value_new_bool(player_is_playing(plugin)));
  fl_value_set_string_take(result, "position",
                           fl_value_new_float(position));
  fl_value_set_string_take(result, "duration",
                           fl_value_new_float(duration));
  fl_value_set_string_take(result, "completed",
                           fl_value_new_bool(plugin->completed));
  fl_value_set_string_take(
      result, "transitionCount",
      fl_value_new_int(static_cast<int64_t>(plugin->transition_count)));
  return result;
}

void stop_native_player(Plugin* plugin) {
  destroy_gstreamer_pipeline(plugin);
  if (plugin->vlc_player != nullptr) {
    libvlc_media_player_stop(plugin->vlc_player);
  }
  plugin->completed = false;
}

bool save_screenshot(GdkPixbuf* screenshot,
                     const gchar* output_path,
                     int x,
                     int y,
                     int width,
                     int height,
                     std::string* error_message) {
  GdkPixbuf* output = screenshot;
  if (width > 0 || height > 0) {
    if (x < 0 || y < 0 || width <= 0 || height <= 0 ||
        x > gdk_pixbuf_get_width(screenshot) - width ||
        y > gdk_pixbuf_get_height(screenshot) - height) {
      *error_message = "The configured capture area is outside the screen.";
      return false;
    }
    output = gdk_pixbuf_new_subpixbuf(screenshot, x, y, width, height);
    if (output == nullptr) {
      *error_message = "Could not crop the requested screen area.";
      return false;
    }
  }

  GError* error = nullptr;
  const gboolean saved =
      gdk_pixbuf_savev(output, output_path, "png", nullptr, nullptr, &error);
  if (output != screenshot) {
    g_object_unref(output);
  }
  if (!saved) {
    *error_message = error == nullptr ? "Could not save the screenshot."
                                      : error->message;
    g_clear_error(&error);
    return false;
  }
  return true;
}

void release_capture_request(CaptureRequest* request) {
  if (--request->references != 0) {
    return;
  }
  g_object_unref(request->call);
  g_object_unref(request->connection);
  g_free(request->output_path);
  g_free(request->expected_request_path);
  delete request;
}

void finish_capture_request(CaptureRequest* request) {
  if (request->finished) {
    return;
  }
  request->finished = true;
  if (request->signal_subscription != 0) {
    g_dbus_connection_signal_unsubscribe(request->connection,
                                         request->signal_subscription);
    request->signal_subscription = 0;
  }
  if (request->signal_reference_active) {
    request->signal_reference_active = false;
    release_capture_request(request);
  }
}

void respond_capture_error(FlMethodCall* call, const std::string& message) {
  respond_error(call, "capture_failed", message);
}

void save_portal_screenshot(CaptureRequest* request, const gchar* uri) {
  GFile* file = g_file_new_for_uri(uri);
  gchar* source_path = g_file_get_path(file);
  g_object_unref(file);
  if (source_path == nullptr) {
    respond_capture_error(
        request->call,
        "The desktop portal returned a screenshot that is not a local file.");
    finish_capture_request(request);
    return;
  }

  GError* error = nullptr;
  GdkPixbuf* screenshot = gdk_pixbuf_new_from_file(source_path, &error);
  g_free(source_path);
  if (screenshot == nullptr) {
    const std::string message =
        error == nullptr ? "Could not read the captured screenshot."
                         : error->message;
    g_clear_error(&error);
    respond_capture_error(request->call, message);
    finish_capture_request(request);
    return;
  }

  std::string error_message;
  const bool saved = save_screenshot(
      screenshot, request->output_path, request->x, request->y,
      request->width, request->height, &error_message);
  g_object_unref(screenshot);
  if (saved) {
    respond(request->call, fl_value_new_string(request->output_path));
  } else {
    respond_capture_error(request->call, error_message);
  }
  finish_capture_request(request);
}

void on_portal_response(GDBusConnection* connection,
                        const gchar* sender_name,
                        const gchar* object_path,
                        const gchar* interface_name,
                        const gchar* signal_name,
                        GVariant* parameters,
                        gpointer user_data) {
  static_cast<void>(connection);
  static_cast<void>(sender_name);
  static_cast<void>(object_path);
  static_cast<void>(interface_name);
  static_cast<void>(signal_name);
  auto* request = static_cast<CaptureRequest*>(user_data);
  if (request->finished) {
    return;
  }
  guint response_code = 2;
  GVariant* results = nullptr;
  g_variant_get(parameters, "(u@a{sv})", &response_code, &results);
  if (response_code != 0) {
    const std::string message = response_code == 1
                                    ? "Screen capture was cancelled."
                                    : "The desktop portal could not capture "
                                      "the screen.";
    g_variant_unref(results);
    respond_capture_error(request->call, message);
    finish_capture_request(request);
    return;
  }

  const gchar* uri = nullptr;
  const gboolean has_uri = g_variant_lookup(results, "uri", "&s", &uri);
  if (!has_uri || uri == nullptr) {
    g_variant_unref(results);
    respond_capture_error(
        request->call,
        "The desktop portal response did not contain a screenshot URI.");
    finish_capture_request(request);
    return;
  }
  gchar* uri_copy = g_strdup(uri);
  g_variant_unref(results);
  save_portal_screenshot(request, uri_copy);
  g_free(uri_copy);
}

void on_portal_request_created(GObject* object,
                               GAsyncResult* result,
                               gpointer user_data) {
  auto* request = static_cast<CaptureRequest*>(user_data);
  GError* error = nullptr;
  GVariant* response =
      g_dbus_connection_call_finish(G_DBUS_CONNECTION(object), result, &error);
  if (response == nullptr) {
    const std::string message =
        error == nullptr ? "Could not start the desktop screenshot portal."
                         : error->message;
    g_clear_error(&error);
    respond_capture_error(request->call, message);
    finish_capture_request(request);
    release_capture_request(request);
    return;
  }

  if (request->finished) {
    g_variant_unref(response);
    release_capture_request(request);
    return;
  }

  const gchar* request_path = nullptr;
  g_variant_get(response, "(&o)", &request_path);
  if (g_strcmp0(request_path, request->expected_request_path) != 0) {
    if (request->signal_subscription != 0) {
      g_dbus_connection_signal_unsubscribe(request->connection,
                                           request->signal_subscription);
    }
    request->signal_subscription = g_dbus_connection_signal_subscribe(
        request->connection, "org.freedesktop.portal.Desktop",
        "org.freedesktop.portal.Request", "Response", request_path, nullptr,
        G_DBUS_SIGNAL_FLAGS_NONE, on_portal_response, request, nullptr);
  }
  g_variant_unref(response);
  release_capture_request(request);
}

void capture_with_portal(FlMethodCall* call,
                        const gchar* output_path,
                        int x,
                        int y,
                        int width,
                        int height) {
  GError* error = nullptr;
  GDBusConnection* connection =
      g_bus_get_sync(G_BUS_TYPE_SESSION, nullptr, &error);
  if (connection == nullptr) {
    const std::string message =
        error == nullptr ? "Could not connect to the desktop session bus."
                         : error->message;
    g_clear_error(&error);
    respond_capture_error(call, message);
    return;
  }

  static std::atomic<uint64_t> next_token{1};
  gchar token[64];
  g_snprintf(token, sizeof(token), "reinplayer_%llu",
             static_cast<unsigned long long>(next_token.fetch_add(1)));
  const gchar* unique_name = g_dbus_connection_get_unique_name(connection);
  gchar* sender_component = g_strdup(unique_name == nullptr ? "" : unique_name);
  for (gchar* character = sender_component; *character != '\0'; ++character) {
    if (*character == ':' || *character == '.') {
      *character = '_';
    }
  }

  auto* request = new CaptureRequest{
      FL_METHOD_CALL(g_object_ref(call)),
      connection,
      g_strdup(output_path),
      g_strdup_printf("/org/freedesktop/portal/desktop/request/%s/%s",
                      sender_component, token),
      0,
      2,
      true,
      false,
      x,
      y,
      width,
      height,
  };
  g_free(sender_component);
  request->signal_subscription = g_dbus_connection_signal_subscribe(
      connection, "org.freedesktop.portal.Desktop",
      "org.freedesktop.portal.Request", "Response",
      request->expected_request_path, nullptr, G_DBUS_SIGNAL_FLAGS_NONE,
      on_portal_response, request, nullptr);

  GVariantBuilder options;
  g_variant_builder_init(&options, G_VARIANT_TYPE_VARDICT);
  g_variant_builder_add(&options, "{sv}", "interactive",
                        g_variant_new_boolean(FALSE));
  g_variant_builder_add(&options, "{sv}", "handle_token",
                        g_variant_new_string(token));
  g_dbus_connection_call(
      connection, "org.freedesktop.portal.Desktop",
      "/org/freedesktop/portal/desktop",
      "org.freedesktop.portal.Screenshot", "Screenshot",
      g_variant_new("(s@a{sv})", "", g_variant_builder_end(&options)),
      G_VARIANT_TYPE("(o)"), G_DBUS_CALL_FLAGS_NONE, -1, nullptr,
      on_portal_request_created, request);
}

void capture_screen(FlMethodCall* call, FlValue* arguments) {
  const gchar* output_path = get_string_argument(arguments, "outputPath");
  if (output_path == nullptr || *output_path == '\0') {
    respond_capture_error(call, "A screenshot output path is required.");
    return;
  }
  const int x = static_cast<int>(get_number_argument(arguments, "x", 0));
  const int y = static_cast<int>(get_number_argument(arguments, "y", 0));
  const int width =
      static_cast<int>(get_number_argument(arguments, "width", 0));
  const int height =
      static_cast<int>(get_number_argument(arguments, "height", 0));

  GdkDisplay* display = gdk_display_get_default();
  const gchar* display_name =
      display == nullptr ? nullptr : gdk_display_get_name(display);
  if (display_name != nullptr &&
      g_str_has_prefix(display_name, "wayland")) {
    capture_with_portal(call, output_path, x, y, width, height);
    return;
  }

  GdkWindow* root_window = gdk_get_default_root_window();
  if (root_window == nullptr) {
    respond_capture_error(
        call, "The desktop cannot be captured by this display backend.");
    return;
  }
  GdkPixbuf* screenshot = gdk_pixbuf_get_from_window(
      root_window, 0, 0, gdk_window_get_width(root_window),
      gdk_window_get_height(root_window));
  if (screenshot == nullptr) {
    respond_capture_error(call, "Could not capture the desktop image.");
    return;
  }

  std::string error_message;
  const bool saved = save_screenshot(
      screenshot, output_path, x, y, width, height, &error_message);
  g_object_unref(screenshot);
  if (saved) {
    respond(call, fl_value_new_string(output_path));
  } else {
    respond_capture_error(call, error_message);
  }
}

void destroy_plugin(gpointer user_data) {
  auto* plugin = static_cast<Plugin*>(user_data);
  stop_native_player(plugin);
  if (plugin->vlc_player != nullptr) {
    libvlc_media_player_release(plugin->vlc_player);
  }
  if (plugin->vlc_instance != nullptr) {
    libvlc_release(plugin->vlc_instance);
  }
  if (plugin->texture != nullptr) {
    fl_texture_registrar_unregister_texture(
        plugin->texture_registrar, FL_TEXTURE(plugin->texture));
    g_object_unref(plugin->texture);
  }
  if (plugin->texture_registrar != nullptr) {
    g_object_unref(plugin->texture_registrar);
  }
  if (plugin->channel != nullptr) {
    g_object_unref(plugin->channel);
  }
  delete plugin;
}

void on_method_call(FlMethodChannel* channel,
                    FlMethodCall* call,
                    gpointer user_data) {
  static_cast<void>(channel);
  auto* plugin = static_cast<Plugin*>(user_data);
  const gchar* method = fl_method_call_get_name(call);
  FlValue* arguments = fl_method_call_get_args(call);

  if (g_strcmp0(method, "initialize") == 0) {
    respond(call, fl_value_new_int(
                      fl_texture_get_id(FL_TEXTURE(plugin->texture))));
    return;
  }
  if (g_strcmp0(method, "moveToTrash") == 0) {
    const gchar* location = get_string_argument(arguments, "location");
    if (location == nullptr || location[0] == '\0' ||
        !g_path_is_absolute(location)) {
      respond_error(call, "invalid_path",
                    "An absolute local file path is required.");
      return;
    }
    g_autoptr(GFile) file = g_file_new_for_path(location);
    g_autoptr(GError) error = nullptr;
    if (!g_file_trash(file, nullptr, &error)) {
      respond_error(call, "trash_failed",
                    error == nullptr ? "Could not move the file to Trash."
                                     : error->message);
      return;
    }
    respond(call, fl_value_new_bool(true));
    return;
  }
  if (g_strcmp0(method, "captureScreen") == 0) {
    capture_screen(call, arguments);
    return;
  }
  if (g_strcmp0(method, "openBrowserWindow") == 0) {
    const gchar* uri = get_string_argument(arguments, "url");
    std::string error;
    if (!open_browser_window(uri, &error)) {
      respond_error(call, "browser_open_failed", error);
    } else {
      respond(call, fl_value_new_bool(true));
    }
    return;
  }
  if (g_strcmp0(method, "setVideoProperties") == 0) {
    plugin->brightness = std::max(
        -100.0, std::min(100.0,
                         get_number_argument(arguments, "brightness", 0)));
    plugin->contrast = std::max(
        -100.0, std::min(100.0,
                         get_number_argument(arguments, "contrast", 0)));
    plugin->saturation = std::max(
        -100.0, std::min(100.0,
                         get_number_argument(arguments, "saturation", 0)));
    plugin->hue = std::max(
        -180.0, std::min(180.0, get_number_argument(arguments, "hue", 0)));
    apply_gstreamer_video_properties(plugin);
    apply_vlc_video_properties(plugin);
    respond(call, fl_value_new_bool(true));
    return;
  }
  if (g_strcmp0(method, "getState") == 0) {
    respond(call, get_player_state(plugin));
    return;
  }
  if (g_strcmp0(method, "setDvbChannelsFile") == 0) {
    const gchar* path = get_string_argument(arguments, "path");
    if (path == nullptr || *path == '\0') {
      respond_error(call, "invalid_argument",
                    "A DVB channel configuration file is required.");
    } else if (!g_setenv("GST_DVB_CHANNELS_CONF", path, TRUE)) {
      respond_error(call, "environment_error",
                    "Could not configure the GStreamer DVB channel file.");
    } else {
      respond(call, fl_value_new_bool(true));
    }
    return;
  }
  if (g_strcmp0(method, "setNextMedia") == 0) {
    const gchar* location = get_string_argument(arguments, "location");
    std::string error;
    gchar* uri = nullptr;
    if (location == nullptr || *location == '\0') {
      std::lock_guard<std::mutex> lock(plugin->transition_mutex);
      plugin->pending_next_uri.clear();
      respond(call, fl_value_new_bool(true));
    } else if (plugin->backend != Backend::kGStreamer) {
      respond(call, fl_value_new_bool(false));
    } else if (!parse_media_uri(location, &uri, &error)) {
      respond_error(call, "invalid_media", error);
    } else {
      std::lock_guard<std::mutex> lock(plugin->transition_mutex);
      plugin->pending_next_uri = uri;
      plugin->transition_armed = false;
      g_free(uri);
      respond(call, fl_value_new_bool(true));
    }
    return;
  }
  if (g_strcmp0(method, "skipChapter") == 0) {
    const gchar* direction = get_string_argument(arguments, "direction");
    if (g_strcmp0(direction, "next") != 0 &&
        g_strcmp0(direction, "previous") != 0) {
      respond_error(call, "invalid_argument",
                    "Chapter direction must be next or previous.");
      return;
    }
    const bool forward = g_strcmp0(direction, "next") == 0;
    const bool success =
        plugin->backend == Backend::kGStreamer
            ? skip_gstreamer_chapter(plugin, forward)
            : plugin->backend == Backend::kVlc
                  ? skip_vlc_chapter(plugin, forward)
                  : false;
    respond(call, fl_value_new_bool(success));
    return;
  }
  if (g_strcmp0(method, "setBackend") == 0) {
    const gchar* backend = get_string_argument(arguments, "backend");
    if (g_strcmp0(backend, "mpv") == 0) {
      stop_native_player(plugin);
      plugin->backend = Backend::kMpv;
      respond(call, fl_value_new_bool(true));
    } else if (g_strcmp0(backend, "gstreamer") == 0 ||
               g_strcmp0(backend, "vlc") == 0) {
      stop_native_player(plugin);
      plugin->backend = g_strcmp0(backend, "vlc") == 0 ? Backend::kVlc
                                                       : Backend::kGStreamer;
      plugin->error.clear();
      respond(call, fl_value_new_bool(true));
    } else {
      respond_error(call, "invalid_backend", "Unknown playback backend.");
    }
    return;
  }
  if (g_strcmp0(method, "open") == 0) {
    const gchar* location = get_string_argument(arguments, "location");
    const gchar* source_device =
        get_string_argument(arguments, "sourceDevice");
    plugin->source_device = source_device == nullptr ? "" : source_device;
    std::string error;
    bool success = false;
    if (plugin->backend == Backend::kGStreamer) {
      success = open_gstreamer_media(plugin, location, &error) !=
                GST_STATE_CHANGE_FAILURE;
    } else if (plugin->backend == Backend::kVlc) {
      success = open_vlc_media(plugin, location, &error);
    } else {
      error = "The mpv backend is managed by media_kit.";
    }
    if (success) {
      respond(call, fl_value_new_bool(true));
    } else {
      plugin->error = error;
      respond_error(call, "open_failed", error);
    }
    return;
  }
  if (g_strcmp0(method, "play") == 0) {
    bool success = false;
    if (plugin->backend == Backend::kGStreamer &&
        plugin->pipeline != nullptr) {
      success = gst_element_set_state(plugin->pipeline, GST_STATE_PLAYING) !=
                GST_STATE_CHANGE_FAILURE;
    } else if (plugin->backend == Backend::kVlc &&
               plugin->vlc_player != nullptr) {
      success = libvlc_media_player_play(plugin->vlc_player) == 0;
    }
    if (!success) {
      respond_error(call, "play_failed", "No native media is ready to play.");
    } else {
      plugin->completed = false;
      respond(call, fl_value_new_bool(true));
    }
    return;
  }
  if (g_strcmp0(method, "pause") == 0) {
    if (plugin->backend == Backend::kGStreamer &&
        plugin->pipeline != nullptr) {
      gst_element_set_state(plugin->pipeline, GST_STATE_PAUSED);
    } else if (plugin->backend == Backend::kVlc &&
               plugin->vlc_player != nullptr) {
      libvlc_media_player_set_pause(plugin->vlc_player, 1);
    }
    respond(call, fl_value_new_bool(true));
    return;
  }
  if (g_strcmp0(method, "stop") == 0) {
    stop_native_player(plugin);
    respond(call, fl_value_new_bool(true));
    return;
  }
  if (g_strcmp0(method, "seek") == 0) {
    const double seconds = std::max(
        0.0, get_number_argument(arguments, "seconds", 0.0));
    bool success = false;
    if (plugin->backend == Backend::kGStreamer &&
        plugin->pipeline != nullptr) {
      success = gst_element_seek_simple(
          plugin->pipeline, GST_FORMAT_TIME,
          static_cast<GstSeekFlags>(GST_SEEK_FLAG_FLUSH |
                                    GST_SEEK_FLAG_ACCURATE),
          static_cast<gint64>(seconds * GST_SECOND));
    } else if (plugin->backend == Backend::kVlc &&
               plugin->vlc_player != nullptr) {
      libvlc_media_player_set_time(
          plugin->vlc_player, static_cast<libvlc_time_t>(seconds * 1000));
      success = true;
    }
    if (!success) {
      respond_error(call, "seek_failed", "The current media cannot be seeked.");
    } else {
      respond(call, fl_value_new_bool(true));
    }
    return;
  }
  if (g_strcmp0(method, "setVolume") == 0) {
    const double volume = std::max(
        0.0, std::min(2.0, get_number_argument(arguments, "volume", 1.0)));
    if (plugin->backend == Backend::kGStreamer &&
        plugin->pipeline != nullptr) {
      g_object_set(plugin->pipeline, "volume", volume, nullptr);
    } else if (plugin->backend == Backend::kVlc &&
               plugin->vlc_player != nullptr) {
      libvlc_audio_set_volume(plugin->vlc_player,
                              static_cast<int>(std::lround(volume * 100)));
    }
    respond(call, fl_value_new_bool(true));
    return;
  }
  if (g_strcmp0(method, "setRate") == 0) {
    const double rate = std::max(
        0.25, std::min(4.0, get_number_argument(arguments, "rate", 1.0)));
    bool success = false;
    if (plugin->backend == Backend::kGStreamer &&
        plugin->pipeline != nullptr) {
      gint64 position = 0;
      gst_element_query_position(plugin->pipeline, GST_FORMAT_TIME, &position);
      success = gst_element_seek(
          plugin->pipeline, rate, GST_FORMAT_TIME,
          static_cast<GstSeekFlags>(GST_SEEK_FLAG_FLUSH |
                                    GST_SEEK_FLAG_ACCURATE),
          GST_SEEK_TYPE_SET, position, GST_SEEK_TYPE_NONE, GST_CLOCK_TIME_NONE);
    } else if (plugin->backend == Backend::kVlc &&
               plugin->vlc_player != nullptr) {
      success = libvlc_media_player_set_rate(
                    plugin->vlc_player, static_cast<float>(rate)) == 0;
    }
    if (!success) {
      respond_error(call, "rate_failed",
                    "The current backend could not change playback speed.");
    } else {
      respond(call, fl_value_new_bool(true));
    }
    return;
  }
  if (g_strcmp0(method, "dispose") == 0) {
    stop_native_player(plugin);
    respond(call, fl_value_new_bool(true));
    return;
  }

  g_autoptr(FlMethodResponse) response =
      FL_METHOD_RESPONSE(fl_method_not_implemented_response_new());
  fl_method_call_respond(call, response, nullptr);
}

}  // namespace

void rein_player_backend_plugin_register_with_registrar(
    FlPluginRegistrar* registrar) {
  auto* plugin = new Plugin();
  plugin->texture_registrar = FL_TEXTURE_REGISTRAR(
      g_object_ref(fl_plugin_registrar_get_texture_registrar(registrar)));
  plugin->texture = backend_texture_new();
  if (!fl_texture_registrar_register_texture(
          plugin->texture_registrar, FL_TEXTURE(plugin->texture))) {
    g_warning("Could not register the native playback texture.");
  }

  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  plugin->channel = fl_method_channel_new(
      fl_plugin_registrar_get_messenger(registrar), kChannelName,
      FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(plugin->channel, on_method_call,
                                            plugin, nullptr);
  g_object_set_data_full(G_OBJECT(registrar), kPluginDataKey, plugin,
                         destroy_plugin);
}
