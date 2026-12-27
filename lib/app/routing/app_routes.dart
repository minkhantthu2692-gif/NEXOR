abstract final class AppRoutes {
  static const String home = '/home';
  static const String translator = '/translator';
  static const String projects = '/projects';
  static const String scanner = '/scanner';
  static const String settings = '/settings';

  static String document(String documentId) {
    return '$home/documents/${Uri.encodeComponent(documentId)}';
  }

  static String? normalize(Uri uri) {
    final target = _targetFor(uri);
    if (target == null || target == uri.toString()) {
      return null;
    }
    return target;
  }

  static String? _targetFor(Uri uri) {
    final scheme = uri.scheme.toLowerCase();
    final host = uri.host.toLowerCase();
    final path = uri.path;

    if (scheme == 'nexor') {
      if (host == 'documents') {
        return _documentTarget(path);
      }
      if (host == 'home' ||
          host == 'translator' ||
          host == 'projects' ||
          host == 'scanner' ||
          host == 'settings') {
        if (path.isEmpty || path == '/') {
          return '/$host';
        }
        return null;
      }
      if (host.isNotEmpty) {
        return null;
      }
      if (path.isEmpty) {
        return home;
      }
      return _pathTarget(path);
    }

    return _pathTarget(path);
  }

  static String? _pathTarget(String path) {
    final normalized = _trimTrailingSlash(path.isEmpty ? '/' : path);
    if (normalized == '/' ||
        normalized == home ||
        normalized == '$home/documents') {
      return home;
    }
    if (normalized == translator ||
        normalized == projects ||
        normalized == scanner ||
        normalized == settings) {
      return normalized;
    }
    if (normalized.startsWith('/documents/')) {
      return _documentTarget(normalized.substring('/documents/'.length));
    }
    if (normalized.startsWith('$home/documents/')) {
      final target = _documentTarget(
        normalized.substring('$home/documents/'.length),
      );
      return target == normalized ? null : target;
    }
    return null;
  }

  static String? _documentTarget(String rawPath) {
    final rawId = rawPath.startsWith('/') ? rawPath.substring(1) : rawPath;
    if (rawId.isEmpty) {
      return home;
    }
    try {
      return document(Uri.decodeComponent(rawId));
    } on FormatException {
      return null;
    }
  }

  static String _trimTrailingSlash(String path) {
    if (path.length > 1 && path.endsWith('/')) {
      return path.substring(0, path.length - 1);
    }
    return path;
  }
}
