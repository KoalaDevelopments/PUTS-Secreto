import 'dart:async';

import 'package:app_links/app_links.dart';

import '../config/api_config.dart';
import 'join_code.dart';

/// Emits join codes from Universal Links / App Links
/// (`https://secreto.puts.koaladevelopments.com/j/CODE`), including the link
/// that cold-started the app. Links that aren't join links are ignored.
class JoinLinkListener {
  JoinLinkListener({AppLinks? appLinks, ApiConfig? config})
    : _appLinks = appLinks ?? AppLinks(),
      _extraHosts = {
        if (config != null && config.baseUrl.host.isNotEmpty)
          config.baseUrl.host.toLowerCase(),
      };

  final AppLinks _appLinks;
  final Set<String> _extraHosts;

  /// `uriLinkStream` already replays the initial link on first listen
  /// (app_links >= 6), so this single stream covers cold and warm starts.
  Stream<String> get codes => _appLinks.uriLinkStream
      .map((uri) => JoinCode.fromUri(uri, extraHosts: _extraHosts))
      .where((code) => code != null)
      .cast<String>()
      .distinct();
}
