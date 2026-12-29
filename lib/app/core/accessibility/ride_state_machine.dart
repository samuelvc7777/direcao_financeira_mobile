enum RideOperationalStatus {
  pending,
  accepted,
  enRouteToPickup,
  inProgress,
  awaitingPayment,
  finished,
  next,
  canceled,
  expired,
  declined,
}

enum RideFinancialStatus { none, reserved, posted, settled, failed }

enum RideDisplayStatus { visible, collapsed, hidden }

class RideStateMachine {
  static const Map<RideOperationalStatus, Set<RideOperationalStatus>>
  _transitions = {
    RideOperationalStatus.pending: {
      RideOperationalStatus.accepted,
      RideOperationalStatus.next,
      RideOperationalStatus.canceled,
      RideOperationalStatus.expired,
      RideOperationalStatus.declined,
    },
    RideOperationalStatus.next: {
      RideOperationalStatus.accepted,
      RideOperationalStatus.pending,
      RideOperationalStatus.canceled,
    },
    RideOperationalStatus.accepted: {
      RideOperationalStatus.enRouteToPickup,
      RideOperationalStatus.inProgress,
      RideOperationalStatus.awaitingPayment,
      RideOperationalStatus.pending,
      RideOperationalStatus.canceled,
    },
    RideOperationalStatus.enRouteToPickup: {
      RideOperationalStatus.inProgress,
      RideOperationalStatus.awaitingPayment,
      RideOperationalStatus.pending,
      RideOperationalStatus.canceled,
    },
    RideOperationalStatus.inProgress: {
      RideOperationalStatus.awaitingPayment,
      RideOperationalStatus.canceled,
    },
    RideOperationalStatus.awaitingPayment: {
      RideOperationalStatus.finished,
      RideOperationalStatus.canceled,
    },
    RideOperationalStatus.finished: {},
    RideOperationalStatus.canceled: {},
    RideOperationalStatus.expired: {},
    RideOperationalStatus.declined: {},
  };

  static bool canTransition(
    RideOperationalStatus from,
    RideOperationalStatus to,
  ) {
    if (from == to) return true;
    return _transitions[from]?.contains(to) ?? false;
  }

  static void assertTransition(
    RideOperationalStatus from,
    RideOperationalStatus to,
  ) {
    if (!canTransition(from, to)) {
      throw StateError('Transição inválida de $from para $to.');
    }
  }

  static RideOperationalStatus fromStoredStatus(
    String? raw, {
    bool pickupStarted = false,
  }) {
    switch ((raw ?? '').trim().toUpperCase()) {
      case 'ACCEPTED':
        return pickupStarted
            ? RideOperationalStatus.enRouteToPickup
            : RideOperationalStatus.accepted;
      case 'IN_PROGRESS':
        return RideOperationalStatus.inProgress;
      case 'AWAITING_PAYMENT':
        return RideOperationalStatus.awaitingPayment;
      case 'FINISHED':
        return RideOperationalStatus.finished;
      case 'CANCELED':
      case 'CANCELLED':
        return RideOperationalStatus.canceled;
      case 'NEXT':
        return RideOperationalStatus.next;
      case 'EXPIRED':
        return RideOperationalStatus.expired;
      case 'DECLINED':
        return RideOperationalStatus.declined;
      case 'PENDING':
      default:
        return RideOperationalStatus.pending;
    }
  }

  static String toLocalStorageStatus(RideOperationalStatus status) {
    switch (status) {
      case RideOperationalStatus.pending:
      case RideOperationalStatus.next:
      case RideOperationalStatus.expired:
      case RideOperationalStatus.declined:
        return 'PENDING';
      case RideOperationalStatus.accepted:
      case RideOperationalStatus.enRouteToPickup:
        return 'ACCEPTED';
      case RideOperationalStatus.inProgress:
        return 'IN_PROGRESS';
      case RideOperationalStatus.awaitingPayment:
        return 'AWAITING_PAYMENT';
      case RideOperationalStatus.finished:
        return 'FINISHED';
      case RideOperationalStatus.canceled:
        return 'CANCELED';
    }
  }

  /// Strictly emits only backend/Supabase-compatible status strings.
  static String toBackendStatus(RideOperationalStatus status) {
    switch (status) {
      case RideOperationalStatus.finished:
        return 'FINISHED';
      case RideOperationalStatus.canceled:
        return 'CANCELED';
      case RideOperationalStatus.pending:
      case RideOperationalStatus.next:
      case RideOperationalStatus.accepted:
      case RideOperationalStatus.enRouteToPickup:
      case RideOperationalStatus.inProgress:
      case RideOperationalStatus.awaitingPayment:
      case RideOperationalStatus.expired:
      case RideOperationalStatus.declined:
        return 'PENDING';
    }
  }
}
