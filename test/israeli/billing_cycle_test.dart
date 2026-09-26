import 'package:flutter_test/flutter_test.dart';
import 'package:waterflyiii/israeli/accounts_service.dart';

DateTime d(int y, int m, int day) => DateTime(y, m, day);

void main() {
  // The real billing dates observed on the user's cards in September 2026.
  // 2026-10-10 is a Saturday, so some issuers bill on Sunday the 11th while
  // others keep the 10th — the case the old fixed-cycle-day window missed.
  final List<DateTime> maxCard = <DateTime>[
    d(2026, 6, 10),
    d(2026, 7, 10),
    d(2026, 8, 10),
    d(2026, 8, 11),
    d(2026, 9, 10),
    d(2026, 10, 11),
  ];
  final List<DateTime> isracard = <DateTime>[
    d(2026, 6, 10),
    d(2026, 7, 10),
    d(2026, 8, 10),
    d(2026, 9, 10),
    d(2026, 10, 10),
  ];

  group('billing dates around today', () {
    test('picks a bill that shifted off Saturday to the 11th', () {
      final ({DateTime? prevCharge, DateTime? nextCharge}) r =
          splitBillingDates(maxCard, d(2026, 9, 26));
      expect(r.nextCharge, d(2026, 10, 11));
      expect(r.prevCharge, d(2026, 9, 10));
    });

    test('picks the nominal 10th when the issuer did not shift', () {
      final ({DateTime? prevCharge, DateTime? nextCharge}) r =
          splitBillingDates(isracard, d(2026, 9, 26));
      expect(r.nextCharge, d(2026, 10, 10));
      expect(r.prevCharge, d(2026, 9, 10));
    });

    test('a card with no future bill reports none', () {
      // 6627 / 9924: last activity in August, nothing upcoming.
      final ({DateTime? prevCharge, DateTime? nextCharge}) r =
          splitBillingDates(<DateTime>[
            d(2026, 8, 10),
            d(2026, 9, 10),
          ], d(2026, 9, 26));
      expect(r.nextCharge, isNull);
      expect(r.prevCharge, d(2026, 9, 10));
    });

    test('a bill dated today counts as already charged', () {
      final ({DateTime? prevCharge, DateTime? nextCharge}) r =
          splitBillingDates(maxCard, d(2026, 10, 11));
      expect(r.prevCharge, d(2026, 10, 11));
      expect(r.nextCharge, isNull);
    });

    test('only the earliest upcoming bill is taken, not later instalments', () {
      // A purchase split over several months leaves future billing dates;
      // November's instalment must not join October's bill.
      final ({DateTime? prevCharge, DateTime? nextCharge}) r =
          splitBillingDates(<DateTime>[
            d(2026, 9, 10),
            d(2026, 10, 11),
            d(2026, 11, 10),
            d(2026, 12, 10),
          ], d(2026, 9, 26));
      expect(r.nextCharge, d(2026, 10, 11));
    });

    test('an empty card reports no dates at all', () {
      final ({DateTime? prevCharge, DateTime? nextCharge}) r =
          splitBillingDates(<DateTime>[], d(2026, 9, 26));
      expect(r.prevCharge, isNull);
      expect(r.nextCharge, isNull);
    });
  });

  test('the old fixed 10th-to-10th window is what dropped the shifted bill',
      () {
    // Regression guard: (Sep 10, Oct 10] excludes Oct 11 by one day, which is
    // why every Max card summed to zero.
    final DateTime windowEnd = d(2026, 10, 10);
    final DateTime shifted = d(2026, 10, 11);
    expect(shifted.isAfter(windowEnd), isTrue);
    expect(
      splitBillingDates(maxCard, d(2026, 9, 26)).nextCharge,
      shifted,
    );
  });
}
