import 'package:flutter/foundation.dart';

enum OnboardingPresentationStatus {
  pending('pending'),
  inProgress('in_progress'),
  completed('completed');

  const OnboardingPresentationStatus(this.value);

  final String value;

  static OnboardingPresentationStatus fromValue(String? value) {
    for (final status in values) {
      if (status.value == value) {
        return status;
      }
    }
    return OnboardingPresentationStatus.pending;
  }
}

enum OnboardingArea {
  work('work'),
  finance('finance');

  const OnboardingArea(this.value);

  final String value;

  static OnboardingArea? fromValue(String? value) {
    for (final area in values) {
      if (area.value == value) {
        return area;
      }
    }
    return null;
  }
}

enum OnboardingTrackStatus {
  notStarted('not_started'),
  inProgress('in_progress'),
  completed('completed');

  const OnboardingTrackStatus(this.value);

  final String value;

  static OnboardingTrackStatus fromValue(String? value) {
    for (final status in values) {
      if (status.value == value) {
        return status;
      }
    }
    return OnboardingTrackStatus.notStarted;
  }
}

// Checkpoints that track work setup and the real Journey guided tour.
// Legacy work_track_entry was also written for people who already use the app.
enum WorkStage {
  intro,
  setup,
  tour;

  String get checkpoint => switch (this) {
    WorkStage.intro => 'work_demo_intro',
    WorkStage.setup => 'work_demo_setup',
    WorkStage.tour => 'work_tour_journey',
  };

  static const Set<String> _legacyTourCheckpoints = {
    'work_demo_start',
    'work_demo_pause',
    'work_demo_resume',
    'work_demo_offer',
    'work_demo_ride',
    'work_demo_finish',
  };

  OnboardingProgressEntity apply(OnboardingProgressEntity progress) {
    return progress.copyWith(lastStep: checkpoint, updatedAt: DateTime.now());
  }

  static OnboardingProgressEntity completeWork(
    OnboardingProgressEntity progress, {
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();
    return progress
        .completeStep(OnboardingSteps.workRideSimulation, now: timestamp)
        .completeStep(OnboardingSteps.workShiftCloseSimulation, now: timestamp);
  }
}

abstract final class OnboardingSteps {
  static const String presentation = 'presentation';
  static const String areaSelection = 'area_selection';
  static const String workTrackEntry = 'work_track_entry';
  static const String workRideSimulation = 'work_ride_simulation';
  static const String workShiftCloseSimulation = 'work_shift_close_simulation';
  static const String financeTrackEntry = 'finance_track_entry';
  static const String financeTourSeen = 'finance_tour_seen';
  static const String financeAccountSetup = 'finance_account_setup';
  static const String financeTransactionSimulation =
      'finance_transaction_simulation';

  static const List<String> requiredWorkMilestones = [
    workRideSimulation,
    workShiftCloseSimulation,
  ];

  static const List<String> requiredFinanceMilestones = [
    financeAccountSetup,
    financeTransactionSimulation,
  ];

  static const List<String> requiredMilestones = [
    ...requiredWorkMilestones,
    ...requiredFinanceMilestones,
  ];
}

@immutable
class OnboardingProgressEntity {
  static const int currentVersion = 1;

  final int userId;
  final int version;
  final OnboardingPresentationStatus presentationStatus;
  final OnboardingArea? primaryArea;
  final OnboardingTrackStatus workTrackStatus;
  final OnboardingTrackStatus financeTrackStatus;
  final Set<String> completedSteps;
  final String? lastStep;
  final DateTime? updatedAt;

  const OnboardingProgressEntity({
    required this.userId,
    this.version = currentVersion,
    this.presentationStatus = OnboardingPresentationStatus.pending,
    this.primaryArea,
    this.workTrackStatus = OnboardingTrackStatus.notStarted,
    this.financeTrackStatus = OnboardingTrackStatus.notStarted,
    this.completedSteps = const <String>{},
    this.lastStep,
    this.updatedAt,
  });

  factory OnboardingProgressEntity.initialForNewUser(
    int userId, {
    DateTime? now,
  }) {
    return OnboardingProgressEntity(
      userId: userId,
      presentationStatus: OnboardingPresentationStatus.pending,
      lastStep: OnboardingSteps.presentation,
      updatedAt: now ?? DateTime.now(),
    );
  }

  bool get isPresentationCompleted =>
      presentationStatus == OnboardingPresentationStatus.completed;

  bool get isAreaSelectionCompleted => primaryArea != null;

  bool get isWorkCompleted =>
      workTrackStatus == OnboardingTrackStatus.completed;

  bool get isFinanceCompleted =>
      financeTrackStatus == OnboardingTrackStatus.completed;

  bool get pendingFinanceTour =>
      isPresentationCompleted &&
      financeTrackStatus == OnboardingTrackStatus.inProgress &&
      lastStep == OnboardingSteps.financeTrackEntry &&
      !completedSteps.contains(OnboardingSteps.financeTourSeen);

  WorkStage? get pendingWorkStage {
    if (primaryArea != OnboardingArea.work ||
        !isPresentationCompleted ||
        isWorkCompleted) {
      return null;
    }
    if (lastStep == WorkStage.intro.checkpoint) return WorkStage.intro;
    if (lastStep == WorkStage.setup.checkpoint) return WorkStage.setup;
    if (lastStep == WorkStage.tour.checkpoint ||
        WorkStage._legacyTourCheckpoints.contains(lastStep)) {
      return WorkStage.tour;
    }
    return null;
  }

  bool get needsInitialOnboarding =>
      !isPresentationCompleted || !isAreaSelectionCompleted;

  bool get isFullyCompleted =>
      isPresentationCompleted && isWorkCompleted && isFinanceCompleted;

  double get overallCompletionProgress {
    if (OnboardingSteps.requiredMilestones.isEmpty) {
      return 0.0;
    }
    final completedRequiredCount = OnboardingSteps.requiredMilestones
        .where(completedSteps.contains)
        .length;
    return completedRequiredCount / OnboardingSteps.requiredMilestones.length;
  }

  OnboardingProgressEntity copyWith({
    int? userId,
    int? version,
    OnboardingPresentationStatus? presentationStatus,
    OnboardingArea? primaryArea,
    bool clearPrimaryArea = false,
    OnboardingTrackStatus? workTrackStatus,
    OnboardingTrackStatus? financeTrackStatus,
    Set<String>? completedSteps,
    String? lastStep,
    bool clearLastStep = false,
    DateTime? updatedAt,
    bool clearUpdatedAt = false,
  }) {
    return OnboardingProgressEntity(
      userId: userId ?? this.userId,
      version: version ?? this.version,
      presentationStatus: presentationStatus ?? this.presentationStatus,
      primaryArea: clearPrimaryArea ? null : (primaryArea ?? this.primaryArea),
      workTrackStatus: workTrackStatus ?? this.workTrackStatus,
      financeTrackStatus: financeTrackStatus ?? this.financeTrackStatus,
      completedSteps: completedSteps != null
          ? Set<String>.unmodifiable(completedSteps)
          : this.completedSteps,
      lastStep: clearLastStep ? null : (lastStep ?? this.lastStep),
      updatedAt: clearUpdatedAt ? null : (updatedAt ?? this.updatedAt),
    );
  }

  OnboardingProgressEntity markPresentationInProgress({DateTime? now}) {
    final nextStatus =
        presentationStatus == OnboardingPresentationStatus.pending
        ? OnboardingPresentationStatus.inProgress
        : presentationStatus;

    return copyWith(
      presentationStatus: nextStatus,
      lastStep: OnboardingSteps.presentation,
      updatedAt: now ?? DateTime.now(),
    );
  }

  OnboardingProgressEntity markPresentationCompleted({DateTime? now}) {
    final nextSteps = Set<String>.unmodifiable({
      ...completedSteps,
      OnboardingSteps.presentation,
    });

    return copyWith(
      presentationStatus: OnboardingPresentationStatus.completed,
      completedSteps: nextSteps,
      lastStep: primaryArea == null ? OnboardingSteps.areaSelection : lastStep,
      updatedAt: now ?? DateTime.now(),
    );
  }

  OnboardingProgressEntity selectPrimaryArea(
    OnboardingArea area, {
    DateTime? now,
  }) {
    final nextSteps = Set<String>.unmodifiable({
      ...completedSteps,
      OnboardingSteps.presentation,
      OnboardingSteps.areaSelection,
    });

    final nextWorkStatus =
        area == OnboardingArea.work &&
            workTrackStatus == OnboardingTrackStatus.notStarted
        ? OnboardingTrackStatus.inProgress
        : workTrackStatus;

    final nextFinanceStatus =
        area == OnboardingArea.finance &&
            financeTrackStatus == OnboardingTrackStatus.notStarted
        ? OnboardingTrackStatus.inProgress
        : financeTrackStatus;

    final nextLastStep = area == OnboardingArea.work
        ? OnboardingSteps.workTrackEntry
        : OnboardingSteps.financeTrackEntry;

    return copyWith(
      presentationStatus: OnboardingPresentationStatus.completed,
      primaryArea: area,
      workTrackStatus: nextWorkStatus,
      financeTrackStatus: nextFinanceStatus,
      completedSteps: nextSteps,
      lastStep: nextLastStep,
      updatedAt: now ?? DateTime.now(),
    );
  }

  OnboardingProgressEntity completeStep(String stepId, {DateTime? now}) {
    final nextSteps = Set<String>.unmodifiable({...completedSteps, stepId});

    final nextWorkStatus =
        OnboardingSteps.requiredWorkMilestones.every(nextSteps.contains)
        ? OnboardingTrackStatus.completed
        : workTrackStatus;

    final nextFinanceStatus =
        OnboardingSteps.requiredFinanceMilestones.every(nextSteps.contains)
        ? OnboardingTrackStatus.completed
        : financeTrackStatus;

    return copyWith(
      workTrackStatus: nextWorkStatus,
      financeTrackStatus: nextFinanceStatus,
      completedSteps: nextSteps,
      lastStep: stepId,
      updatedAt: now ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    final sortedSteps = completedSteps.toList()..sort();
    return {
      'userId': userId,
      'version': version,
      'presentationStatus': presentationStatus.value,
      'primaryArea': primaryArea?.value,
      'workTrackStatus': workTrackStatus.value,
      'financeTrackStatus': financeTrackStatus.value,
      'completedSteps': sortedSteps,
      'lastStep': lastStep,
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  factory OnboardingProgressEntity.fromJson(Map<String, dynamic> json) {
    final rawUserId = json['userId'];
    final parsedUserId = rawUserId is int
        ? rawUserId
        : (rawUserId is num
              ? rawUserId.toInt()
              : int.tryParse(rawUserId?.toString() ?? '') ?? 0);

    final rawVersion = json['version'];
    final parsedVersion = rawVersion is int
        ? rawVersion
        : (rawVersion is num
              ? rawVersion.toInt()
              : int.tryParse(rawVersion?.toString() ?? '') ?? currentVersion);

    final rawSteps = json['completedSteps'];
    final parsedSteps = <String>{};
    if (rawSteps is Iterable) {
      for (final item in rawSteps) {
        if (item is String && item.isNotEmpty) {
          parsedSteps.add(item);
        }
      }
    }

    final rawLastStep = json['lastStep'];
    final parsedLastStep = rawLastStep is String ? rawLastStep : null;

    final rawUpdatedAt = json['updatedAt'];
    final parsedUpdatedAt = rawUpdatedAt is String
        ? DateTime.tryParse(rawUpdatedAt)
        : null;

    return OnboardingProgressEntity(
      userId: parsedUserId,
      version: parsedVersion,
      presentationStatus: OnboardingPresentationStatus.fromValue(
        json['presentationStatus']?.toString(),
      ),
      primaryArea: OnboardingArea.fromValue(json['primaryArea']?.toString()),
      workTrackStatus: OnboardingTrackStatus.fromValue(
        json['workTrackStatus']?.toString(),
      ),
      financeTrackStatus: OnboardingTrackStatus.fromValue(
        json['financeTrackStatus']?.toString(),
      ),
      completedSteps: Set<String>.unmodifiable(parsedSteps),
      lastStep: parsedLastStep,
      updatedAt: parsedUpdatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OnboardingProgressEntity &&
        other.userId == userId &&
        other.version == version &&
        other.presentationStatus == presentationStatus &&
        other.primaryArea == primaryArea &&
        other.workTrackStatus == workTrackStatus &&
        other.financeTrackStatus == financeTrackStatus &&
        setEquals(other.completedSteps, completedSteps) &&
        other.lastStep == lastStep &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(
    userId,
    version,
    presentationStatus,
    primaryArea,
    workTrackStatus,
    financeTrackStatus,
    Object.hashAllUnordered(completedSteps),
    lastStep,
    updatedAt,
  );
}
