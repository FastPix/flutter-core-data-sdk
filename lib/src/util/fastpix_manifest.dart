import 'dart:convert';

import 'package:http/http.dart' as http;

/// Reads a FastPix master manifest and returns the first playlist URL in it.
///
/// That URL carries the encrypted media details the backend decodes to fill
/// in the media ID; the `stream.fastpix.*` URL the app plays does not.
/// Returns null for any other source, or when the manifest is unavailable.
Future<Uri?> fetchFastPixPlaylistUrl(String? sourceUrl) async {
  final master = Uri.tryParse(sourceUrl ?? '');
  if (master == null ||
      !master.host.startsWith('stream.fastpix.') ||
      !master.path.endsWith('.m3u8')) {
    return null;
  }
  final response = await http.get(master).timeout(const Duration(seconds: 10));
  if (response.statusCode != 200) return null;
  for (final line in const LineSplitter().convert(response.body)) {
    final text = line.trim();
    if (text.isNotEmpty && !text.startsWith('#')) return master.resolve(text);
  }
  return null;
}
