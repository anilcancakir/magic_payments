import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:magic/magic.dart';
import 'package:magic_payments/magic_payments.dart';
import 'package:magic_payments/src/drivers/billing_service_io.dart';

import '../test_helper.dart';

/// The five reads: what a failed one tells its caller, and the gate that keeps
/// them in ONE place.
///
/// The gate reads source text rather than calling anything, and that is
/// deliberate: the property under test is structural. A conditional import
/// compiles exactly one driver arm per target, so two copies of a read method
/// can never be observed disagreeing by any test, on any platform, however many
/// of them run. The duplication that prompted it was 106 lines in each arm
/// differing by a single line wrap, and it was invisible to a green analyze, a
/// green format check and 184 passing tests at once.
void main() {
  const String mixinPath = 'lib/src/drivers/billing_reads_over_http.dart';
  const String ioPath = 'lib/src/drivers/billing_service_io.dart';
  const String webPath = 'lib/src/drivers/billing_service_web.dart';

  const List<String> reads = <String>[
    'currentEntitlement(',
    'getPlans(',
    'getUsage(',
    'getInvoices(',
    'getPaymentMethod(',
  ];

  /// Source with comments removed, so prose naming a method cannot pass or fail
  /// an assertion about the code declaring one.
  String stripped(String path) {
    return File(path)
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '')
        .replaceAll(RegExp(r'^\s*///.*$', multiLine: true), '')
        .replaceAll(RegExp(r'^\s*//.*$', multiLine: true), '');
  }

  group('the shared reads live in exactly one place', () {
    test('the mixin declares all five', () {
      final String source = stripped(mixinPath);

      // Vacuity guard: an unreadable or emptied file would satisfy a `contains`
      // loop over nothing.
      expect(source, contains('mixin BillingReadsOverHttp'));

      for (final String read in reads) {
        expect(
          source,
          contains(read),
          reason:
              'A read missing from the mixin is a read missing from BOTH arms, '
              'and the analyzer will only say so for the arm being compiled.',
        );
      }
    });

    test('neither driver declares one of its own', () {
      for (final String path in <String>[ioPath, webPath]) {
        final String source = stripped(path);

        // Each arm must still be the file it claims to be, or the loop below
        // asserts the absence of methods from an empty string.
        expect(source, contains('with BillingReadsOverHttp'));

        for (final String read in reads) {
          expect(
            source,
            isNot(contains(read)),
            reason:
                '$path declares $read itself, so the mixin is being shadowed '
                'and the two arms can drift apart again. Only one arm compiles '
                'per target, so no run of this suite would catch that.',
          );
        }
      }
    });

    test('the mixin carries no platform seam of its own', () {
      // It is taken by BOTH arms, so a platform import here would drag one
      // arm's libraries into the other and a platform branch would answer
      // "which rail" with "which device". Raw source, comments included, so
      // prose that named one fails too: a docblock is where the next one
      // arrives.
      final String raw = File(mixinPath).readAsStringSync();

      for (final String seam in <String>[
        'dart.library',
        'dart:html',
        'dart:io',
        'kIsWeb',
        'Platform.is',
        'defaultTargetPlatform',
      ]) {
        expect(raw, isNot(contains(seam)));
      }
    });
  });

  group('a failed read says why', () {
    final BillingServiceIo driver = BillingServiceIo();
    late FakeLogManager log;

    // Each read with the path it asks for, the sentence it throws when the
    // answer carries none of its own, and the one for a body of the wrong shape.
    final Map<String, (String, String, String, Future<Object> Function())>
    calls = {
      'currentEntitlement': (
        '/billing',
        'Failed to load the billing entitlement.',
        'Malformed billing entitlement response.',
        driver.currentEntitlement,
      ),
      'getPlans': (
        '/billing/plans',
        'Failed to load the plan catalog.',
        'Malformed plan catalog response.',
        driver.getPlans,
      ),
      'getUsage': (
        '/billing/usage',
        'Failed to load usage.',
        'Malformed usage response.',
        driver.getUsage,
      ),
      'getInvoices': (
        '/billing/invoices',
        'Failed to load invoices.',
        'Malformed invoices response.',
        driver.getInvoices,
      ),
      'getPaymentMethod': (
        '/billing/payment-method',
        'Failed to load the payment method.',
        'Malformed payment method response.',
        driver.getPaymentMethod,
      ),
    };

    // The status answered, then the code, statusCode and notServed the caller
    // reads off the exception, and the level the failure is logged at.
    const List<(int, BillingErrorCode, int?, bool, String)> answers = [
      (404, BillingErrorCode.unknown, 404, true, 'debug'),
      (405, BillingErrorCode.unknown, 405, true, 'debug'),
      (500, BillingErrorCode.unknown, 500, false, 'error'),
      (0, BillingErrorCode.network, null, false, 'error'),
    ];

    Matcher throwsBilling({
      required BillingErrorCode code,
      required int? statusCode,
      required bool notServed,
      required String message,
    }) {
      return throwsA(
        isA<BillingException>()
            .having((e) => e.code, 'code', code)
            .having((e) => e.statusCode, 'statusCode', statusCode)
            .having((e) => e.notServed, 'notServed', notServed)
            .having((e) => e.message, 'message', message),
      );
    }

    setUp(() => log = Log.fake());

    tearDown(() {
      Http.unfake();
      Log.unfake();
      resetPaymentsState();
    });

    for (final MapEntry(key: method, value: (path, fallback, malformed, read))
        in calls.entries) {
      for (final (status, code, statusCode, notServed, level) in answers) {
        final String outcome = notServed ? 'not served' : code.name;

        test('$method answered with $status is $outcome', () async {
          // Status 0 is magic's "no answer came back", so it carries no body.
          final String message = status == 0 ? fallback : 'Refused.';
          Http.fake({
            path: Http.response(
              status == 0 ? null : {'message': message},
              status,
            ),
          });

          await expectLater(
            read(),
            throwsBilling(
              code: code,
              statusCode: statusCode,
              notServed: notServed,
              message: message,
            ),
          );

          expect(log.entries.single.level, level);
          expect(
            log.entries.single.message,
            startsWith('[BillingServiceIo.$method]'),
          );
        });
      }

      test('$method answered with a malformed 200 stays unknown', () async {
        Http.fake({path: Http.response('<html></html>')});

        await expectLater(
          read(),
          throwsBilling(
            code: BillingErrorCode.unknown,
            statusCode: null,
            notServed: false,
            message: malformed,
          ),
        );

        expect(log.entries, isEmpty);
      });
    }
  });
}
