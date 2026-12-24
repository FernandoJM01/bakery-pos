import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the till decodes JSON inline, never in a helper isolate', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final t = container.read(dioProvider).transformer;
    expect(t, isA<FusedTransformer>());
    expect((t as FusedTransformer).contentLengthIsolateThreshold, -1);
  });
}
