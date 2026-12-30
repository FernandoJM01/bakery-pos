import 'package:web/web.dart' as web;

void openLink(String url) {
  final a = web.HTMLAnchorElement()..href = url;
  web.document.body!.append(a);
  a.click();
  a.remove();
}
