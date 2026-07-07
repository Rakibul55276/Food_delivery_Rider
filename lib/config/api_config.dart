class ApiConfig {
  static const String baseUrl =
      'https://food-delivery-api-1-k78g.onrender.com/api/rider';

  static const String rootUrl =
      'https://food-delivery-api-1-k78g.onrender.com';

  static String imageUrl(String? path) {
    if (path == null || path.isEmpty) return '';

    if (path.startsWith('http')) {
      return path;
    }

    path = path.replaceFirst('public/', '');
    path = path.replaceFirst('storage/', '');

    return '$rootUrl/storage/$path';
  }
}