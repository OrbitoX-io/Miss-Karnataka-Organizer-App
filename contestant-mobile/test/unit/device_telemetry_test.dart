import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miss_karnataka_contestant/core/network/api_client.dart';
import 'package:miss_karnataka_contestant/core/network/device_telemetry.dart';
import 'package:miss_karnataka_contestant/core/network/interceptors.dart';

class _RecordingAdapter implements HttpClientAdapter {
  RequestOptions? lastOptions;
  int calls = 0;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls += 1;
    lastOptions = options;
    return ResponseBody.fromString(
      '{"data":{"recorded":true}}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

void main() {
  test('DeviceTelemetrySnapshot builds normalized headers', () {
    const snapshot = DeviceTelemetrySnapshot(
      deviceId: 'dev_123',
      platform: 'ANDROID',
      brand: 'Samsung',
      model: 'SM-S928B',
      osVersion: 'Android 15',
      appVersion: '1.0.1+5',
    );

    expect(snapshot.toHeaders(), {
      'X-Device-Id': 'dev_123',
      'X-Device-Platform': 'ANDROID',
      'X-Device-Brand': 'Samsung',
      'X-Device-Model': 'SM-S928B',
      'X-Device-OS': 'Android 15',
      'X-App-Version': '1.0.1+5',
    });
  });

  test('DeviceTelemetryInterceptor injects headers and respects cooldown on ping',
      () async {
    final telemetryService = DeviceTelemetryService(
      loader: () async => const DeviceTelemetrySnapshot(
        deviceId: 'dev_ios_1',
        platform: 'IOS',
        brand: 'Apple',
        model: 'iPhone16,2',
        osVersion: 'iOS 18.2',
        appVersion: '1.0.1+5',
      ),
    );

    final adapter = _RecordingAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com/api/v1'));
    dio.httpClientAdapter = adapter;
    dio.interceptors.add(DeviceTelemetryInterceptor(telemetryService));

    final client = ApiClient(
      dio: dio,
      baseUrl: 'https://api.example.com/api/v1',
    );

    await telemetryService.sendPresencePing(client);
    await telemetryService.sendPresencePing(client); // Within 60s cooldown

    expect(adapter.calls, 1);
    expect(adapter.lastOptions?.path, '/me/telemetry');
    expect(adapter.lastOptions?.headers['X-Device-Id'], 'dev_ios_1');
    expect(adapter.lastOptions?.headers['X-Device-Platform'], 'IOS');
    expect(adapter.lastOptions?.headers['X-Device-Model'], 'iPhone16,2');
    expect(adapter.lastOptions?.headers['X-Device-OS'], 'iOS 18.2');
    expect(adapter.lastOptions?.headers['X-App-Version'], '1.0.1+5');
  });
}
