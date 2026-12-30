import 'open_link_io.dart'
    if (dart.library.js_interop) 'open_link_web.dart'
    as impl;

/// Opens [url] in the browser (a download for an APK). Does nothing outside
/// the web.
void openLink(String url) => impl.openLink(url);
