import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:keynote_client/keynote_client.dart';

import '../client.dart';
import 'room_provider.dart';

/// A single live caption entry from Q&A speech-to-text.
class LiveCaption {
  const LiveCaption({required this.speaker, required this.text});
  final String speaker;
  final String text;
}

/// Immutable live state for the currently joined Sync room.
class RoomLiveState {
  const RoomLiveState({
    this.roomState = 'waiting',
    this.activeScene,
    this.scenes = const [],
    this.participantCount = 1,
    this.urgentAlert,
    this.alertTranslations,
    this.preferredLanguage = 'en',
    this.activePoll,
    this.myVoteIndex,
    this.micQueue = const [],
    this.captions = const [],
    this.checkInToken,
    this.checkInExpiresAt,
    this.checkedInCount = 0,
    this.isCheckedIn = false,
    this.roomSummary,
    this.isConnected = false,
    this.errorMessage,
  });

  final String roomState;
  final Scene? activeScene;
  final List<Scene> scenes;
  final int participantCount;
  final String? urgentAlert;
  final Map<String, String>? alertTranslations;
  final String preferredLanguage;
  final PollSummary? activePoll;
  final int? myVoteIndex;
  final List<MicRequest> micQueue;
  final List<LiveCaption> captions;
  final String? checkInToken;
  final DateTime? checkInExpiresAt;
  final int checkedInCount;
  final bool isCheckedIn;
  final RoomSummary? roomSummary;
  final bool isConnected;
  final String? errorMessage;

  String? get localizedAlert {
    if (urgentAlert == null) return null;
    return alertTranslations?[preferredLanguage] ?? urgentAlert;
  }

  RoomLiveState copyWith({
    String? roomState,
    Scene? activeScene,
    List<Scene>? scenes,
    int? participantCount,
    String? urgentAlert,
    Map<String, String>? alertTranslations,
    bool clearAlert = false,
    String? preferredLanguage,
    PollSummary? activePoll,
    int? myVoteIndex,
    bool clearMyVote = false,
    List<MicRequest>? micQueue,
    List<LiveCaption>? captions,
    String? checkInToken,
    DateTime? checkInExpiresAt,
    int? checkedInCount,
    bool? isCheckedIn,
    RoomSummary? roomSummary,
    bool? isConnected,
    String? errorMessage,
    bool clearError = false,
  }) {
    return RoomLiveState(
      roomState: roomState ?? this.roomState,
      activeScene: activeScene ?? this.activeScene,
      scenes: scenes ?? this.scenes,
      participantCount: participantCount ?? this.participantCount,
      urgentAlert: clearAlert ? null : (urgentAlert ?? this.urgentAlert),
      alertTranslations: clearAlert
          ? null
          : (alertTranslations ?? this.alertTranslations),
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      activePoll: activePoll ?? this.activePoll,
      myVoteIndex: clearMyVote ? null : (myVoteIndex ?? this.myVoteIndex),
      micQueue: micQueue ?? this.micQueue,
      captions: captions ?? this.captions,
      checkInToken: checkInToken ?? this.checkInToken,
      checkInExpiresAt: checkInExpiresAt ?? this.checkInExpiresAt,
      checkedInCount: checkedInCount ?? this.checkedInCount,
      isCheckedIn: isCheckedIn ?? this.isCheckedIn,
      roomSummary: roomSummary ?? this.roomSummary,
      isConnected: isConnected ?? this.isConnected,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final roomLiveProvider =
    AutoDisposeNotifierProvider<RoomLiveNotifier, RoomLiveState>(
      RoomLiveNotifier.new,
    );

class RoomLiveNotifier extends AutoDisposeNotifier<RoomLiveState> {
  StreamSubscription<RoomEvent>? _subscription;

  @override
  RoomLiveState build() {
    final session = ref.watch(roomSessionProvider).valueOrNull;

    ref.onDispose(() {
      _subscription?.cancel();
      _subscription = null;
    });

    if (session == null) {
      return const RoomLiveState();
    }

    _subscribe(session);
    return RoomLiveState(
      roomState: session.state,
      participantCount: session.participantCount,
    );
  }

  void _subscribe(RoomJoinResult session) {
    _subscription?.cancel();
    final stream = client.room.watchRoom(session.roomId, session.sessionToken);
    _subscription = stream.listen(
      (event) {
        switch (event.type) {
          case 'snapshot':
            state = state.copyWith(
              roomState: event.roomState,
              activeScene: event.activeScene,
              scenes: event.scenes ?? state.scenes,
              participantCount:
                  event.participantCount ?? state.participantCount,
              activePoll: event.activePoll,
              myVoteIndex: event.activePoll?.myVoteIndex,
              clearMyVote: event.activePoll?.myVoteIndex == null,
              micQueue: event.micQueue ?? state.micQueue,
              checkInToken: event.checkInToken ?? state.checkInToken,
              checkInExpiresAt:
                  event.checkInExpiresAt ?? state.checkInExpiresAt,
              checkedInCount: event.checkedInCount ?? state.checkedInCount,
              roomSummary: event.roomSummary ?? state.roomSummary,
              isConnected: true,
              clearError: true,
            );
          case 'stateChanged':
          case 'sceneChanged':
            state = state.copyWith(
              roomState: event.roomState,
              activeScene: event.activeScene ?? state.activeScene,
              scenes: event.scenes ?? state.scenes,
              isConnected: true,
            );
          case 'scenesUpdated':
            state = state.copyWith(
              scenes: event.scenes ?? state.scenes,
              isConnected: true,
            );
          case 'participantCount':
            state = state.copyWith(
              participantCount:
                  event.participantCount ?? state.participantCount,
              isConnected: true,
            );
          case 'alertPushed':
            state = state.copyWith(
              urgentAlert: event.alertMessage,
              alertTranslations: event.alertTranslations,
              isConnected: true,
            );
          case 'pollUpdated':
            final incomingPoll = event.activePoll;
            final isNewPoll =
                incomingPoll != null &&
                incomingPoll.pollId != state.activePoll?.pollId;
            state = state.copyWith(
              roomState: event.roomState,
              activeScene: event.activeScene ?? state.activeScene,
              activePoll: incomingPoll ?? state.activePoll,
              myVoteIndex: isNewPoll
                  ? incomingPoll.myVoteIndex
                  : (incomingPoll?.myVoteIndex ?? state.myVoteIndex),
              clearMyVote: isNewPoll && incomingPoll.myVoteIndex == null,
              isConnected: true,
            );
          case 'micQueueUpdated':
            state = state.copyWith(
              roomState: event.roomState,
              micQueue: event.micQueue ?? state.micQueue,
              isConnected: true,
            );
          case 'captionPushed':
            if (event.captionText != null) {
              final nextCaptions = [
                ...state.captions,
                LiveCaption(
                  speaker: event.captionSpeaker ?? 'Speaker',
                  text: event.captionText!,
                ),
              ];
              state = state.copyWith(captions: nextCaptions, isConnected: true);
            }
          case 'checkInRotated':
            state = state.copyWith(
              checkInToken: event.checkInToken,
              checkInExpiresAt: event.checkInExpiresAt,
              checkedInCount: event.checkedInCount ?? state.checkedInCount,
              isConnected: true,
            );
          case 'checkInUpdated':
            state = state.copyWith(
              checkedInCount: event.checkedInCount ?? state.checkedInCount,
              isConnected: true,
            );
          case 'roomEnded':
            state = state.copyWith(
              roomState: 'ended',
              roomSummary: event.roomSummary ?? state.roomSummary,
              isConnected: true,
            );
        }
      },
      onError: (Object error) {
        state = state.copyWith(
          isConnected: false,
          errorMessage: formatRoomError(error),
        );
      },
      onDone: () {
        state = state.copyWith(isConnected: false);
      },
    );
  }

  void dismissAlert() {
    state = state.copyWith(clearAlert: true);
  }

  Future<void> setLanguage(String language) async {
    state = state.copyWith(preferredLanguage: language);
    final session = ref.read(roomSessionProvider).valueOrNull;
    if (session == null) return;
    await client.room.setPreferredLanguage(
      session.roomId,
      session.sessionToken,
      language,
    );
  }

  Future<void> rotateCheckInToken() async {
    final session = ref.read(roomSessionProvider).valueOrNull;
    if (session?.hostToken == null) return;
    await client.room.rotateCheckInToken(session!.roomId, session.hostToken!);
  }

  Future<void> submitCheckIn(String token) async {
    final session = ref.read(roomSessionProvider).valueOrNull;
    if (session == null) return;
    final ok = await client.room.submitCheckIn(
      session.roomId,
      session.sessionToken,
      token,
    );
    if (ok) {
      state = state.copyWith(isCheckedIn: true);
    }
  }

  Future<void> startRoom({int? sceneId}) async {
    final session = ref.read(roomSessionProvider).valueOrNull;
    if (session?.hostToken == null) return;
    await client.room.startRoom(
      session!.roomId,
      session.hostToken!,
      sceneId,
    );
  }

  Future<void> switchScene(int sceneId) async {
    final session = ref.read(roomSessionProvider).valueOrNull;
    if (session?.hostToken == null) return;
    await client.room.switchScene(
      session!.roomId,
      session.hostToken!,
      sceneId,
    );
  }

  Future<void> upsertScene(Scene scene) async {
    final session = ref.read(roomSessionProvider).valueOrNull;
    if (session?.hostToken == null) return;
    await client.room.upsertScene(
      session!.roomId,
      session.hostToken!,
      scene,
    );
  }

  Future<void> pushUrgentAlert(String message) async {
    final session = ref.read(roomSessionProvider).valueOrNull;
    if (session?.hostToken == null) return;
    await client.room.pushUrgentAlert(
      session!.roomId,
      session.hostToken!,
      message,
    );
  }

  Future<void> createPoll(String question, List<String> options) async {
    final session = ref.read(roomSessionProvider).valueOrNull;
    if (session?.hostToken == null) return;
    await client.poll.createPoll(
      session!.roomId,
      session.hostToken!,
      question,
      options,
    );
  }

  Future<void> submitVote(int pollId, int optionIndex) async {
    final session = ref.read(roomSessionProvider).valueOrNull;
    if (session == null) return;
    final updated = await client.poll.submitVote(
      pollId,
      session.sessionToken,
      optionIndex,
    );
    state = state.copyWith(
      activePoll: updated,
      myVoteIndex: updated.myVoteIndex,
    );
  }

  Future<void> closePoll(int pollId) async {
    final session = ref.read(roomSessionProvider).valueOrNull;
    if (session?.hostToken == null) return;
    await client.poll.closePoll(pollId, session!.hostToken!);
  }

  Future<void> requestMic(String? topic) async {
    final session = ref.read(roomSessionProvider).valueOrNull;
    if (session == null) return;
    await client.mic.requestMic(
      session.roomId,
      session.sessionToken,
      topic,
    );
  }

  Future<void> cancelMicRequest() async {
    final session = ref.read(roomSessionProvider).valueOrNull;
    if (session == null) return;
    await client.mic.cancelMicRequest(session.roomId, session.sessionToken);
  }

  Future<void> approveSpeaker(int micRequestId) async {
    final session = ref.read(roomSessionProvider).valueOrNull;
    if (session?.hostToken == null) return;
    await client.mic.approveSpeaker(
      session!.roomId,
      session.hostToken!,
      micRequestId,
    );
  }

  Future<void> endSpeaker(int micRequestId) async {
    final session = ref.read(roomSessionProvider).valueOrNull;
    if (session?.hostToken == null) return;
    await client.mic.endSpeaker(
      session!.roomId,
      session.hostToken!,
      micRequestId,
    );
  }

  Future<void> sendVoiceBurst(Uint8List wavBytes) async {
    final session = ref.read(roomSessionProvider).valueOrNull;
    if (session == null) return;
    await client.mic.sendVoiceBurst(
      session.roomId,
      session.sessionToken,
      ByteData.sublistView(wavBytes),
      'audio/wav',
    );
  }

  Future<void> endRoom() async {
    final session = ref.read(roomSessionProvider).valueOrNull;
    if (session?.hostToken == null) return;
    final summary = await client.room.endRoom(
      session!.roomId,
      session.hostToken!,
    );
    state = state.copyWith(roomState: 'ended', roomSummary: summary);
  }
}
