import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../../data/datasources/ride_local_datasource.dart';
import '../../data/models/ride_model.dart';
import '../../domain/entities/category_entity.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/repositories/i_bank_account_repository.dart';
import '../../domain/repositories/i_category_repository.dart';
import '../../domain/repositories/i_transaction_repository.dart';
import '../../domain/usecases/ride_status_use_cases.dart';
import 'recent_offer_cache.dart';
import 'ride_state_machine.dart';

/// Manages the active real ride, an optional confirmed next ride in sequence,
/// an isolated Google Fotos simulation ride, and persistent financial idempotency.
class ActiveRideManager {
  ActiveRideManager(this.storage, this.refresh, this.reset);

  final GetStorage storage;
  final void Function() refresh, reset;
  IRideLocalDataSource get local => Get.find<IRideLocalDataSource>();
  int? get user => storage.read('user')?['id'] as int?;
  bool _busyReal = false;
  bool _busySim = false;
  bool get busy => _busyReal;

  static const methods = ['CARD', 'CASH', 'PIX', 'VOUCHER'];

  String _activeKey(int owner) => 'active_ride_$owner';
  String _nextKey(int owner) => 'next_ride_$owner';
  String _simKey(int owner) => 'simulation_ride_$owner';
  String _ledgerKey(int owner) => 'ride_financial_ledger_$owner';

  Map<String, dynamic> state(String key) =>
      Map<String, dynamic>.from(storage.read(key) ?? {});

  Future<Map<String, dynamic>> handle(Map args, {RecentOffer? offer}) async {
    final isPhotoCall = offer?.fromPhotos == true || args['photo'] == true;
    if (isPhotoCall) {
      return _handleSimulation(args, offer: offer);
    }
    if (_busyReal) return {'error': 'Aguarde a operação anterior.'};
    _busyReal = true;
    try {
      final owner = user;
      if (owner == null) return {};
      final key = _activeKey(owner);
      final nextKey = _nextKey(owner);
      final data = state(key);
      final nextData = state(nextKey);
      final action = args['action'];

      // Handle accepting a new offer: never replace an active real ride.
      if (offer != null && (action == 'accept' || action == 'confirmManualMatch')) {
        final r = await local.getPendingRideById(offer.id);
        if (r == null ||
            r.status != 'PENDING' ||
            r.appName != offer.platform ||
            r.grossValueCents != offer.valueCents ||
            user != owner) {
          return {};
        }
        if (data.isEmpty) {
          data.addAll({
            'id': offer.id,
            'photo': false,
            'acceptedAt': DateTime.now().toIso8601String(),
          });
          await storage.write(key, data);
        } else if (data['id'] != offer.id) {
          if (nextData.isEmpty) {
            final savedNext = {
              'id': offer.id,
              'photo': false,
              'acceptedAt': DateTime.now().toIso8601String(),
            };
            await storage.write(nextKey, savedNext);
            await update(r, 'ACCEPTED');
          } else if (nextData['id'] != offer.id) {
            return {'error': 'Já existe uma próxima corrida aguardando início.'};
          }
        }
      }

      if (action == 'cancelNext') {
        final nextId = nextData['id'] as int?;
        if (nextId != null && (args['id'] == null || args['id'] == nextId)) {
          final nextRide = await local.getPendingRideById(nextId);
          if (nextRide != null && nextRide.status != 'FINISHED') {
            await update(nextRide, 'PENDING');
          }
          await storage.remove(nextKey);
        }
        return await _buildRestorePayload(owner, key, nextKey, action);
      }

      if (action == 'nextDetails') {
        final nextPayload = await _buildNextRidePayload(owner, nextKey);
        final payload = await _buildRestorePayload(owner, key, nextKey, action);
        if (nextPayload != null) payload['nextRideDetails'] = nextPayload;
        return payload;
      }

      final id = data['id'] as int?;
      if (id == null) {
        // Legacy fallback: if a real ride was never set but a simulation exists, expose it on restore.
        final simData = state(_simKey(owner));
        if (action == 'restore' && simData.isNotEmpty) {
          return await _buildSimulationPayload(simData);
        }
        if (simData.isNotEmpty && args['id'] == simData['id']) {
          return await _handleSimulation(args);
        }
        return {};
      }
      if (args['id'] != null && args['id'] != id) {
        return {'error': 'A corrida mudou.'};
      }

      var ride = await local.getPendingRideById(id);
      if (ride == null) {
        // If active ride disappeared from local store, promote next ride safely if present.
        await storage.remove(key);
        final promoted = await _promoteNextIfPresent(owner, key, nextKey);
        if (promoted != null) return promoted;
        reset();
        return {};
      }

      // Backward compatibility if a pre-171 build stored a photo simulation inside active_ride_$owner.
      final photo = data['photo'] == true;
      if (photo) {
        return await _handleSimulation(args, legacyKey: key);
      }

      if (ride.status == 'PENDING') {
        ride = await update(ride, 'ACCEPTED');
      }
      var phase = ride.status;
      final currentOp = RideStateMachine.fromStoredStatus(
        phase,
        pickupStarted: data['pickupStarted'] == true,
      );

      if (action == 'pickup' &&
          phase == 'ACCEPTED' &&
          RideStateMachine.canTransition(
            currentOp,
            RideOperationalStatus.enRouteToPickup,
          )) {
        data['pickupStarted'] = true;
        await storage.write(key, data);
      }
      if (action == 'start' &&
          phase == 'ACCEPTED' &&
          RideStateMachine.canTransition(
            currentOp,
            RideOperationalStatus.inProgress,
          )) {
        phase = 'IN_PROGRESS';
        data['phase'] = phase;
        data['pickupStarted'] = false;
        data['startedAt'] = DateTime.now().toIso8601String();
        await storage.write(key, data);
        ride = await update(ride, phase);
      }
      if (action == 'end' &&
          (phase == 'IN_PROGRESS' || phase == 'ACCEPTED') &&
          RideStateMachine.canTransition(
            currentOp,
            RideOperationalStatus.awaitingPayment,
          )) {
        phase = 'AWAITING_PAYMENT';
        data['phase'] = phase;
        data['endedAt'] = DateTime.now().toIso8601String();
        await storage.write(key, data);
        ride = await update(ride, phase);
      }
      if (action == 'dismiss' && data['payment'] == null) {
        await update(ride, 'PENDING');
        await storage.remove(key);
        final promoted = await _promoteNextIfPresent(owner, key, nextKey);
        if (promoted != null) return promoted;
        reset();
        return {};
      }
      if (action == 'confirm') {
        if (phase != 'AWAITING_PAYMENT') throw StateError('phase');
        try {
          await settle(owner, key, data, ride, args);
        } catch (_) {
          if (data['posted'] == true) {
            return {
              'error':
                  'Entrada registrada. Tente concluir a corrida novamente.',
              'payment': data['payment'],
              'posted': true,
            };
          }
          if (data['payment'] != null) {
            return {
              'error':
                  'Pagamento sem confirmação. Confira a conexão e tente novamente.',
              'payment': data['payment'],
            };
          }
          rethrow;
        }
        await storage.remove(key);
        refresh();
        final promoted = await _promoteNextIfPresent(owner, key, nextKey);
        if (promoted != null) {
          promoted['message'] =
              'Corrida finalizada e entrada registrada. Próxima corrida carregada.';
          return promoted;
        }
        reset();
        return {'message': 'Corrida finalizada e entrada registrada.'};
      }

      return await _buildRidePayload(owner, ride, data, nextKey, action);
    } catch (_) {
      return {
        'error':
            'Não foi possível concluir. Confira a conexão e tente novamente.',
      };
    } finally {
      _busyReal = false;
    }
  }

  Future<Map<String, dynamic>> _handleSimulation(
    Map args, {
    RecentOffer? offer,
    String? legacyKey,
  }) async {
    if (_busySim) return {'error': 'Aguarde a simulação anterior.'};
    _busySim = true;
    try {
      final owner = user;
      if (owner == null) return {};
      final key = legacyKey ?? _simKey(owner);
      final data = state(key);
      final action = args['action'];

      if (offer != null && data.isEmpty) {
        final r = await local.getPendingRideById(offer.id);
        if (r == null ||
            r.appName != offer.platform ||
            r.grossValueCents != offer.valueCents ||
            user != owner) {
          return {};
        }
        data.addAll({
          'id': offer.id,
          'photo': true,
          'phase': 'ACCEPTED',
          'pickupStarted': false,
          'acceptedAt': DateTime.now().toIso8601String(),
        });
        await storage.write(key, data);
      }
      final id = data['id'] as int?;
      if (id == null) return {};
      if (args['id'] != null && args['id'] != id) {
        return {'error': 'A simulação mudou.'};
      }
      final ride = await local.getPendingRideById(id);
      if (ride == null) {
        await storage.remove(key);
        return {};
      }
      var phase = (data['phase'] ?? 'ACCEPTED') as String;
      if (action == 'pickup' && phase == 'ACCEPTED') {
        data['pickupStarted'] = true;
        await storage.write(key, data);
      }
      if (action == 'start' && phase == 'ACCEPTED') {
        phase = 'IN_PROGRESS';
        data['phase'] = phase;
        data['pickupStarted'] = false;
        data['startedAt'] = DateTime.now().toIso8601String();
        await storage.write(key, data);
      }
      if (action == 'end' && (phase == 'IN_PROGRESS' || phase == 'ACCEPTED')) {
        phase = 'AWAITING_PAYMENT';
        data['phase'] = phase;
        data['endedAt'] = DateTime.now().toIso8601String();
        await storage.write(key, data);
      }
      if (action == 'dismiss') {
        await storage.remove(key);
        return {};
      }
      if (action == 'confirm') {
        await storage.remove(key);
        return {'message': 'Simulação encerrada. Sem lançamento.'};
      }
      return await _buildSimulationPayload(data, ride: ride);
    } finally {
      _busySim = false;
    }
  }

  Future<Map<String, dynamic>> _buildSimulationPayload(
    Map<String, dynamic> data, {
    RideModel? ride,
  }) async {
    final id = data['id'] as int?;
    final loaded = ride ?? (id == null ? null : await local.getPendingRideById(id));
    if (loaded == null) return {};
    final phase = (data['phase'] ?? 'ACCEPTED') as String;
    return {
      'id': loaded.id,
      'platform': loaded.appName,
      'photo': true,
      'phase': phase,
      'pickupStarted': phase == 'ACCEPTED' && data['pickupStarted'] == true,
      'origin': loaded.origin,
      'destination': loaded.destination,
      'km': loaded.totalKm,
      'minutes': loaded.durationMinutes,
      'amount': loaded.grossValueCents,
      'payment': null,
      'posted': false,
    };
  }

  Future<Map<String, dynamic>?> _promoteNextIfPresent(
    int owner,
    String activeKey,
    String nextKey,
  ) async {
    final nextData = state(nextKey);
    final nextId = nextData['id'] as int?;
    if (nextId == null) return null;
    final nextRide = await local.getPendingRideById(nextId);
    await storage.remove(nextKey);
    if (nextRide == null) return null;
    final promotedData = <String, dynamic>{
      'id': nextId,
      'photo': false,
      'phase': 'ACCEPTED',
      'pickupStarted': false,
      'acceptedAt': nextData['acceptedAt'] ?? DateTime.now().toIso8601String(),
      'promotedAt': DateTime.now().toIso8601String(),
    };
    await storage.write(activeKey, promotedData);
    final updated = await update(nextRide, 'ACCEPTED');
    return _buildRidePayload(owner, updated, promotedData, nextKey, 'restore');
  }

  Future<Map<String, dynamic>> _buildRestorePayload(
    int owner,
    String key,
    String nextKey,
    Object? action,
  ) async {
    final data = state(key);
    final id = data['id'] as int?;
    if (id == null) return {};
    final ride = await local.getPendingRideById(id);
    if (ride == null) return {};
    return _buildRidePayload(owner, ride, data, nextKey, action);
  }

  Future<Map<String, dynamic>?> _buildNextRidePayload(
    int owner,
    String nextKey,
  ) async {
    final nextData = state(nextKey);
    final nextId = nextData['id'] as int?;
    if (nextId == null) return null;
    final ride = await local.getPendingRideById(nextId);
    if (ride == null) {
      await storage.remove(nextKey);
      return null;
    }
    return {
      'id': nextId,
      'platform': ride.appName,
      'phase': 'ACCEPTED',
      'origin': ride.origin,
      'destination': ride.destination,
      'km': ride.totalKm,
      'minutes': ride.durationMinutes,
      'amount': ride.grossValueCents,
      'acceptedAt': nextData['acceptedAt'],
    };
  }

  Future<Map<String, dynamic>> _buildRidePayload(
    int owner,
    RideModel ride,
    Map<String, dynamic> data,
    String nextKey,
    Object? action,
  ) async {
    final phase = ride.status;
    final nextRide = await _buildNextRidePayload(owner, nextKey);
    final result = <String, dynamic>{
      'id': ride.id,
      'platform': ride.appName,
      'photo': false,
      'phase': phase,
      'pickupStarted': phase == 'ACCEPTED' && data['pickupStarted'] == true,
      'origin': ride.origin,
      'destination': ride.destination,
      'km': ride.totalKm,
      'minutes': ride.durationMinutes,
      'amount': ride.grossValueCents,
      'payment': data['payment'],
      'posted': data['posted'] == true,
      'nextRide': ?nextRide,
    };
    if (action == 'options' && data['payment'] == null) {
      final accounts =
          (await Get.find<IBankAccountRepository>().getBankAccounts())
              .getOrElse(() => throw StateError('accounts'));
      final categories =
          (await Get.find<ICategoryRepository>().getCategories()).getOrElse(
            () => throw StateError('categories'),
          );
      result['accounts'] = {
        for (final a in accounts.where((a) => a.isActive))
          a.id.toString(): a.name,
      };
      result['categories'] = {
        for (final c in categories.where(
          (c) =>
              c.isActive &&
              c.type == CategoryType.income &&
              c.userId == owner,
        ))
          c.id.toString(): c.name,
      };
      result['defaults'] = state('ride_payment_$owner');
    }
    return user == owner ? result : {};
  }

  Future<RideModel> update(RideModel r, String phase, {int? amount}) async {
    final json = r.toJson(createdAt: r.createdAt)..['status'] = phase;
    if (amount != null) {
      json['grossValueCents'] = amount;
      if (r.totalKm > 0) json['gainPerKmCents'] = (amount / r.totalKm).round();
      if (r.totalTimeSeconds > 0) {
        json['gainPerHourCents'] = (amount * 3600 / r.totalTimeSeconds).round();
      }
    }
    final model = RideModel.fromJson(json);
    await local.updatePendingRide(model);
    refresh();
    return model;
  }

  Future<void> settle(
    int owner,
    String key,
    Map data,
    RideModel ride,
    Map args,
  ) async {
    final ledgerKey = _ledgerKey(owner);
    final ledgerMap = state(ledgerKey);
    final rideKey = ride.id.toString();
    final existingRecord = ledgerMap[rideKey] is Map
        ? Map<String, dynamic>.from(ledgerMap[rideKey] as Map)
        : <String, dynamic>{};

    final payment = Map<String, dynamic>.from(
      data['payment'] ?? existingRecord['payment'] ?? args,
    );
    final method = payment['method'] as String;
    final amount = payment['amount'] as int;
    final account = payment['account'] as int;
    final category = payment['category'] as int;
    if (!methods.contains(method) ||
        amount <= 0 ||
        account <= 0 ||
        category <= 0 ||
        user != owner) {
      throw StateError('invalid');
    }

    final repo = Get.find<ITransactionRepository>();
    final date = DateTime.parse(
      (data['endedAt'] ?? existingRecord['endedAt']) as String,
    );
    final description = 'Corrida ${ride.appName} #${-ride.id}';
    final alreadyPosted =
        data['posted'] == true ||
        existingRecord['status'] == 'POSTED' ||
        existingRecord['status'] == 'FINISHED';

    // Persistent idempotency ledger + reconciliation across both local and UTC months.
    if (!alreadyPosted) {
      final monthsToCheck = <DateTime>{
        DateTime(date.year, date.month),
        DateTime(date.toUtc().year, date.toUtc().month),
      };
      TransactionEntity? matchedPrevious;
      for (final refMonth in monthsToCheck) {
        final entries = (await repo.getTransactions(
          referenceMonth: refMonth,
        )).getOrElse(() => throw StateError('lookup'));
        final previous = entries.where((t) => t.description == description);
        if (previous.isNotEmpty) {
          final t = previous.single;
          if (t.type != TransactionType.income ||
              t.status != TransactionStatus.cleared ||
              t.amountCents != amount ||
              t.bankAccountId != account ||
              t.categoryId != category) {
            throw StateError('conflict');
          }
          matchedPrevious = t;
          break;
        }
      }

      if (matchedPrevious == null) {
        if (user != owner) throw StateError('user');
        data['payment'] = payment;
        ledgerMap[rideKey] = {
          'status': 'RESERVED',
          'payment': payment,
          'endedAt': date.toIso8601String(),
          'description': description,
        };
        await storage.write(ledgerKey, ledgerMap);
        await storage.write(key, data);

        final posted = await repo.createTransaction(
          type: TransactionType.income,
          assetType: AssetType.bankAccount,
          amountCents: amount,
          categoryId: category,
          description: description,
          transactionDate: date,
          bankAccountId: account,
        );
        if (posted.isLeft()) throw StateError('income');
      }

      data['payment'] = payment;
      data['posted'] = true;
      ledgerMap[rideKey] = {
        'status': 'POSTED',
        'payment': payment,
        'endedAt': date.toIso8601String(),
        'description': description,
      };
      await storage.write(ledgerKey, ledgerMap);
      await storage.write(key, data);
    } else {
      data['payment'] = payment;
      data['posted'] = true;
      await storage.write(key, data);
    }

    if (user != owner) throw StateError('user');
    await update(ride, 'AWAITING_PAYMENT', amount: amount);
    final prefs = state('ride_payment_$owner')
      ..[method] = {'account': account, 'category': category};
    await storage.write('ride_payment_$owner', prefs);
    final finished = await Get.find<FinishRideUseCase>()(
      rideId: ride.id,
      paymentMethod: method,
    );
    if (finished.isLeft()) throw StateError('finish');

    ledgerMap[rideKey] = {
      'status': 'FINISHED',
      'payment': payment,
      'endedAt': date.toIso8601String(),
      'description': description,
    };
    await storage.write(ledgerKey, ledgerMap);
  }
}

/// Backward-compatible alias keeping existing callers/tests intact.
class ActiveRide extends ActiveRideManager {
  ActiveRide(super.storage, super.refresh, super.reset);
}
