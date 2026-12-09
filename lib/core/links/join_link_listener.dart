import 'dart:async';

import 'package:app_links/app_links.dart';

import '../config/api_config.dart';
import 'invite_link.dart';

/// Emits invite and access recovery links from Universal Links / App Links
/// (`https://secreto.puts.koaladevelopments.com/j/CODE[#t=TOKEN]`), including
/// the link that cold-started the app. Links that aren't join links are
/// ignored.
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
  Stream<InviteLink> get links => _appLinks.uriLinkStream
      .map((uri) => InviteLink.fromUri(uri, extraHosts: _extraHosts))
      .where((link) => link != null)
      .cast<InviteLink>()
      .distinct();
}
