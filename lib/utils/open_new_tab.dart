// Opens a URL in a new browser tab on web, or external browser on native.
export 'open_new_tab_stub.dart'
    if (dart.library.html) 'open_new_tab_web.dart';
