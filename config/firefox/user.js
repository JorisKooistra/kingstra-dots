// >>> kingstra performance profile >>>
// Conservative Firefox defaults focused on smoother day-to-day performance.
// Websitecache in het geheugen in plaats van op de (trage, volle) SSD:
// schrijven naar schijf liet Firefox haperen zodra iets anders de schijf bezette.
user_pref("browser.cache.disk.enable", false);
user_pref("browser.cache.memory.enable", true);
user_pref("browser.cache.memory.capacity", 524288);
user_pref("browser.sessionstore.interval", 60000);
user_pref("browser.sessionstore.max_tabs_undo", 10);
user_pref("browser.tabs.unloadOnLowMemory", true);
user_pref("layers.gpu-process.enabled", true);
// NVIDIA + Wayland: dmabuf-buffers en de native WebRender-compositor
// geforceerd aan lieten Firefox 162 met driver 580.196.11 crashen
// ("Failed to obtain buffer", "Fallback configurations exhausted").
// Expliciet uit, zodat oude waarden in prefs.js ook overschreven worden.
user_pref("gfx.webrender.compositor", false);
user_pref("widget.dmabuf.force-enabled", false);
user_pref("media.ffmpeg.vaapi.enabled", false);
user_pref("media.hardware-video-decoding.force-enabled", false);
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);
// De nieuwe-tabbladpagina krijgt het thema (userContent.css); zonder
// advertenties en nieuwsfeed blijft alleen de zoekbalk en je snelkoppelingen.
user_pref("browser.newtabpage.activity-stream.showSponsored", false);
user_pref("browser.newtabpage.activity-stream.showSponsoredTopSites", false);
user_pref("browser.newtabpage.activity-stream.feeds.section.topstories", false);
user_pref("browser.newtabpage.activity-stream.feeds.topsites", true);
// Pdf's: Firefox opent ze niet meer zelf (ook niet vanzelf na downloaden).
// Een gedownloade pdf blijft in Downloads; klik je erop, dan opent Papers
// (de standaard-app). kingstra-firefox-optimize zet handlers.json op opslaan.
user_pref("pdfjs.disabled", true);
user_pref("browser.download.open_pdf_attachments_inline", false);
// <<< kingstra performance profile <<<
