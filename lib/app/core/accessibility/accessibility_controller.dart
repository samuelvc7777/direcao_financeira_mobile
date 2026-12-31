import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../config/app_environment.dart';
import '../../data/datasources/ride_local_datasource.dart';
import '../../data/models/ride_model.dart';
import '../../domain/entities/detected_ride_draft_entity.dart';
import '../../domain/entities/costs_gains_settings_entity.dart';
import '../../domain/services/resolved_google_api_key_service.dart';
import '../../domain/usecases/create_detected_ride_usecase.dart';
import '../../domain/usecases/costs_gains_settings_use_cases.dart';
import '../../presentation/modules/journey/journey_controller.dart';
import 'accessibility_service.dart';
import 'active_ride.dart';
import 'offer_deduplicator.dart';
import 'offer_models.dart';
import 'pickup_tracker.dart';
import 'recent_offer_cache.dart';

class AccessibilityController extends GetxController
    with WidgetsBindingObserver
    implements AccessibilityService {
  AccessibilityController({required this.storage});

  static const _platform = MethodChannel(
    'com.direcao_financeira/accessibility',
  );
  static const _trafficLightActiveKey = 'traffic_light_active';
  static const _journeyActiveShiftKey = 'journey_local_active_shift';

  final GetStorage storage;
  final _offers = RecentOfferCache();
  final _deduplicator = OfferDeduplicator(window: const Duration(seconds: 15));
  final Set<String> _inFlightOfferKeys = {};
  final Map<String, int> _rideIdByLocalOfferId = {};
  static const _maxTrackedLocalOfferIds = 64;
  late final _pickup = PickupTracker(
    _offers,
    isPending: (offer) async {
      final ride = await Get.find<IRideLocalDataSource>().getPendingRideById(
        offer.id,
      );
      return ride != null &&
          ride.status == 'PENDING' &&
          canonicalOfferPlatform(ride.appName) ==
              canonicalOfferPlatform(offer.platform) &&
          ride.grossValueCents == offer.valueCents &&
          (offer.origin == null || ride.origin == offer.origin) &&
          (offer.destination == null || ride.destination == offer.destination);
    },
  );

  late final _activeRide = ActiveRideManager(
    storage,
    _refreshJourneyRides,
    _pickup.reset,
  );

  Future<void> _restoreRide() async {
    if (!Get.isRegistered<IRideLocalDataSource>()) return;
    try {
      final state = await _activeRide.handle({'action': 'restore'});
      unawaited(_reportRuntimeDiagnostics(state));
      if (!state.containsKey('error')) {
        await _platform.invokeMethod('showActiveRide', state);
      }
    } on PlatformException catch (_) {
    } on MissingPluginException catch (_) {}
  }

  Future<void> _reportRuntimeDiagnostics(Map<String, dynamic> state) async {
    try {
      final active = state['id'] == null
          ? 'Nenhuma'
          : '${state['platform']} · ${state['phase']}${state['photo'] == true ? ' (Teste)' : ''}';
      final nextRaw = state['nextRide'];
      final next = nextRaw is Map
          ? '${nextRaw['platform']} · Aguardando início'
          : 'Nenhuma';
      await _platform.invokeMethod('updateRuntimeDiagnostics', {
        'active_ride': active,
        'next_ride': next,
        'simultaneous_count': _offers.totalLiveCount,
      });
    } on PlatformException catch (_) {
    } on MissingPluginException catch (_) {}
  }

  Future<void> _removeOfferCard(RecentOffer offer) async {
    try {
      await _platform.invokeMethod('removeOfferCard', {
        if (offer.localOfferId != null) 'local_offer_id': offer.localOfferId,
        'platform': offer.platform,
        'amount': offer.valueCents,
        'origin': offer.origin,
        'destination': offer.destination,
        'photo': offer.fromPhotos,
      });
    } on PlatformException catch (_) {
    } on MissingPluginException catch (_) {}
  }

  bool get canResetPickupDetection =>
      _pickup.active != null ||
      RecentOfferCache.supportedPlatforms.any(
        (p) => _offers.recent(p).isNotEmpty,
      );
  void resetPickupDetection() {
    _pickup.reset();
    _deduplicator.clear();
    _inFlightOfferKeys.clear();
    _rideIdByLocalOfferId.clear();
    unawaited(_clearPhotoTest());
  }

  Future<void> clearDiagnostics() async {
    try {
      await _platform.invokeMethod('clearDiagnostics');
    } on PlatformException catch (_) {
    } on MissingPluginException catch (_) {}
  }

  Future<void> _clearPhotoTest() async {
    final state = await _activeRide.handle({'action': 'restore', 'photo': true});
    if (state['photo'] == true) {
      await _activeRide.handle({
        'action': 'dismiss',
        'id': state['id'],
        'photo': true,
      });
      await _restoreRide();
    }
  }

  final lastRaceData = <String, dynamic>{}.obs;
  @override
  final isServiceEnabled = false.obs;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _initChannel();
    checkServiceStatus();
    syncSettingsWithNative();
    syncRuntimeStateWithNative();
    unawaited(_consumePendingDetectedRides());
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _pickup.reset();
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      refreshServiceStatus();
      unawaited(_restoreRide());
      unawaited(_consumePendingDetectedRides());
    }
  }

  void _initChannel() {
    _platform.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'onRaceDetected':
          return _handleRaceDetected(call.arguments);
        case 'rideAction':
          if (isClosed) return null;
          final args = Map<String, dynamic>.from(call.arguments as Map);
          if (args['action'] == 'confirmManualMatch' && args['id'] is int) {
            final chosenId = args['id'] as int;
            final photo = args['photo'] == true;
            RecentOffer? matchedOffer;
            for (final p in RecentOfferCache.supportedPlatforms) {
              for (final o in _offers.recentBySource(p, fromPhotos: photo)) {
                if (o.id == chosenId) {
                  matchedOffer = o;
                  break;
                }
              }
              if (matchedOffer != null) break;
            }
            if (matchedOffer == null) {
              return {'error': 'Oferta expirada ou não encontrada.'};
            }
            final res = await _activeRide.handle(args, offer: matchedOffer);
            if (!res.containsKey('error')) {
              _offers.removeById(matchedOffer.id);
              unawaited(_removeOfferCard(matchedOffer));
              unawaited(_reportRuntimeDiagnostics(res));
            }
            return res;
          }
          final res = await _activeRide.handle(args);
          unawaited(_reportRuntimeDiagnostics(res));
          return res;
        case 'onPickupNavigation':
          if (isClosed) return true;
          final currentState = await _activeRide.handle({'action': 'restore'});
          final excludeIds = <int>{
            if (currentState['id'] is int && currentState['photo'] != true)
              currentState['id'] as int,
            if (currentState['nextRide'] is Map &&
                (currentState['nextRide'] as Map)['id'] is int)
              (currentState['nextRide'] as Map)['id'] as int,
          };
          final match = await _pickup.observeWithResult(
            call.arguments,
            excludeRideIds: excludeIds,
            allowWhenActive: true,
          );
          if (match.isAmbiguous) {
            return {
              'platform': match.platform ?? 'App',
              'photo': match.photo,
              'ambiguousOffers': match.candidates
                  .map(
                    (o) => {
                      'id': o.id,
                      'platform': o.platform,
                      'amount': o.valueCents,
                      'origin': o.origin ?? '',
                      'photo': o.fromPhotos,
                    },
                  )
                  .toList(),
            };
          }
          final matched = match.offer;
          if (!match.isMatched || matched == null) return true;
          final result = await _activeRide.handle({
            'action': 'accept',
          }, offer: matched);
          if (!result.containsKey('error')) {
            _offers.removeById(matched.id);
            unawaited(_removeOfferCard(matched));
            unawaited(_reportRuntimeDiagnostics(result));
          }
          return result.isEmpty ? true : result;
        default:
          _debugLog('Metodo nao implementado: ${call.method}');
          return null;
      }
    });
  }

  Future<void> _consumePendingDetectedRides() async {
    try {
      final rawItems = await _platform.invokeMethod<List<dynamic>>(
        'consumePendingDetectedRides',
      );
      if (rawItems == null || rawItems.isEmpty) {
        return;
      }

      for (final item in rawItems) {
        if (item is! Map) {
          continue;
        }
        await _handleRaceDetected(Map<String, dynamic>.from(item));
      }
    } on MissingPluginException {
      // Em testes e plataformas sem o canal nativo, nao ha fila pendente.
    } catch (error) {
      developer.log('Erro ao consumir corridas pendentes nativas: $error');
    }
  }

  @override
  Future<void> syncSettingsWithNative() async {
    try {
      final storedSettings = storage.read('traffic_light_settings');
      final settingsMap = storedSettings is Map
          ? Map<String, dynamic>.from(storedSettings)
          : <String, dynamic>{};
      final costsSettings = await _loadCostsGainsSettings();

      final settings = <String, dynamic>{
        'position': settingsMap['position'] ?? storage.read('tl_position') ?? 0,
        'theme': settingsMap['theme'] ?? storage.read('tl_theme') ?? 1,
        'font_size':
            settingsMap['fontSize'] ?? storage.read('tl_font_size') ?? 12.0,
        'opacity':
            settingsMap['opacity'] ?? storage.read('tl_opacity') ?? 100.0,
        'duration':
            settingsMap['cardDuration'] ?? storage.read('tl_duration') ?? 10.0,
        'color_blind':
            settingsMap['colorBlindMode'] ??
            storage.read('tl_color_blind') ??
            false,
        'indicators': _normalizeIndicators(
          settingsMap['indicators'] ?? storage.read('tl_indicators'),
        ),
        'monitored_apps': _normalizeMonitoredApps(settingsMap['monitoredApps']),
        'gain_per_km_bad': (settingsMap['gainPerKmBad'] ?? 1.57).toDouble(),
        'gain_per_km_good': (settingsMap['gainPerKmGood'] ?? 2.60).toDouble(),
        'gain_per_hour_bad': (settingsMap['gainPerHourBad'] ?? 19.67)
            .toDouble(),
        'gain_per_hour_good': (settingsMap['gainPerHourGood'] ?? 32.50)
            .toDouble(),
        'passenger_rating_bad': (settingsMap['passengerRatingBad'] ?? 4.6)
            .toDouble(),
        'passenger_rating_good': (settingsMap['passengerRatingGood'] ?? 5.0)
            .toDouble(),
        'passenger_rating_customized':
            settingsMap['passengerRatingCustomized'] ?? false,
      };

      if (costsSettings != null) {
        settings['fuel_price_per_liter_cents'] =
            costsSettings.fuelPricePerLiterCents;
        settings['km_per_liter'] = costsSettings.kmPerLiter;
      }
      settings['google_maps_api_key'] = await _loadResolvedGoogleMapsApiKey();
      await _platform.invokeMethod('updateSettings', settings);
    } catch (e) {
      developer.log('Erro ao sincronizar configuracoes com o nativo: $e');
    }
  }

  Future<String> _loadResolvedGoogleMapsApiKey() async {
    if (Get.isRegistered<ResolvedGoogleApiKeyService>()) {
      final resolved = await Get.find<ResolvedGoogleApiKeyService>().resolve(
        forceRefresh: true,
      );
      return resolved.value;
    }

    if (Get.isRegistered<AppEnvironment>()) {
      return Get.find<AppEnvironment>().googleMapsApiKey.trim();
    }

    return '';
  }

  Future<CostsGainsSettingsEntity?> _loadCostsGainsSettings() async {
    if (!Get.isRegistered<GetCostsGainsSettingsUseCase>()) {
      return null;
    }

    final result = await Get.find<GetCostsGainsSettingsUseCase>()();
    return result.fold((_) => null, (entity) => entity);
  }

  @override
  bool get persistedTrafficLightActive {
    try {
      return storage.read(_trafficLightActiveKey) == true;
    } catch (_) {
      return false;
    }
  }

  bool get persistedJourneyActive {
    try {
      final raw = storage.read(_journeyActiveShiftKey);
      return raw is Map;
    } catch (_) {
      return false;
    }
  }

  Future<void> syncRuntimeStateWithNative() async {
    await updateRuntimeState(
      trafficLightActive: persistedTrafficLightActive,
      journeyActive: persistedJourneyActive,
    );
  }

  @override
  Future<void> setTrafficLightActive(bool isActive) async {
    try {
      await storage.write(_trafficLightActiveKey, isActive);
      await updateRuntimeState(trafficLightActive: isActive);
    } catch (e) {
      developer.log('Erro ao persistir estado do semaforo: $e');
    }
  }

  @override
  Future<void> setJourneyActive(bool isActive) async {
    await updateRuntimeState(journeyActive: isActive);
  }

  Future<void> updateRuntimeState({
    bool? trafficLightActive,
    bool? journeyActive,
  }) async {
    try {
      final payload = <String, dynamic>{};

      if (trafficLightActive != null) {
        payload['traffic_light_active'] = trafficLightActive;
        if (!trafficLightActive) _pickup.reset();
      }

      if (journeyActive != null) {
        payload['journey_active'] = journeyActive;
      }

      await _platform.invokeMethod('updateRuntimeState', payload);
      if (trafficLightActive == true) await _restoreRide();
    } on PlatformException catch (e) {
      developer.log("Erro ao atualizar estado runtime nativo: '${e.message}'.");
    }
  }

  Map<String, bool> _normalizeIndicators(dynamic rawIndicators) {
    if (rawIndicators is Map) {
      return rawIndicators.map(
        (key, value) => MapEntry(key.toString(), value == true),
      );
    }

    return {'R\$/Km': true, 'R\$/Hora': true, 'Lucro/H': true, 'Nota': true};
  }

  Map<String, bool> _normalizeMonitoredApps(dynamic rawMonitoredApps) {
    final defaults = {
      'Uber': true,
      '99': true,
      'inDrive': true,
      'MoveSj': true,
      'MeLevaSJ': false,
      'GooglePhotos': false,
    };

    if (rawMonitoredApps is Map) {
      return {
        ...defaults,
        ...rawMonitoredApps.map(
          (key, value) => MapEntry(key.toString(), value == true),
        ),
      };
    }

    return defaults;
  }

  Future<bool> _handleRaceDetected(dynamic arguments) async {
    if (arguments is Map) {
      final data = Map<String, dynamic>.from(arguments);
      final legs = data.remove('offer_legs');
      final legsError = data.remove('legs_error') == true;
      final fromPhotos = data.remove('from_photos') == true;
      final isEnrichment = data.remove('is_enrichment') == true;
      final sourceCode = data.remove('capture_source')?.toString();
      final localOfferId = data.remove('local_offer_id')?.toString();
      final externalOfferId = data.remove('external_offer_id')?.toString();
      data.remove('route_enriched');
      data.remove('stats_incomplete');
      final source = OfferSource.fromRaw(
        sourceCode: sourceCode,
        fromPhotos: fromPhotos,
      );
      lastRaceData.value = data;

      _debugLog(
        'Corrida detectada pelo Accessibility Service: ${_rideLogSummary(data)}',
      );
      return _persistDetectedRide(
        data,
        legs,
        legsError,
        fromPhotos,
        source: source,
        localOfferId: localOfferId,
        externalOfferId: externalOfferId,
        isEnrichment: isEnrichment,
      );
    }
    return false;
  }

  Future<bool> _persistDetectedRide(
    Map<String, dynamic> data,
    Object? legs,
    bool legsError,
    bool fromPhotos, {
    required OfferSource source,
    String? localOfferId,
    String? externalOfferId,
    bool isEnrichment = false,
  }) async {
    if (!Get.isRegistered<CreateDetectedRideUseCase>()) {
      return false;
    }

    final ride = _mapDetectedRide(data);
    if (ride == null) {
      _debugLog('Corrida detectada descartada no mapeamento.');
      return false;
    }

    final normalizedLocalId = localOfferId?.trim() ?? '';
    if (normalizedLocalId.isNotEmpty) {
      final existingId = _rideIdByLocalOfferId[normalizedLocalId];
      if (existingId != null && Get.isRegistered<IRideLocalDataSource>()) {
        return _enrichExistingPendingRide(
          existingId: existingId,
          incoming: ride,
          data: data,
          legs: legs,
          legsError: legsError,
          fromPhotos: fromPhotos,
          localOfferId: normalizedLocalId,
          externalOfferId: externalOfferId,
        );
      }
      if (isEnrichment && existingId == null) {
        _debugLog('Enriquecimento sem registro local prévio; seguindo como inserção única.');
      }
    }

    final reservationKey = _buildInFlightKey(
      ride,
      source: source,
      localOfferId: normalizedLocalId,
    );
    if (_inFlightOfferKeys.contains(reservationKey)) {
      _debugLog('Corrida detectada ignorada: gravação equivalente já em andamento.');
      return false;
    }

    if (_deduplicator.isDuplicate(
      ride,
      source: source,
      externalOfferId: externalOfferId,
      localOfferId: normalizedLocalId,
    )) {
      _debugLog('Corrida detectada ignorada por dedupe independente por plataforma.');
      return false;
    }

    // Reserve synchronously BEFORE awaiting persistence to eliminate concurrent duplicate inserts.
    _inFlightOfferKeys.add(reservationKey);
    try {
      final result = await Get.find<CreateDetectedRideUseCase>()(ride);
      result.fold(
        (failure) => developer.log(
          'Erro ao salvar corrida detectada localmente: ${failure.message}',
        ),
        (id) {
          _deduplicator.remember(
            ride,
            source: source,
            externalOfferId: externalOfferId,
            localOfferId: normalizedLocalId,
          );
          if (normalizedLocalId.isNotEmpty) {
            _trackLocalOfferId(normalizedLocalId, id);
          }
          if (!isClosed && data['detected_at_epoch_ms'] is num) {
            _offers.remember(
              id,
              ride,
              legs,
              legsError: legsError,
              fromPhotos: fromPhotos,
              localOfferId: localOfferId,
              externalOfferId: externalOfferId,
            );
          }
          _debugLog('Corrida detectada salva localmente como PENDING.');
          _refreshJourneyRides();
        },
      );
      return result.isRight();
    } finally {
      _inFlightOfferKeys.remove(reservationKey);
    }
  }

  Future<bool> _enrichExistingPendingRide({
    required int existingId,
    required DetectedRideDraftEntity incoming,
    required Map<String, dynamic> data,
    required Object? legs,
    required bool legsError,
    required bool fromPhotos,
    required String localOfferId,
    String? externalOfferId,
  }) async {
    final local = Get.find<IRideLocalDataSource>();
    final existing = await local.getPendingRideById(existingId);
    if (existing == null || existing.status != 'PENDING') {
      return false;
    }
    String pickText(String current, String? candidate) {
      final trimmedCandidate = candidate?.trim() ?? '';
      if (trimmedCandidate.isEmpty) return current;
      final currentLower = current.toLowerCase();
      if (current.trim().isEmpty ||
          currentLower.contains('nao informad') ||
          trimmedCandidate.length > current.trim().length) {
        return trimmedCandidate;
      }
      return current;
    }

    final mergedOrigin = pickText(existing.origin, incoming.originAddress);
    final mergedDest = pickText(existing.destination, incoming.destinationAddress);
    final useIncomingMetrics = incoming.totalKm > 0 && incoming.totalTimeSeconds > 0;
    final totalKm = useIncomingMetrics ? incoming.totalKm : existing.totalKm;
    final totalTimeSeconds =
        useIncomingMetrics ? incoming.totalTimeSeconds : existing.totalTimeSeconds;
    final totalMinutes = (totalTimeSeconds / 60).round();
    final updated = RideModel(
      id: existing.id,
      status: existing.status,
      appName: existing.appName,
      paymentMethod: existing.paymentMethod,
      createdAt: existing.createdAt,
      grossValueCents: existing.grossValueCents,
      date: existing.date,
      time: existing.time,
      origin: mergedOrigin,
      destination: mergedDest,
      rideType: existing.rideType ?? incoming.rideType,
      passenger: pickText(existing.passenger, incoming.passengerName),
      passengerRating: existing.passengerRating ?? incoming.passengerRating,
      totalKm: totalKm,
      totalTimeSeconds: totalTimeSeconds,
      durationMinutes: totalMinutes,
      gainPerKmCents: _calculateGainPerKmCents(
        grossValueCents: existing.grossValueCents,
        totalKm: totalKm,
      ),
      gainPerHourCents: _calculateGainPerHourCents(
        grossValueCents: existing.grossValueCents,
        totalMinutes: totalMinutes,
      ),
    );
    await local.updatePendingRide(updated);
    if (!isClosed && data['detected_at_epoch_ms'] is num) {
      _offers.remember(
        existing.id,
        updated.toDetectedRideDraft(),
        legs,
        legsError: legsError,
        fromPhotos: fromPhotos,
        localOfferId: localOfferId,
        externalOfferId: externalOfferId,
      );
    }
    _refreshJourneyRides();
    return true;
  }

  String _buildInFlightKey(
    DetectedRideDraftEntity ride, {
    required OfferSource source,
    required String localOfferId,
  }) {
    if (localOfferId.isNotEmpty) return '${source.code}:id:$localOfferId';
    return '${source.code}:${canonicalOfferPlatform(ride.platformName)}:${ride.grossValueCents}:${ride.totalKm.toStringAsFixed(2)}:${ride.totalTimeSeconds}';
  }

  void _trackLocalOfferId(String localOfferId, int rideId) {
    _rideIdByLocalOfferId.remove(localOfferId);
    _rideIdByLocalOfferId[localOfferId] = rideId;
    while (_rideIdByLocalOfferId.length > _maxTrackedLocalOfferIds) {
      _rideIdByLocalOfferId.remove(_rideIdByLocalOfferId.keys.first);
    }
  }

  void _refreshJourneyRides() {
    if (!Get.isRegistered<JourneyController>()) {
      _debugLog(
        'JourneyController nao registrado no momento da persistencia da corrida.',
      );
      return;
    }

    final controller = Get.find<JourneyController>();
    controller.refreshJourneyData(silent: true, showErrors: false);
    _debugLog('Refresh local da jornada disparado apos salvar corrida.');
  }

  void _debugLog(String message) {
    if (kDebugMode) {
      developer.log(message);
    }
  }

  Map<String, dynamic> _rideLogSummary(Map<String, dynamic> data) {
    return {
      'app': data['platform_name'] ?? data['app'],
      'valor': data['valor_bruto'],
      'km': data['km_total'],
      'min': data['minutos_total'],
    };
  }

  DetectedRideDraftEntity? _mapDetectedRide(Map<String, dynamic> data) {
    final grossValueCents = _parseCurrencyToCents(data['valor_bruto']);
    final totalKm = _toDouble(data['km_total']);
    final totalMinutes = _toInt(data['minutos_total']);
    final platformName = _resolvePlatformName(data);

    if (grossValueCents <= 0 || (totalKm <= 0 && totalMinutes <= 0)) {
      return null;
    }

    return DetectedRideDraftEntity(
      platformName: platformName,
      detectedAt: _resolveDetectedAt(data),
      paymentMethod: _mapPaymentMethod(data['forma_pagamento']),
      grossValueCents: grossValueCents,
      netProfitCents: 0,
      totalKm: totalKm,
      totalTimeSeconds: totalMinutes * 60,
      gainPerKmCents: _calculateGainPerKmCents(
        grossValueCents: grossValueCents,
        totalKm: totalKm,
      ),
      gainPerHourCents: _calculateGainPerHourCents(
        grossValueCents: grossValueCents,
        totalMinutes: totalMinutes,
      ),
      passengerName: _resolvePassengerName(data, platformName: platformName),
      passengerRating: _resolvePassengerRating(data),
      originAddress: _resolveTextField(data['origin_address']),
      destinationAddress: _resolveTextField(data['destination_address']),
      rideType: _resolveTextField(data['tipo_corrida']),
    );
  }

  DateTime _resolveDetectedAt(Map<String, dynamic> data) {
    final epochMs = data['detected_at_epoch_ms'];
    if (epochMs is int) {
      return DateTime.fromMillisecondsSinceEpoch(epochMs).toLocal();
    }
    if (epochMs is num) {
      return DateTime.fromMillisecondsSinceEpoch(epochMs.round()).toLocal();
    }

    final isoValue =
        _resolveTextField(data['detected_at']) ??
        _resolveTextField(data['created_at']);
    final parsed = DateTime.tryParse(isoValue ?? '');
    return parsed?.toLocal() ?? DateTime.now();
  }

  int _parseCurrencyToCents(dynamic rawValue) {
    final text = rawValue?.toString().trim() ?? '';
    if (text.isEmpty) {
      return 0;
    }

    final clean = text.replaceAll(RegExp(r'[^0-9,\.]'), '');
    if (clean.isEmpty) {
      return 0;
    }

    String normalized;
    if (clean.contains(',') && clean.contains('.')) {
      if (clean.lastIndexOf(',') > clean.lastIndexOf('.')) {
        normalized = clean.replaceAll('.', '').replaceAll(',', '.');
      } else {
        normalized = clean.replaceAll(',', '');
      }
    } else if (clean.contains(',')) {
      normalized = clean.replaceAll(',', '.');
    } else {
      final dotParts = clean.split('.');
      if (dotParts.length == 2 && dotParts[1].length <= 2) {
        normalized = clean;
      } else {
        normalized = clean.replaceAll('.', '');
      }
    }

    final value = double.tryParse(normalized) ?? 0.0;
    return value.isFinite && value > 0 ? (value * 100).round() : 0;
  }

  double _toDouble(dynamic rawValue) {
    if (rawValue is num) {
      return rawValue.toDouble();
    }

    final text = rawValue?.toString().trim().replaceAll(',', '.') ?? '';
    return double.tryParse(text) ?? 0.0;
  }

  int _toInt(dynamic rawValue) {
    if (rawValue is int) {
      return rawValue;
    }

    if (rawValue is num) {
      return rawValue.round();
    }

    final text = rawValue?.toString().trim().replaceAll(',', '.') ?? '';
    return double.tryParse(text)?.round() ?? 0;
  }

  int _calculateGainPerKmCents({
    required int grossValueCents,
    required double totalKm,
  }) {
    if (grossValueCents <= 0 || totalKm <= 0) {
      return 0;
    }

    return (grossValueCents / totalKm).round();
  }

  int _calculateGainPerHourCents({
    required int grossValueCents,
    required int totalMinutes,
  }) {
    if (grossValueCents <= 0 || totalMinutes <= 0) {
      return 0;
    }

    return ((grossValueCents * 60) / totalMinutes).round();
  }

  String _mapPaymentMethod(dynamic rawValue) {
    final normalized = rawValue?.toString().trim().toLowerCase() ?? '';

    if (normalized.contains('pix')) {
      return 'PIX';
    }
    if (normalized.contains('dinheiro') || normalized.contains('cash')) {
      return 'CASH';
    }
    if (normalized.contains('cart')) {
      return 'CARD';
    }

    return 'APP';
  }

  String? _resolvePassengerName(
    Map<String, dynamic> data, {
    String? platformName,
  }) {
    final passengerName = _resolveTextField(data['passenger_name']);
    if (_isValidPassengerName(passengerName, platformName: platformName)) {
      return passengerName;
    }

    final profile = data['perfil_passageiro']?.toString().trim();
    if (_isValidPassengerName(profile, platformName: platformName)) {
      return profile;
    }

    return null;
  }

  String? _resolvePlatformName(Map<String, dynamic> data) {
    final rawValue =
        _resolveTextField(data['platform_name']) ??
        _resolveTextField(data['app']);
    if (rawValue == null) {
      return null;
    }

    return canonicalOfferPlatform(rawValue);
  }

  String? _resolveTextField(dynamic rawValue) {
    final text = rawValue?.toString().trim();
    if (text == null || text.isEmpty) {
      return null;
    }

    return text;
  }

  double? _resolvePassengerRating(Map<String, dynamic> data) {
    final candidates = [
      data['passengerRating'],
      data['passenger_rating'],
      data['avaliacao'],
      data['rating'],
    ];

    for (final candidate in candidates) {
      final rating = _parsePassengerRating(candidate);
      if (rating != null) {
        return rating;
      }
    }

    return null;
  }

  double? _parsePassengerRating(dynamic rawValue) {
    if (rawValue is num) {
      final value = rawValue.toDouble();
      return value >= 0 && value <= 5 ? value : null;
    }

    final text = rawValue?.toString().trim().replaceAll(',', '.') ?? '';
    if (text.isEmpty) {
      return null;
    }

    final value = double.tryParse(text);
    if (value == null || value < 0 || value > 5) {
      return null;
    }

    return value;
  }

  bool _isValidPassengerName(String? value, {String? platformName}) {
    if (value == null) {
      return false;
    }

    final normalized = value.trim().toLowerCase();
    if (normalized.isEmpty) {
      return false;
    }

    final blockedValues = <String>{
      'move',
      'movesj',
      '99',
      'app',
      'passageiro',
      'motorista',
    };

    if (blockedValues.contains(normalized)) {
      return false;
    }

    if (platformName != null &&
        normalized == platformName.trim().toLowerCase()) {
      return false;
    }

    return true;
  }

  Future<String?> testOfferImage() async {
    try {
      return await _platform.invokeMethod<String>('testOfferImage');
    } on PlatformException {
      return 'Não foi possível abrir o print.';
    }
  }

  Future<String?> testOfferImageSequence({int intervalMs = 800}) async {
    try {
      return await _platform.invokeMethod<String>('testOfferImageSequence', {
        'interval_ms': intervalMs,
      });
    } on PlatformException {
      return 'Não foi possível iniciar a sequência de prints.';
    }
  }

  Future<String?> runSimulationScenario(String scenario) async {
    try {
      return await _platform.invokeMethod<String>('runSimulationScenario', {
        'scenario': scenario,
      });
    } on PlatformException {
      return 'Não foi possível iniciar a simulação.';
    }
  }

  Future<String> readerStatus() async {
    try {
      final status =
          await _platform.invokeMethod<String>('readerStatus') ??
          'O Android não retornou o estado do leitor.';
      return '$status\n\n${_offers.summary}\n\n${_pickup.summary}';
    } catch (_) {
      return 'Não foi possível consultar o leitor do Android.';
    }
  }

  Future<void> checkServiceStatus() async {
    try {
      final enabled = await _platform.invokeMethod<bool>('isServiceEnabled');
      isServiceEnabled.value = enabled ?? false;
    } on PlatformException catch (e) {
      developer.log("Erro ao verificar status do servico: '${e.message}'.");
    }
  }

  Future<void> refreshServiceStatus() async {
    final wasEnabled = isServiceEnabled.value;
    await checkServiceStatus();

    if (!wasEnabled && isServiceEnabled.value) {
      await syncSettingsWithNative();
      await syncRuntimeStateWithNative();
    }
  }

  @override
  Future<void> requestAccessibilityPermission() async {
    try {
      await _platform.invokeMethod('openAccessibilitySettings', true);
      await refreshServiceStatus();
      developer.log('Abrindo configuracoes de acessibilidade');
    } on PlatformException catch (e) {
      developer.log(
        "Erro ao abrir configuracoes de acessibilidade: '${e.message}'.",
      );
    }
  }
}
