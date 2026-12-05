import 'package:flutter_test/flutter_test.dart';
import 'package:imrpo/features/commitments/domain/entities/payment_commitment.dart';

PaymentCommitment _sharedExample() {
  return PaymentCommitment(
    id: 'g',
    kind: CommitmentKind.gameya,
    title: 'جمعية',
    monthlyAmount: 2000,
    totalCount: 10,
    seats: [
      const GameyaSeat(name: 'معتصم', partnerName: 'كريم'),
      const GameyaSeat(name: 'نورا'),
      const GameyaSeat(name: 'معتصم', partnerName: 'كريم'),
      for (var i = 0; i < 7; i++) GameyaSeat(name: 'شخص $i'),
    ],
  );
}

void main() {
  test('shared turn splits one pot and each receiver pays half', () {
    final item = _sharedExample();
    final round = GameyaRound(item, 1);

    expect(round.payOf(0, partner: false), 1000);
    expect(round.payOf(0, partner: true), 1000);
    expect(round.payOf(2, partner: false), 0);
    expect(round.payOf(2, partner: true), 0);
    expect(round.payOf(1, partner: false), 2000);

    final pot = round.slots.fold<double>(0, (sum, slot) => sum + slot.pay);
    expect(pot, 18000);
    expect(round.receiveOf(0, partner: false), 9000);
    expect(round.receiveOf(0, partner: true), 9000);
    expect(round.receiveOf(2, partner: false), 0);
    expect(round.payersDue, 10);
  });

  test('a second share does not pay on the month its owner receives', () {
    final item = PaymentCommitment(
      id: 'solo',
      kind: CommitmentKind.gameya,
      title: 'جمعية',
      monthlyAmount: 2000,
      totalCount: 4,
      seats: const [
        GameyaSeat(name: 'معتصم'),
        GameyaSeat(name: 'كريم'),
        GameyaSeat(name: 'معتصم'),
        GameyaSeat(name: 'نورا'),
      ],
    );
    final round = GameyaRound(item, 1);

    expect(round.payOf(0, partner: false), 0);
    expect(round.payOf(2, partner: false), 0);
    expect(round.receiveOf(0, partner: false), 4000);
  });

  test('payments raise the gameya balance and collection spends it', () {
    var item = _sharedExample();
    final round = GameyaRound(item, 1);
    for (final slot in round.slots.where((slot) => slot.pay > 0)) {
      item = item.markPersonPaid(
        slot.index,
        partner: slot.partner,
        on: DateTime(2026, 11, 7),
      );
    }
    expect(item.safePaid, 0);
    expect(item.associationBalance, 18000);
    expect(GameyaRound(item, 1).paidCountFor(item), 10);
    expect(item.seats.first.paidOn, DateTime(2026, 11, 7));

    item = item.togglePersonPay(0, on: DateTime(2026, 11, 8));
    expect(GameyaRound(item, 1).paidCountFor(item), 9);
    expect(item.associationBalance, 17000);

    item = item.togglePersonPay(0, on: DateTime(2026, 11, 8));
    item = item.markPersonCollected(0, on: DateTime(2026, 11, 7));
    item = item.markPersonCollected(0, partner: true, on: DateTime(2026, 11, 7));

    expect(item.safePaid, 1);
    expect(item.associationBalance, 0);
    expect(item.openRound, 2);
  });
}
