import 'package:url_launcher/url_launcher.dart';

/// Schemes a message link may open. Like Mattermost Desktop, anything else
/// (file:, custom app schemes, …) is refused rather than handed to the OS.
const _allowedSchemes = {'http', 'https', 'mailto', 'tel'};

/// Opens [url] in the default browser or mail/phone app; returns false and
/// does nothing for unsafe or malformed links.
Future<bool> openExternalLink(String url) async {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || !_allowedSchemes.contains(uri.scheme.toLowerCase())) {
    return false;
  }
  if ((uri.scheme == 'http' || uri.scheme == 'https') && uri.host.isEmpty) {
    return false;
  }
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}
