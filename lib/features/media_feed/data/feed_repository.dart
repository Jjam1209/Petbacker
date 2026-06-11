import 'dart:convert';
import 'package:http/http.dart' as http;
import 'moment_model.dart';

class FeedRepository {
  static const String _baseUrl = 'https://pbapi.forwen.com/v5/moments';
  static const int _perPage = 10;

  /// Fetches a page of moments.
  ///
  /// - First call: [tagHeader] is null, uses `refresh=1`
  /// - Subsequent calls: pass the `Tag` from the previous response header
  ///
  /// Returns a record of (moments, nextTag).
  /// nextTag == null means no more pages.
  Future<({List<Moment> moments, String? nextTag})> fetchMoments({
    String? tagHeader,
  }) async {
    final bool isFirstPage = tagHeader == null;
    final url = Uri.parse(
      '$_baseUrl?refresh=${isFirstPage ? 1 : 0}&type=0&auth=0&per_page=$_perPage',
    );

    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (tagHeader != null) {
      headers['Tag'] = tagHeader;
    }

    final response = await http.get(url, headers: headers).timeout(
          const Duration(seconds: 15),
        );

    // 204 = no content yet / end of feed
    if (response.statusCode == 204) {
      return (moments: <Moment>[], nextTag: response.headers['tag']);
    }

    if (response.statusCode != 200) {
      throw Exception(
        'Failed to load feed: ${response.statusCode} ${response.reasonPhrase}',
      );
    }

    // Extract Tag for next page
    final nextTag = response.headers['tag'];

    // Parse JSON body (array)
    final List<dynamic> jsonList =
        json.decode(response.body) as List<dynamic>;

    final moments = jsonList
        .map((item) => Moment.fromJson(item as Map<String, dynamic>))
        .where((m) => m.hasContent)
        .toList();

    return (moments: moments, nextTag: nextTag);
  }
}
