import 'package:equatable/equatable.dart';

enum CommitmentKind { gameya, installment }

/// One payout turn. [partnerName] shares the turn with [name].
class GameyaSeat extends Equatable {
  final String name;
  final String? partnerName;
  final DateTime? paymentOn;
  final DateTime? collectionOn;
  final DateTime? partnerPaymentOn;
  final DateTime? partnerCollectionOn;
  final int paidRounds;
  final int partnerPaidRounds;
  /// Date the latest payment was recorded. Empty for marks made before this.
  final DateTime? paidOn;
  final DateTime? partnerPaidOn;
  final int collectedRounds;
  final int partnerCollectedRounds;
  final DateTime? collectedOn;
  final DateTime? partnerCollectedOn;

  const GameyaSeat({
    required this.name,
    this.partnerName,
    this.paymentOn,
    this.collectionOn,
    this.partnerPaymentOn,
    this.partnerCollectionOn,
    this.paidRounds = 0,
    this.partnerPaidRounds = 0,
    this.paidOn,
    this.partnerPaidOn,
    this.collectedRounds = 0,
    this.partnerCollectedRounds = 0,
    this.collectedOn,
    this.partnerCollectedOn,
  });

  GameyaSeat copyWith({
    int? paidRounds,
    int? partnerPaidRounds,
    DateTime? paidOn,
    DateTime? partnerPaidOn,
    bool clearPaidOn = false,
    bool clearPartnerPaidOn = false,
    int? collectedRounds,
    int? partnerCollectedRounds,
    DateTime? collectedOn,
    DateTime? partnerCollectedOn,
    bool clearCollectedOn = false,
    bool clearPartnerCollectedOn = false,
  }) {
    return GameyaSeat(
      name: name,
      partnerName: partnerName,
      paymentOn: paymentOn,
      collectionOn: collectionOn,
      partnerPaymentOn: partnerPaymentOn,
      partnerCollectionOn: partnerCollectionOn,
      paidRounds: paidRounds ?? this.paidRounds,
      partnerPaidRounds: partnerPaidRounds ?? this.partnerPaidRounds,
      paidOn: clearPaidOn ? null : (paidOn ?? this.paidOn),
      partnerPaidOn:
          clearPartnerPaidOn ? null : (partnerPaidOn ?? this.partnerPaidOn),
      collectedRounds: collectedRounds ?? this.collectedRounds,
      partnerCollectedRounds:
          partnerCollectedRounds ?? this.partnerCollectedRounds,
      collectedOn: clearCollectedOn ? null : (collectedOn ?? this.collectedOn),
      partnerCollectedOn: clearPartnerCollectedOn
          ? null
          : (partnerCollectedOn ?? this.partnerCollectedOn),
    );
  }

  bool get isSplit => (partnerName?.trim().isNotEmpty ?? false);

  String joined(String Function(String first, String second) join) {
    if (!isSplit) return name;
    return join(name, partnerName!.trim());
  }

  @override
  List<Object?> get props => [
        name,
        partnerName,
        paymentOn,
        collectionOn,
        partnerPaymentOn,
        partnerCollectionOn,
        paidRounds,
        partnerPaidRounds,
        paidOn,
        partnerPaidOn,
        collectedRounds,
        partnerCollectedRounds,
        collectedOn,
        partnerCollectedOn,
      ];
}

/// Personal tracker for a rotating savings circle (جمعية) or an installment plan (قسط).
class PaymentCommitment extends Equatable {
  final String id;
  final CommitmentKind kind;
  final String title;
  final double monthlyAmount;
  final int totalCount;
  final int paidCount;
  final int dueDay;
  /// 1-based month you receive the gameya pot. Unused for installments.
  final int myTurn;
  /// Gameya turns in payout order. Index 0 receives the pot in month 1.
  final List<GameyaSeat> seats;
  final DateTime? startsOn;
  final DateTime? endsOn;
  /// `yyyy-MM` of the last marked payment, or empty.
  final String lastPaidYm;
  final String notes;
  /// Wallet the monthly share is paid from (same sources as Expenses).
  final String payFrom;
  /// Expense category the monthly share is filed under.
  final String expenseCategory;
  /// Wallet a gameya pot is added to (an Income source).
  final String receiveInto;
  final String lastExpenseId;
  final String lastIncomeId;
  /// Last person marked paid. -1 when there is nothing to undo.
  final int lastMarkIndex;
  final bool lastMarkPartner;
  /// True when the last mark recorded a payout, not a payment.
  final bool lastMarkReceive;

  const PaymentCommitment({
    required this.id,
    required this.kind,
    required this.title,
    required this.monthlyAmount,
    required this.totalCount,
    this.paidCount = 0,
    this.dueDay = 1,
    this.myTurn = 1,
    this.seats = const [],
    this.startsOn,
    this.endsOn,
    this.lastPaidYm = '',
    this.notes = '',
    this.payFrom = 'Cash',
    this.expenseCategory = 'Bills',
    this.receiveInto = 'Cash',
    this.lastExpenseId = '',
    this.lastIncomeId = '',
    this.lastMarkIndex = -1,
    this.lastMarkPartner = false,
    this.lastMarkReceive = false,
  });

  static String yearMonth(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}';

  bool get isGameya => kind == CommitmentKind.gameya;

  /// Primary name of each turn, in payout order.
  List<String> get members => seats.map((seat) => seat.name).toList();

  int get safeTotal => totalCount < 1 ? 1 : totalCount;

  int get safePaid => paidCount.clamp(0, safeTotal);

  int get remainingCount => (safeTotal - safePaid).clamp(0, safeTotal);

  double get remainingMoney => remainingCount * monthlyAmount;

  double get paidMoney => safePaid * monthlyAmount;

  /// Full pot you receive on your gameya turn.
  double get payout => monthlyAmount * safeTotal;

  double get progress => safePaid / safeTotal;

  bool get isFinished => safePaid >= safeTotal;

  bool seatPaidThisRound(int index, {bool partner = false}) {
    if (index < 0 || index >= seats.length || isFinished) return false;
    return _paidThrough(index, partner: partner) >= openRound;
  }

  bool seatCollectedThisRound(int index, {bool partner = false}) {
    if (index < 0 || index >= seats.length || isFinished) return false;
    return _collectedThrough(index, partner: partner) >= openRound;
  }

  int _paidThrough(int index, {required bool partner}) {
    final seat = seats[index];
    return partner ? seat.partnerPaidRounds : seat.paidRounds;
  }

  int _collectedThrough(int index, {required bool partner}) {
    final seat = seats[index];
    return partner ? seat.partnerCollectedRounds : seat.collectedRounds;
  }

  /// Round currently collecting payments. Each person can be marked once.
  int get openRound => isFinished ? safeTotal : safePaid + 1;

  bool get tracksPeople => isGameya && seats.isNotEmpty;

  /// Money sitting in this gameya. Payments add to it; a payout subtracts.
  /// Closed months stay in the total only when their dates were recorded.
  double get associationBalance {
    if (!tracksPeople || monthlyAmount <= 0) return 0;
    final last = isFinished ? safeTotal : openRound;
    var total = 0.0;
    for (var round = 1; round <= last; round++) {
      final calc = GameyaRound(this, round);
      for (final slot in calc.slots) {
        final seat = seats[slot.index];
        final paidRounds =
            slot.partner ? seat.partnerPaidRounds : seat.paidRounds;
        final paidOn = slot.partner ? seat.partnerPaidOn : seat.paidOn;
        if (slot.pay > 0 && paidRounds >= round) {
          final legacyOpen = round == openRound && !isFinished;
          if (paidOn != null || legacyOpen) total += slot.pay;
        }
        final collectedRounds = slot.partner
            ? seat.partnerCollectedRounds
            : seat.collectedRounds;
        final collectedOn =
            slot.partner ? seat.partnerCollectedOn : seat.collectedOn;
        if (slot.receive > 0 &&
            collectedOn != null &&
            collectedRounds >= round) {
          total -= slot.receive;
        }
      }
    }
    return total;
  }

  PaymentCommitment togglePersonPay(
    int index, {
    bool partner = false,
    DateTime? on,
  }) {
    if (seatPaidThisRound(index, partner: partner)) {
      return unmarkPersonPay(index, partner: partner);
    }
    return markPersonPaid(index, partner: partner, on: on);
  }

  PaymentCommitment togglePersonCollect(
    int index, {
    bool partner = false,
    DateTime? on,
  }) {
    if (seatCollectedThisRound(index, partner: partner)) {
      return unmarkPersonCollect(index, partner: partner);
    }
    return markPersonCollected(index, partner: partner, on: on);
  }

  PaymentCommitment markPersonPaid(
    int index, {
    bool partner = false,
    DateTime? on,
  }) {
    if (!tracksPeople || isFinished) return this;
    if (index < 0 || index >= seats.length) return this;
    final seat = seats[index];
    if (partner && !seat.isSplit) return this;
    final round = openRound;
    final due = GameyaRound(this, round).payOf(index, partner: partner);
    if (due <= 0 || seatPaidThisRound(index, partner: partner)) return this;
    final when = _dateOnly(on ?? DateTime.now());
    final updated = partner
        ? seat.copyWith(partnerPaidRounds: round, partnerPaidOn: when)
        : seat.copyWith(paidRounds: round, paidOn: when);
    return _withSeat(
      index,
      updated,
      round: round,
      partner: partner,
      receive: false,
    );
  }

  PaymentCommitment unmarkPersonPay(int index, {bool partner = false}) {
    if (!tracksPeople) return this;
    if (index < 0 || index >= seats.length) return this;
    final paid = _paidThrough(index, partner: partner);
    if (paid <= 0) return this;
    final seat = seats[index];
    final nextPaid = paid - 1;
    final updated = partner
        ? seat.copyWith(
            partnerPaidRounds: nextPaid,
            clearPartnerPaidOn: nextPaid <= 0,
          )
        : seat.copyWith(
            paidRounds: nextPaid,
            clearPaidOn: nextPaid <= 0,
          );
    return _withoutSeat(index, updated, removedRound: paid);
  }

  PaymentCommitment markPersonCollected(
    int index, {
    bool partner = false,
    DateTime? on,
  }) {
    if (!tracksPeople || isFinished) return this;
    if (index < 0 || index >= seats.length) return this;
    final seat = seats[index];
    if (partner && !seat.isSplit) return this;
    final round = openRound;
    final share = GameyaRound(this, round).receiveOf(index, partner: partner);
    if (share <= 0 || seatCollectedThisRound(index, partner: partner)) {
      return this;
    }
    final when = _dateOnly(on ?? DateTime.now());
    final updated = partner
        ? seat.copyWith(
            partnerCollectedRounds: round,
            partnerCollectedOn: when,
          )
        : seat.copyWith(collectedRounds: round, collectedOn: when);
    return _withSeat(
      index,
      updated,
      round: round,
      partner: partner,
      receive: true,
    );
  }

  PaymentCommitment unmarkPersonCollect(int index, {bool partner = false}) {
    if (!tracksPeople) return this;
    if (index < 0 || index >= seats.length) return this;
    final collected = _collectedThrough(index, partner: partner);
    if (collected <= 0) return this;
    final seat = seats[index];
    final next = collected - 1;
    final updated = partner
        ? seat.copyWith(
            partnerCollectedRounds: next,
            clearPartnerCollectedOn: next <= 0,
          )
        : seat.copyWith(
            collectedRounds: next,
            clearCollectedOn: next <= 0,
          );
    return _withoutSeat(index, updated, removedRound: collected);
  }

  PaymentCommitment _withSeat(
    int index,
    GameyaSeat updated, {
    required int round,
    required bool partner,
    required bool receive,
  }) {
    final nextSeats = [...seats]..[index] = updated;
    final marked = copyWith(
      seats: nextSeats,
      lastPaidYm: yearMonth(DateTime.now()),
      lastMarkIndex: index,
      lastMarkPartner: partner,
      lastMarkReceive: receive,
    );
    if (!marked._roundSettled(round)) return marked;
    return marked.copyWith(paidCount: safePaid + 1);
  }

  PaymentCommitment _withoutSeat(
    int index,
    GameyaSeat updated, {
    required int removedRound,
  }) {
    final closedRound = paidCount >= removedRound;
    final nextSeats = [...seats]..[index] = updated;
    final clearUndo = lastMarkIndex == index;
    return copyWith(
      seats: nextSeats,
      paidCount: closedRound
          ? (paidCount - 1).clamp(0, safeTotal).toInt()
          : paidCount,
      lastPaidYm: '',
      lastMarkIndex: clearUndo ? -1 : lastMarkIndex,
      lastMarkPartner: clearUndo ? false : lastMarkPartner,
      lastMarkReceive: clearUndo ? false : lastMarkReceive,
    );
  }

  bool _roundSettled(int round) {
    final calc = GameyaRound(this, round);
    if (calc.slots.isEmpty) return false;
    for (final slot in calc.slots) {
      if (slot.pay > 0 &&
          _paidThrough(slot.index, partner: slot.partner) < round) {
        return false;
      }
      if (slot.receive > 0 &&
          _collectedThrough(slot.index, partner: slot.partner) < round) {
        return false;
      }
    }
    return true;
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  PaymentCommitment undoLastPerson() {
    if (lastMarkIndex < 0 || lastMarkIndex >= seats.length) return this;
    if (lastMarkReceive) {
      return unmarkPersonCollect(lastMarkIndex, partner: lastMarkPartner);
    }
    return unmarkPersonPay(lastMarkIndex, partner: lastMarkPartner);
  }

  bool paidThisMonth([DateTime? now]) =>
      lastPaidYm.isNotEmpty && lastPaidYm == yearMonth(now ?? DateTime.now());

  bool canMarkPaid([DateTime? now]) => !isFinished && !paidThisMonth(now);

  /// Next cycle that still needs a payment (1-based).
  int get nextCycle => isFinished ? safeTotal : safePaid + 1;

  bool get isMyTurnNext =>
      isGameya && !isFinished && nextCycle == myTurn.clamp(1, safeTotal);

  bool get turnAlreadyPassed =>
      isGameya && safePaid >= myTurn.clamp(1, safeTotal);

  int get cyclesUntilMyTurn {
    if (!isGameya || isFinished) return 0;
    final turn = myTurn.clamp(1, safeTotal);
    final left = turn - nextCycle;
    return left < 0 ? 0 : left;
  }

  /// 1-based turn that is receiving the pot this month. 0 when this is not a gameya.
  int activeTurn([DateTime? now]) {
    if (!isGameya) return 0;
    if (isFinished) return safeTotal;
    if (tracksPeople) return openRound.clamp(1, safeTotal).toInt();
    if (paidThisMonth(now)) return safePaid.clamp(1, safeTotal).toInt();
    return nextCycle;
  }

  bool isMyTurnNow([DateTime? now]) {
    if (!isGameya || isFinished) return false;
    return activeTurn(now) == myTurn.clamp(1, safeTotal).toInt();
  }

  String nameForTurn(int turn) {
    final index = turn - 1;
    if (index < 0 || index >= seats.length) return '';
    return seats[index].joined((first, second) => '$first · $second');
  }

  String activeTurnName([DateTime? now]) => nameForTurn(activeTurn(now));

  PaymentCommitment copyWith({
    String? id,
    CommitmentKind? kind,
    String? title,
    double? monthlyAmount,
    int? totalCount,
    int? paidCount,
    int? dueDay,
    int? myTurn,
    List<GameyaSeat>? seats,
    DateTime? startsOn,
    DateTime? endsOn,
    String? lastPaidYm,
    String? notes,
    String? payFrom,
    String? expenseCategory,
    String? receiveInto,
    String? lastExpenseId,
    String? lastIncomeId,
    int? lastMarkIndex,
    bool? lastMarkPartner,
    bool? lastMarkReceive,
  }) {
    return PaymentCommitment(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      monthlyAmount: monthlyAmount ?? this.monthlyAmount,
      totalCount: totalCount ?? this.totalCount,
      paidCount: paidCount ?? this.paidCount,
      dueDay: dueDay ?? this.dueDay,
      myTurn: myTurn ?? this.myTurn,
      seats: seats ?? this.seats,
      startsOn: startsOn ?? this.startsOn,
      endsOn: endsOn ?? this.endsOn,
      lastPaidYm: lastPaidYm ?? this.lastPaidYm,
      notes: notes ?? this.notes,
      payFrom: payFrom ?? this.payFrom,
      expenseCategory: expenseCategory ?? this.expenseCategory,
      receiveInto: receiveInto ?? this.receiveInto,
      lastExpenseId: lastExpenseId ?? this.lastExpenseId,
      lastIncomeId: lastIncomeId ?? this.lastIncomeId,
      lastMarkIndex: lastMarkIndex ?? this.lastMarkIndex,
      lastMarkPartner: lastMarkPartner ?? this.lastMarkPartner,
      lastMarkReceive: lastMarkReceive ?? this.lastMarkReceive,
    );
  }

  PaymentCommitment recordPayment({
    required String expenseId,
    String incomeId = '',
    String? payFrom,
    String? expenseCategory,
    String? receiveInto,
    DateTime? now,
  }) {
    if (!canMarkPaid(now)) return this;
    return copyWith(
      paidCount: safePaid + 1,
      lastPaidYm: yearMonth(now ?? DateTime.now()),
      lastExpenseId: expenseId,
      lastIncomeId: incomeId,
      payFrom: payFrom,
      expenseCategory: expenseCategory,
      receiveInto: receiveInto,
    );
  }

  PaymentCommitment undoLastPayment() {
    if (!paidThisMonth() || safePaid <= 0) return this;
    return copyWith(
      paidCount: safePaid - 1,
      lastPaidYm: '',
      lastExpenseId: '',
      lastIncomeId: '',
    );
  }

  @override
  List<Object?> get props => [
        id,
        kind,
        title,
        monthlyAmount,
        totalCount,
        paidCount,
        dueDay,
        myTurn,
        seats,
        startsOn,
        endsOn,
        lastPaidYm,
        notes,
        payFrom,
        expenseCategory,
        receiveInto,
        lastExpenseId,
        lastIncomeId,
        lastMarkIndex,
        lastMarkPartner,
        lastMarkReceive,
      ];
}

/// One person on one turn, for a single collection month.
class GameyaSlot {
  final int index;
  final bool partner;
  final String name;
  final double pay;
  final double receive;

  const GameyaSlot({
    required this.index,
    required this.partner,
    required this.name,
    required this.pay,
    required this.receive,
  });
}

/// Who pays and who receives when [round] (1-based) is collected.
///
/// A receiver does not pay any of their shares that month. When the turn is
/// shared, each receiver still pays one split share so the pot matches a
/// single payout, then that pot is divided between them.
class GameyaRound {
  GameyaRound(this.item, this.round);

  final PaymentCommitment item;
  final int round;

  static String norm(String name) =>
      name.trim().replaceAll(RegExp(r'\s+'), ' ');

  static bool sameName(String a, String b) => norm(a) == norm(b);

  List<GameyaSlot> get slots {
    final seats = item.seats;
    if (round < 1 || round > seats.length || item.monthlyAmount <= 0) {
      return const [];
    }
    final receivers = _names(seats[round - 1]);
    if (receivers.isEmpty) return const [];
    final shared = receivers.length > 1;
    final draft = <GameyaSlot>[];
    for (var i = 0; i < seats.length; i++) {
      final seat = seats[i];
      final share = seat.isSplit ? 0.5 : 1.0;
      draft.add(
        _draft(
          index: i,
          partner: false,
          name: seat.name,
          share: share,
          receivers: receivers,
          shared: shared,
          receivingSeat: i == round - 1,
        ),
      );
      if (seat.isSplit) {
        draft.add(
          _draft(
            index: i,
            partner: true,
            name: seat.partnerName ?? '',
            share: share,
            receivers: receivers,
            shared: shared,
            receivingSeat: i == round - 1,
          ),
        );
      }
    }
    final pot = draft.fold<double>(0, (sum, slot) => sum + slot.pay);
    final each = pot / receivers.length;
    return [
      for (final slot in draft)
        GameyaSlot(
          index: slot.index,
          partner: slot.partner,
          name: slot.name,
          pay: slot.pay,
          receive: slot.index == round - 1 ? each : 0,
        ),
    ];
  }

  double payOf(int index, {required bool partner}) {
    for (final slot in slots) {
      if (slot.index == index && slot.partner == partner) return slot.pay;
    }
    return 0;
  }

  double receiveOf(int index, {required bool partner}) {
    for (final slot in slots) {
      if (slot.index == index && slot.partner == partner) return slot.receive;
    }
    return 0;
  }

  int get payersDue => slots.where((slot) => slot.pay > 0).length;

  int paidCountFor(PaymentCommitment source) {
    var paid = 0;
    for (final slot in slots) {
      if (slot.pay <= 0) continue;
      if (source.seatPaidThisRound(slot.index, partner: slot.partner) ||
          _paid(source, slot) >= round) {
        paid++;
      }
    }
    return paid;
  }

  int _paid(PaymentCommitment source, GameyaSlot slot) {
    if (slot.index < 0 || slot.index >= source.seats.length) return 0;
    final seat = source.seats[slot.index];
    return slot.partner ? seat.partnerPaidRounds : seat.paidRounds;
  }

  List<String> _names(GameyaSeat seat) {
    final names = <String>[];
    final primary = norm(seat.name);
    if (primary.isNotEmpty) names.add(primary);
    if (seat.isSplit) {
      final partner = norm(seat.partnerName ?? '');
      if (partner.isNotEmpty && !names.contains(partner)) names.add(partner);
    }
    return names;
  }

  GameyaSlot _draft({
    required int index,
    required bool partner,
    required String name,
    required double share,
    required List<String> receivers,
    required bool shared,
    required bool receivingSeat,
  }) {
    final key = norm(name);
    final isReceiver = key.isNotEmpty && receivers.contains(key);
    var pay = 0.0;
    if (isReceiver) {
      if (receivingSeat && shared) {
        pay = item.monthlyAmount / receivers.length;
      }
    } else if (key.isNotEmpty) {
      pay = item.monthlyAmount * share;
    }
    return GameyaSlot(
      index: index,
      partner: partner,
      name: name,
      pay: pay,
      receive: 0,
    );
  }
}
