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

class ActiveRide {
  ActiveRide(this.storage, this.refresh, this.reset);
  final GetStorage storage;
  final void Function() refresh, reset;
  IRideLocalDataSource get local => Get.find<IRideLocalDataSource>();
  int? get user => storage.read('user')?['id'] as int?;
  bool busy = false;
  static const methods = ['CARD', 'CASH', 'PIX', 'VOUCHER'];
  Map<String, dynamic> state(String key) =>
      Map<String, dynamic>.from(storage.read(key) ?? {});

  Future<Map<String, dynamic>> handle(Map args, {RecentOffer? offer}) async {
    if (busy) return {'error': 'Aguarde a operação anterior.'};
    busy = true;
    try {
      final owner = user;
      if (owner == null) return {};
      final key = 'active_ride_$owner';
      final data = state(key);
      final action = args['action'];
      if (offer != null && data.isEmpty) {
        final r = await local.getPendingRideById(offer.id);
        if (r == null ||
            r.status != 'PENDING' ||
            r.appName != offer.platform ||
            r.grossValueCents != offer.valueCents ||
            user != owner) {
          return {};
        }
        data.addAll({
          'id': offer.id,
          'photo': offer.fromPhotos,
          'acceptedAt': DateTime.now().toIso8601String(),
        });
        await storage.write(key, data);
      }
      final id = data['id'] as int?;
      if (id == null) return {};
      if (args['id'] != null && args['id'] != id) {
        return {'error': 'A corrida mudou.'};
      }
      var ride = await local.getPendingRideById(id);
      if (ride == null) {
        await storage.remove(key);
        reset();
        return {};
      }
      final photo = data['photo'] == true;
      if (!photo && ride.status == 'PENDING') {
        ride = await update(ride, 'ACCEPTED');
      }
      var phase = photo ? (data['phase'] ?? 'ACCEPTED') as String : ride.status;
      // Going to the pickup is not the start of the passenger's trip.
      if (action == 'pickup' && phase == 'ACCEPTED') {
        data['pickupStarted'] = true;
        await storage.write(key, data);
      }
      if (action == 'start' && phase == 'ACCEPTED' ||
          action == 'end' && (phase == 'IN_PROGRESS' || phase == 'ACCEPTED')) {
        phase = action == 'start' ? 'IN_PROGRESS' : 'AWAITING_PAYMENT';
        data['phase'] = phase;
        data[action == 'start' ? 'startedAt' : 'endedAt'] = DateTime.now()
            .toIso8601String();
        await storage.write(key, data);
        if (!photo) ride = await update(ride, phase);
      }
      if (action == 'dismiss' && data['payment'] == null) {
        if (!photo) await update(ride, 'PENDING');
        await storage.remove(key);
        reset();
        return {};
      }
      if (action == 'confirm') {
        if (phase != 'AWAITING_PAYMENT') throw StateError('phase');
        if (!photo) {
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
        }
        await storage.remove(key);
        reset();
        refresh();
        return {
          'message': photo
              ? 'Simulação encerrada. Sem lançamento.'
              : 'Corrida finalizada e entrada registrada.',
        };
      }
      final result = <String, dynamic>{
        'id': id,
        'platform': ride.appName,
        'photo': photo,
        'phase': phase,
        'pickupStarted': phase == 'ACCEPTED' && data['pickupStarted'] == true,
        'origin': ride.origin,
        'destination': ride.destination,
        'km': ride.totalKm,
        'minutes': ride.durationMinutes,
        'amount': ride.grossValueCents,
        'payment': data['payment'],
        'posted': data['posted'] == true,
      };
      if (action == 'options' && !photo && data['payment'] == null) {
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
    } catch (_) {
      return {
        'error':
            'Não foi possível concluir. Confira a conexão e tente novamente.',
      };
    } finally {
      busy = false;
    }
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
    final payment = Map<String, dynamic>.from(data['payment'] ?? args);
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
    final date = DateTime.parse(data['endedAt']);
    final description = 'Corrida ${ride.appName} #${-ride.id}';
    // A timeout can happen after the server commits. Reconcile before retrying.
    if (data['posted'] != true) {
      final entries = (await repo.getTransactions(
        referenceMonth: date.toUtc(),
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
      } else {
        if (user != owner) throw StateError('user');
        data['payment'] = payment;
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
  }
}
