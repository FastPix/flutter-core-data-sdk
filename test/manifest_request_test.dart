import 'dart:convert';

import 'package:fastpix_flutter_core_data/fastpix_flutter_core_data.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart' hide EventDispatcher;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';

const _source = 'https://stream.fastpix.io/playback-id.m3u8';
const _playlist =
    'https://manifest.fastpix.io/encrypted%2Fdetails%3D%3D/stream_0.m3u8'
    '?cdn=cloudflare&signature=a%2Bb%3D';
const _manifest = '#EXTM3U\n'
    '#EXT-X-STREAM-INF:BANDWIDTH=500000\n'
    '$_playlist\n'
    '#EXT-X-STREAM-INF:BANDWIDTH=900000\n'
    'https://manifest.fastpix.io/other/stream_1.m3u8\n';

class _Observer implements PlayerObserver {
  _Observer(this._url);

  final String _url;

  @override
  String? sourceUrl() => _url;

  @override
  int playHeadTime() => 0;

  @override
  bool isFullScreen() => false;

  @override
  bool isLive() => false;

  @override
  bool isAutoPlay() => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// Plays [sourceUrl] in a session whose manifest requests get [manifest], and
/// returns the uploaded events and the manifest URLs requested.
Future<({List<Map<String, dynamic>> events, List<String> manifestRequests})>
    _runSession(String sourceUrl, http.Response Function() manifest) async {
  final events = <Map<String, dynamic>>[];
  final manifestRequests = <String>[];
  final client = MockClient((request) async {
    if (request.method == 'POST') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      events.addAll((body['events'] as List).cast<Map<String, dynamic>>());
      return http.Response('', 200);
    }
    manifestRequests.add(request.url.toString());
    return manifest();
  });

  await http.runWithClient(() async {
    final metrics = FastPixMetricsBuilder()
        .setMetricsConfiguration(MetricsConfiguration(
          workspaceId: 'workspace',
          beaconUrl: 'example.com',
          viewerId: 'b2c9a1e4-3d6f-4a8b-9c1d-2e5f7a0b3c4d',
          videoData: VideoData(videoId: 'video'),
        ))
        .setPlayerObserver(_Observer(sourceUrl))
        .build();
    await metrics.dispatchEvent(PlayerEvent.viewBegin);
    await metrics.dispatchEvent(PlayerEvent.viewBegin);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    await metrics.dispose(true);
  }, () => client);

  return (events: events, manifestRequests: manifestRequests);
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized()
        .defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          (call) async => call.method == 'check' ? ['wifi'] : null,
        );
    PackageInfo.setMockInitialValues(
      appName: 'Example',
      packageName: 'com.example.app',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  Iterable<Map<String, dynamic>> requests(List<Map<String, dynamic>> events) =>
      events.where((e) => e['evna'] == 'requestCompleted');

  test('a FastPix view reports its playlist URL once', () async {
    final session =
        await _runSession(_source, () => http.Response(_manifest, 200));

    expect(session.manifestRequests, [_source]);
    final request = requests(session.events).single;
    expect(request['rqty'], 'manifest');
    expect(request['rqur'], _playlist);
    expect(request['rqhn'], 'manifest.fastpix.io');
    expect(request['veid'], session.events.first['veid']);
  });

  test('other sources are not requested', () async {
    final session = await _runSession('https://example.com/video.m3u8',
        () => http.Response(_manifest, 200));

    expect(session.manifestRequests, isEmpty);
    expect(requests(session.events), isEmpty);
  });

  test('a failed manifest request does not affect the view', () async {
    for (final manifest in <http.Response Function()>[
      () => http.Response('', 404),
      () => throw http.ClientException('offline'),
    ]) {
      final session = await _runSession(_source, manifest);
      final names = session.events.map((e) => e['evna']);
      expect(names, containsAll(['viewBegin', 'viewCompleted']));
      expect(requests(session.events), isEmpty);
    }
  });
}
