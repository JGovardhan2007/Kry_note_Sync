/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'dart:async' as _ida;
import 'dart:typed_data' as _idt;
import 'package:http/http.dart' as _i85jenna;
import 'package:keynote_client/src/protocol/greetings/greeting.dart'
    as _iya9fbql;
import 'package:keynote_client/src/protocol/mic_request.dart' as _il7m2h6l;
import 'package:keynote_client/src/protocol/participant.dart' as _ijolsohe;
import 'package:keynote_client/src/protocol/poll_summary.dart' as _i55397vm;
import 'package:keynote_client/src/protocol/room_event.dart' as _iljzy4y7;
import 'package:keynote_client/src/protocol/room_join_result.dart' as _ihewmpjf;
import 'package:keynote_client/src/protocol/room_preview.dart' as _iyn7r0k1;
import 'package:keynote_client/src/protocol/room_summary.dart' as _ikpy72cc;
import 'package:keynote_client/src/protocol/scene.dart' as _i6lcwwlq;
import 'package:keynote_client/src/protocol/voice_chunk.dart' as _iamc7snd;
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart'
    as _iacc;
import 'package:serverpod_auth_idp_client/serverpod_auth_idp_client.dart'
    as _iaic;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'protocol.dart' as _il2as5qe;

/// By extending [EmailOtpIdpBaseEndpoint], the email identity provider
/// endpoints, including the passwordless sign-in with one-time passwords, are
/// made available on the server and enable the corresponding sign-in widget on
/// the client.
///
/// Extend [EmailIdpBaseEndpoint] instead for the password based sign-in only.
/// {@category Endpoint}
class EndpointEmailIdp extends _iaic.EndpointEmailOtpIdpBase {
  EndpointEmailIdp(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'emailIdp';

  /// Starts a passwordless login by sending a one-time password to [email].
  ///
  /// The code is sent whether or not an account is registered for the email.
  /// If none is, verifying the code lets the user create a new account.
  ///
  /// Always returns a login request ID, which must be passed to
  /// [verifyOtpLoginCode] together with the one-time password.
  ///
  /// Throws an [EmailAccountRequestException] in case of errors, with reason:
  /// - [EmailAccountRequestExceptionReason.policyViolation] if the email is
  ///   not valid.
  /// - [EmailAccountRequestExceptionReason.tooManyAttempts] if too many
  ///   one-time passwords have been requested for the email.
  @override
  _ida.Future<_isc.UuidValue> startOtpLogin({required String email}) =>
      caller.callServerEndpoint<_isc.UuidValue>(
        'emailIdp',
        'startOtpLogin',
        {'email': email},
      );

  /// Verifies a one-time password and returns a token to complete the login.
  ///
  /// If [EmailAccountOtpVerificationResult.accountExists] is `true`, pass the
  /// token to [finishOtpLogin] to sign in. Otherwise, have the user accept the
  /// terms (and optionally set a password if
  /// [EmailAccountOtpVerificationResult.allowPassword] is `true`) and pass it
  /// to [finishOtpRegistration] to create the account.
  ///
  /// Throws an [EmailAccountRequestException] in case of errors, with reason:
  /// - [EmailAccountRequestExceptionReason.expired] if the login request has
  ///   already expired.
  /// - [EmailAccountRequestExceptionReason.tooManyAttempts] if the user has
  ///   made too many attempts to verify the code.
  /// - [EmailAccountRequestExceptionReason.invalid] if no request exists for
  ///   the given [otpLoginRequestId] or [verificationCode] is invalid.
  @override
  _ida.Future<_iaic.EmailAccountOtpVerificationResult> verifyOtpLoginCode({
    required _isc.UuidValue otpLoginRequestId,
    required String verificationCode,
  }) => caller.callServerEndpoint<_iaic.EmailAccountOtpVerificationResult>(
    'emailIdp',
    'verifyOtpLoginCode',
    {
      'otpLoginRequestId': otpLoginRequestId,
      'verificationCode': verificationCode,
    },
  );

  /// Completes a passwordless login for an existing account and returns a new
  /// session.
  ///
  /// Throws an [EmailAccountRequestException] in case of errors, with reason:
  /// - [EmailAccountRequestExceptionReason.expired] if the login request has
  ///   already expired.
  /// - [EmailAccountRequestExceptionReason.invalid] if the [otpLoginToken] is
  ///   invalid or no account exists for the email.
  ///
  /// Throws an [AuthUserBlockedException] if the auth user is blocked.
  @override
  _ida.Future<_iacc.AuthSuccess> finishOtpLogin({
    required String otpLoginToken,
  }) => caller.callServerEndpoint<_iacc.AuthSuccess>(
    'emailIdp',
    'finishOtpLogin',
    {'otpLoginToken': otpLoginToken},
  );

  /// Completes a passwordless login for an email without an account, by
  /// creating a new auth user with a profile and attaching the verified email
  /// to it.
  ///
  /// Must only be called after the user accepted the terms. The [password] is
  /// optional, and may only be set if
  /// [EmailAccountOtpVerificationResult.allowPassword] was `true`.
  ///
  /// Throws an [EmailAccountRequestException] in case of errors, with reason:
  /// - [EmailAccountRequestExceptionReason.expired] if the login request has
  ///   already expired.
  /// - [EmailAccountRequestExceptionReason.policyViolation] if a password is
  ///   given but not allowed, or it does not comply with the password policy.
  /// - [EmailAccountRequestExceptionReason.invalid] if the [otpLoginToken] is
  ///   invalid or an account already exists for the email.
  ///
  /// Returns a session for the newly created user.
  @override
  _ida.Future<_iacc.AuthSuccess> finishOtpRegistration({
    required String otpLoginToken,
    String? password,
  }) => caller.callServerEndpoint<_iacc.AuthSuccess>(
    'emailIdp',
    'finishOtpRegistration',
    {
      'otpLoginToken': otpLoginToken,
      'password': password,
    },
  );

  /// Logs in the user and returns a new session.
  ///
  /// Throws an [EmailAccountLoginException] in case of errors, with reason:
  /// - [EmailAccountLoginExceptionReason.invalidCredentials] if the email or
  ///   password is incorrect.
  /// - [EmailAccountLoginExceptionReason.tooManyAttempts] if there have been
  ///   too many failed login attempts.
  ///
  /// Throws an [AuthUserBlockedException] if the auth user is blocked.
  @override
  _ida.Future<_iacc.AuthSuccess> login({
    required String email,
    required String password,
  }) => caller.callServerEndpoint<_iacc.AuthSuccess>(
    'emailIdp',
    'login',
    {
      'email': email,
      'password': password,
    },
  );

  /// Starts the registration for a new user account with an email-based login
  /// associated to it.
  ///
  /// Upon successful completion of this method, an email will have been
  /// sent to [email] with a verification link, which the user must open to
  /// complete the registration.
  ///
  /// Returns an account request ID, which can be used to complete the
  /// registration. If the email is already registered, the returned ID will not
  /// be valid.
  ///
  /// Throws an [EmailAccountRequestException] with reason
  /// [EmailAccountRequestExceptionReason.tooManyAttempts] if too many
  /// registrations have been started for [email] within the configured
  /// timeframe.
  @override
  _ida.Future<_isc.UuidValue> startRegistration({required String email}) =>
      caller.callServerEndpoint<_isc.UuidValue>(
        'emailIdp',
        'startRegistration',
        {'email': email},
      );

  /// Verifies an account request code and returns a token
  /// that can be used to complete the account creation.
  ///
  /// Throws an [EmailAccountRequestException] in case of errors, with reason:
  /// - [EmailAccountRequestExceptionReason.expired] if the account request has
  ///   already expired.
  /// - [EmailAccountRequestExceptionReason.policyViolation] if the password
  ///   does not comply with the password policy.
  /// - [EmailAccountRequestExceptionReason.invalid] if no request exists
  ///   for the given [accountRequestId] or [verificationCode] is invalid.
  @override
  _ida.Future<String> verifyRegistrationCode({
    required _isc.UuidValue accountRequestId,
    required String verificationCode,
  }) => caller.callServerEndpoint<String>(
    'emailIdp',
    'verifyRegistrationCode',
    {
      'accountRequestId': accountRequestId,
      'verificationCode': verificationCode,
    },
  );

  /// Completes a new account registration, creating a new auth user with a
  /// profile and attaching the given email account to it.
  ///
  /// Throws an [EmailAccountRequestException] in case of errors, with reason:
  /// - [EmailAccountRequestExceptionReason.expired] if the account request has
  ///   already expired.
  /// - [EmailAccountRequestExceptionReason.policyViolation] if the password
  ///   does not comply with the password policy.
  /// - [EmailAccountRequestExceptionReason.invalid] if the [registrationToken]
  ///   is invalid.
  ///
  /// Throws an [AuthUserBlockedException] if the auth user is blocked.
  ///
  /// Returns a session for the newly created user.
  @override
  _ida.Future<_iacc.AuthSuccess> finishRegistration({
    required String registrationToken,
    required String password,
  }) => caller.callServerEndpoint<_iacc.AuthSuccess>(
    'emailIdp',
    'finishRegistration',
    {
      'registrationToken': registrationToken,
      'password': password,
    },
  );

  /// Requests a password reset for [email].
  ///
  /// If the email address is registered, an email with reset instructions will
  /// be send out. If the email is unknown, this method will have no effect.
  ///
  /// Always returns a password reset request ID, which can be used to complete
  /// the reset. If the email is not registered, the returned ID will not be
  /// valid.
  ///
  /// Throws an [EmailAccountPasswordResetException] in case of errors, with reason:
  /// - [EmailAccountPasswordResetExceptionReason.tooManyAttempts] if the user has
  ///   made too many attempts trying to request a password reset.
  ///
  @override
  _ida.Future<_isc.UuidValue> startPasswordReset({required String email}) =>
      caller.callServerEndpoint<_isc.UuidValue>(
        'emailIdp',
        'startPasswordReset',
        {'email': email},
      );

  /// Verifies a password reset code and returns a finishPasswordResetToken
  /// that can be used to finish the password reset.
  ///
  /// Throws an [EmailAccountPasswordResetException] in case of errors, with reason:
  /// - [EmailAccountPasswordResetExceptionReason.expired] if the password reset
  ///   request has already expired.
  /// - [EmailAccountPasswordResetExceptionReason.tooManyAttempts] if the user has
  ///   made too many attempts trying to verify the password reset.
  /// - [EmailAccountPasswordResetExceptionReason.invalid] if no request exists
  ///   for the given [passwordResetRequestId] or [verificationCode] is invalid.
  ///
  /// If multiple steps are required to complete the password reset, this endpoint
  /// should be overridden to return credentials for the next step instead
  /// of the credentials for setting the password.
  @override
  _ida.Future<String> verifyPasswordResetCode({
    required _isc.UuidValue passwordResetRequestId,
    required String verificationCode,
  }) => caller.callServerEndpoint<String>(
    'emailIdp',
    'verifyPasswordResetCode',
    {
      'passwordResetRequestId': passwordResetRequestId,
      'verificationCode': verificationCode,
    },
  );

  /// Completes a password reset request by setting a new password.
  ///
  /// The [verificationCode] returned from [verifyPasswordResetCode] is used to
  /// validate the password reset request.
  ///
  /// Throws an [EmailAccountPasswordResetException] in case of errors, with reason:
  /// - [EmailAccountPasswordResetExceptionReason.expired] if the password reset
  ///   request has already expired.
  /// - [EmailAccountPasswordResetExceptionReason.policyViolation] if the new
  ///   password does not comply with the password policy.
  /// - [EmailAccountPasswordResetExceptionReason.invalid] if no request exists
  ///   for the given [passwordResetRequestId] or [verificationCode] is invalid.
  ///
  /// Throws an [AuthUserBlockedException] if the auth user is blocked.
  @override
  _ida.Future<void> finishPasswordReset({
    required String finishPasswordResetToken,
    required String newPassword,
  }) => caller.callServerEndpoint<void>(
    'emailIdp',
    'finishPasswordReset',
    {
      'finishPasswordResetToken': finishPasswordResetToken,
      'newPassword': newPassword,
    },
  );

  @override
  _ida.Future<bool> hasAccount() => caller.callServerEndpoint<bool>(
    'emailIdp',
    'hasAccount',
    {},
  );
}

/// By extending [RefreshJwtTokensEndpoint], the JWT token refresh endpoint
/// is made available on the server and enables automatic token refresh on the client.
/// {@category Endpoint}
class EndpointJwtRefresh extends _iacc.EndpointRefreshJwtTokens {
  EndpointJwtRefresh(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'jwtRefresh';

  /// Creates a new token pair for the given [refreshToken].
  ///
  /// If [refreshToken] is omitted, cookie-mode web clients fall back to the
  /// configured HttpOnly refresh cookie. When neither source is present this
  /// throws [RefreshTokenNotFoundException], the same public "no usable refresh
  /// credential" exception used for unknown refresh tokens.
  ///
  /// Can throw the following exceptions:
  /// -[RefreshTokenMalformedException]: refresh token is malformed and could
  ///   not be parsed. Not expected to happen for tokens issued by the server.
  /// -[RefreshTokenNotFoundException]: refresh token is unknown to the server.
  ///   Either the token was deleted or generated by a different server.
  /// -[RefreshTokenExpiredException]: refresh token has expired. Will happen
  ///   only if it has not been used within configured `refreshTokenLifetime`.
  /// -[RefreshTokenInvalidSecretException]: refresh token is incorrect, meaning
  ///   it does not refer to the current secret refresh token. This indicates
  ///   either a malfunctioning client or a malicious attempt by someone who has
  ///   obtained the refresh token. In this case the underlying refresh token
  ///   will be deleted, and access to it will expire fully when the last access
  ///   token is elapsed.
  ///
  /// This endpoint is unauthenticated, meaning the client won't include any
  /// authentication information with the call.
  @override
  _ida.Future<_iacc.AuthSuccess> refreshAccessToken({String? refreshToken}) =>
      caller.callServerEndpoint<_iacc.AuthSuccess>(
        'jwtRefresh',
        'refreshAccessToken',
        {'refreshToken': refreshToken},
        authenticated: false,
      );
}

/// Endpoint for the moderated 1-to-1 "Throw the Mic" voice queue.
/// {@category Endpoint}
class EndpointMic extends _isc.EndpointRef {
  EndpointMic(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'mic';

  /// Requests the floor for an attendee in [roomId].
  _ida.Future<_il7m2h6l.MicRequest> requestMic(
    int roomId,
    String sessionToken,
    String? topic,
  ) => caller.callServerEndpoint<_il7m2h6l.MicRequest>(
    'mic',
    'requestMic',
    {
      'roomId': roomId,
      'sessionToken': sessionToken,
      'topic': topic,
    },
  );

  /// Cancels the caller's active mic request in [roomId].
  _ida.Future<void> cancelMicRequest(
    int roomId,
    String sessionToken,
  ) => caller.callServerEndpoint<void>(
    'mic',
    'cancelMicRequest',
    {
      'roomId': roomId,
      'sessionToken': sessionToken,
    },
  );

  /// Approves [micRequestId] as the sole active speaker in [roomId] (host-only).
  /// Any previously approved speaker is automatically marked `done`.
  _ida.Future<void> approveSpeaker(
    int roomId,
    String hostToken,
    int micRequestId,
  ) => caller.callServerEndpoint<void>(
    'mic',
    'approveSpeaker',
    {
      'roomId': roomId,
      'hostToken': hostToken,
      'micRequestId': micRequestId,
    },
  );

  /// Ends [micRequestId]'s turn on the mic (host-only).
  _ida.Future<void> endSpeaker(
    int roomId,
    String hostToken,
    int micRequestId,
  ) => caller.callServerEndpoint<void>(
    'mic',
    'endSpeaker',
    {
      'roomId': roomId,
      'hostToken': hostToken,
      'micRequestId': micRequestId,
    },
  );

  /// Sends a push-to-talk audio burst from the currently `approved` attendee
  /// to the host's laptop audio stream.
  _ida.Future<void> sendVoiceBurst(
    int roomId,
    String sessionToken,
    _idt.ByteData audioBytes,
    String mimeType,
  ) => caller.callServerEndpoint<void>(
    'mic',
    'sendVoiceBurst',
    {
      'roomId': roomId,
      'sessionToken': sessionToken,
      'audioBytes': audioBytes,
      'mimeType': mimeType,
    },
  );

  /// Streams incoming [VoiceChunk] audio bursts to the host laptop (host-only).
  _ida.Stream<_iamc7snd.VoiceChunk> watchHostAudio(
    int roomId,
    String hostToken,
  ) =>
      caller.callStreamingServerEndpoint<
        _ida.Stream<_iamc7snd.VoiceChunk>,
        _iamc7snd.VoiceChunk
      >(
        'mic',
        'watchHostAudio',
        {
          'roomId': roomId,
          'hostToken': hostToken,
        },
        {},
      );
}

/// Endpoint for creating live polls, submitting votes, and broadcasting tallies.
/// {@category Endpoint}
class EndpointPoll extends _isc.EndpointRef {
  EndpointPoll(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'poll';

  /// Creates a new open poll in [roomId] (host-only), closes any prior open
  /// polls, switches the room to the `poll` scene if present, and broadcasts
  /// `pollUpdated`.
  _ida.Future<_i55397vm.PollSummary> createPoll(
    int roomId,
    String hostToken,
    String question,
    List<String> options,
  ) => caller.callServerEndpoint<_i55397vm.PollSummary>(
    'poll',
    'createPoll',
    {
      'roomId': roomId,
      'hostToken': hostToken,
      'question': question,
      'options': options,
    },
  );

  /// Submits or updates a single vote for [pollId] by an authorized
  /// [sessionToken] and broadcasts updated counts.
  _ida.Future<_i55397vm.PollSummary> submitVote(
    int pollId,
    String sessionToken,
    int optionIndex,
  ) => caller.callServerEndpoint<_i55397vm.PollSummary>(
    'poll',
    'submitVote',
    {
      'pollId': pollId,
      'sessionToken': sessionToken,
      'optionIndex': optionIndex,
    },
  );

  /// Closes [pollId] (host-only) and broadcasts final tally.
  _ida.Future<_i55397vm.PollSummary> closePoll(
    int pollId,
    String hostToken,
  ) => caller.callServerEndpoint<_i55397vm.PollSummary>(
    'poll',
    'closePoll',
    {
      'pollId': pollId,
      'hostToken': hostToken,
    },
  );

  /// Returns the latest [PollSummary] for [roomId] for an authorized attendee/host.
  _ida.Future<_i55397vm.PollSummary?> getActivePoll(
    int roomId,
    String sessionToken,
  ) => caller.callServerEndpoint<_i55397vm.PollSummary?>(
    'poll',
    'getActivePoll',
    {
      'roomId': roomId,
      'sessionToken': sessionToken,
    },
  );
}

/// Endpoint for creating, joining, and live-syncing Sync rooms and scenes.
/// {@category Endpoint}
class EndpointRoom extends _isc.EndpointRef {
  EndpointRoom(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'room';

  /// Creates a new Sync room in the `waiting` state, seeds default scenes,
  /// and returns a [RoomJoinResult] containing both `sessionToken` and
  /// `hostToken`. Optionally links to a Main Event room via [parentRoomCode].
  _ida.Future<_ihewmpjf.RoomJoinResult> createRoom(
    String title,
    String hostNickname, {
    String? parentRoomCode,
  }) => caller.callServerEndpoint<_ihewmpjf.RoomJoinResult>(
    'room',
    'createRoom',
    {
      'title': title,
      'hostNickname': hostNickname,
      'parentRoomCode': parentRoomCode,
    },
  );

  /// Lists active Sub-Rooms linked to [mainJoinCode].
  _ida.Future<List<_iyn7r0k1.RoomPreview>> listSubRooms(String mainJoinCode) =>
      caller.callServerEndpoint<List<_iyn7r0k1.RoomPreview>>(
        'room',
        'listSubRooms',
        {'mainJoinCode': mainJoinCode},
      );

  /// Returns a public invitation preview for a non-ended room by [joinCode]
  /// without adding a participant yet (used for Accept / Decline invitation).
  _ida.Future<_iyn7r0k1.RoomPreview> getRoomPreview(String joinCode) =>
      caller.callServerEndpoint<_iyn7r0k1.RoomPreview>(
        'room',
        'getRoomPreview',
        {'joinCode': joinCode},
      );

  /// Joins an existing non-ended room by its 4-digit [joinCode] and [nickname].
  /// Never exposes `hostToken`. Broadcasts updated participant count.
  _ida.Future<_ihewmpjf.RoomJoinResult> joinRoom(
    String joinCode,
    String nickname,
  ) => caller.callServerEndpoint<_ihewmpjf.RoomJoinResult>(
    'room',
    'joinRoom',
    {
      'joinCode': joinCode,
      'nickname': nickname,
    },
  );

  /// Returns the current room state and participant count for an authorized
  /// [sessionToken] belonging to [roomId].
  _ida.Future<_ihewmpjf.RoomJoinResult> getRoomState(
    int roomId,
    String sessionToken,
  ) => caller.callServerEndpoint<_ihewmpjf.RoomJoinResult>(
    'room',
    'getRoomState',
    {
      'roomId': roomId,
      'sessionToken': sessionToken,
    },
  );

  /// Returns all scenes for [roomId] ordered by `sortOrder`.
  _ida.Future<List<_i6lcwwlq.Scene>> getScenes(
    int roomId,
    String sessionToken,
  ) => caller.callServerEndpoint<List<_i6lcwwlq.Scene>>(
    'room',
    'getScenes',
    {
      'roomId': roomId,
      'sessionToken': sessionToken,
    },
  );

  /// Creates or updates a scene for [roomId] (host-only).
  _ida.Future<_i6lcwwlq.Scene> upsertScene(
    int roomId,
    String hostToken,
    _i6lcwwlq.Scene scene,
  ) => caller.callServerEndpoint<_i6lcwwlq.Scene>(
    'room',
    'upsertScene',
    {
      'roomId': roomId,
      'hostToken': hostToken,
      'scene': scene,
    },
  );

  /// Reorders scenes in [roomId] according to [sceneIds] (host-only).
  _ida.Future<List<_i6lcwwlq.Scene>> reorderScenes(
    int roomId,
    String hostToken,
    List<int> sceneIds,
  ) => caller.callServerEndpoint<List<_i6lcwwlq.Scene>>(
    'room',
    'reorderScenes',
    {
      'roomId': roomId,
      'hostToken': hostToken,
      'sceneIds': sceneIds,
    },
  );

  /// Returns all participants in [roomId] for the host dashboard, masking
  /// `sessionToken` so private tokens are never exposed.
  _ida.Future<List<_ijolsohe.Participant>> getParticipants(
    int roomId,
    String hostToken,
  ) => caller.callServerEndpoint<List<_ijolsohe.Participant>>(
    'room',
    'getParticipants',
    {
      'roomId': roomId,
      'hostToken': hostToken,
    },
  );

  /// Uses Gemini AI (with a deterministic fallback) to generate and save a
  /// validated interactive SYNC scene from a natural-language [prompt].
  _ida.Future<_i6lcwwlq.Scene> generateSceneWithAi(
    int roomId,
    String hostToken,
    String prompt,
  ) => caller.callServerEndpoint<_i6lcwwlq.Scene>(
    'room',
    'generateSceneWithAi',
    {
      'roomId': roomId,
      'hostToken': hostToken,
      'prompt': prompt,
    },
  );

  /// Extracts 3D extruded buildings/rooms and a walkable route from an uploaded
  /// map/floor-plan image using Gemini Vision.
  _ida.Future<String> generate3dMapFromImage(
    int roomId,
    String hostToken,
    String imageBase64,
    String startLabel,
    String endLabel,
  ) => caller.callServerEndpoint<String>(
    'room',
    'generate3dMapFromImage',
    {
      'roomId': roomId,
      'hostToken': hostToken,
      'imageBase64': imageBase64,
      'startLabel': startLabel,
      'endLabel': endLabel,
    },
  );

  /// Transitions the room from `waiting` to `live` and activates [sceneId]
  /// (or the first scene if omitted).
  _ida.Future<void> startRoom(
    int roomId,
    String hostToken,
    int? sceneId,
  ) => caller.callServerEndpoint<void>(
    'room',
    'startRoom',
    {
      'roomId': roomId,
      'hostToken': hostToken,
      'sceneId': sceneId,
    },
  );

  /// Switches the active scene for all connected devices in [roomId] (host-only).
  /// Automatically promotes a `waiting` room to `live`.
  _ida.Future<void> switchScene(
    int roomId,
    String hostToken,
    int sceneId,
  ) => caller.callServerEndpoint<void>(
    'room',
    'switchScene',
    {
      'roomId': roomId,
      'hostToken': hostToken,
      'sceneId': sceneId,
    },
  );

  /// Broadcasts an urgent alert banner to all connected devices in [roomId].
  _ida.Future<void> pushUrgentAlert(
    int roomId,
    String hostToken,
    String message,
  ) => caller.callServerEndpoint<void>(
    'room',
    'pushUrgentAlert',
    {
      'roomId': roomId,
      'hostToken': hostToken,
      'message': message,
    },
  );

  /// Updates an attendee's preferred display language (`en`, `te`, `hi`).
  _ida.Future<void> setPreferredLanguage(
    int roomId,
    String sessionToken,
    String language,
  ) => caller.callServerEndpoint<void>(
    'room',
    'setPreferredLanguage',
    {
      'roomId': roomId,
      'sessionToken': sessionToken,
      'language': language,
    },
  );

  /// Rotates the 30-second proof-of-presence check-in token (host-only).
  _ida.Future<_iljzy4y7.RoomEvent> rotateCheckInToken(
    int roomId,
    String hostToken,
  ) => caller.callServerEndpoint<_iljzy4y7.RoomEvent>(
    'room',
    'rotateCheckInToken',
    {
      'roomId': roomId,
      'hostToken': hostToken,
    },
  );

  /// Validates a rotating proof-of-presence check-in [token] for [roomId].
  _ida.Future<bool> submitCheckIn(
    int roomId,
    String sessionToken,
    String token,
  ) => caller.callServerEndpoint<bool>(
    'room',
    'submitCheckIn',
    {
      'roomId': roomId,
      'sessionToken': sessionToken,
      'token': token,
    },
  );

  /// Streams real-time [RoomEvent] updates for [roomId].
  /// Immediately yields a full `snapshot` from PostgreSQL so late joiners
  /// land on the exact active scene.
  _ida.Stream<_iljzy4y7.RoomEvent> watchRoom(
    int roomId,
    String sessionToken,
  ) =>
      caller.callStreamingServerEndpoint<
        _ida.Stream<_iljzy4y7.RoomEvent>,
        _iljzy4y7.RoomEvent
      >(
        'room',
        'watchRoom',
        {
          'roomId': roomId,
          'sessionToken': sessionToken,
        },
        {},
      );

  /// Ends the room session (host-only), closes any open polls and active mic
  /// requests, and broadcasts `roomEnded` with a [RoomSummary] to all clients.
  _ida.Future<_ikpy72cc.RoomSummary> endRoom(
    int roomId,
    String hostToken,
  ) => caller.callServerEndpoint<_ikpy72cc.RoomSummary>(
    'room',
    'endRoom',
    {
      'roomId': roomId,
      'hostToken': hostToken,
    },
  );

  /// Returns the [RoomSummary] for [roomId] for any authorized participant.
  _ida.Future<_ikpy72cc.RoomSummary> getRoomSummary(
    int roomId,
    String sessionToken,
  ) => caller.callServerEndpoint<_ikpy72cc.RoomSummary>(
    'room',
    'getRoomSummary',
    {
      'roomId': roomId,
      'sessionToken': sessionToken,
    },
  );
}

/// This is an example endpoint that returns a greeting message through
/// its [hello] method.
/// {@category Endpoint}
class EndpointGreeting extends _isc.EndpointRef {
  EndpointGreeting(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'greeting';

  /// Returns a personalized greeting message: "Hello {name}".
  _ida.Future<_iya9fbql.Greeting> hello(String name) =>
      caller.callServerEndpoint<_iya9fbql.Greeting>(
        'greeting',
        'hello',
        {'name': name},
      );
}

class Modules {
  Modules(Client client) : _client = client;

  final Client _client;

  late final _iaic.Caller serverpod_auth_idp = _iaic.Caller(_client);

  late final _iacc.Caller serverpod_auth_core = _iacc.Caller(_client);
}

class Client extends _isc.ServerpodClientShared {
  Client(
    String host, {
    dynamic securityContext,
    Duration? streamingConnectionTimeout,
    Duration? connectionTimeout,
    Function(
      _isc.MethodCallContext,
      Object,
      StackTrace,
    )?
    onFailedCall,
    Function(_isc.MethodCallContext)? onSucceededCall,
    bool? disconnectStreamsOnLostInternetConnection,
    _i85jenna.Client? httpClientOverride,
  }) : super(
         host,
         _il2as5qe.Protocol(),
         securityContext: securityContext,
         streamingConnectionTimeout: streamingConnectionTimeout,
         connectionTimeout: connectionTimeout,
         onFailedCall: onFailedCall,
         onSucceededCall: onSucceededCall,
         disconnectStreamsOnLostInternetConnection:
             disconnectStreamsOnLostInternetConnection,
         httpClientOverride: httpClientOverride,
       );

  late final EndpointEmailIdp emailIdp = EndpointEmailIdp(this);

  late final EndpointJwtRefresh jwtRefresh = EndpointJwtRefresh(this);

  late final EndpointMic mic = EndpointMic(this);

  late final EndpointPoll poll = EndpointPoll(this);

  late final EndpointRoom room = EndpointRoom(this);

  late final EndpointGreeting greeting = EndpointGreeting(this);

  late final Modules modules = Modules(this);

  @override
  Map<String, _isc.EndpointRef> get endpointRefLookup => {
    'emailIdp': emailIdp,
    'jwtRefresh': jwtRefresh,
    'mic': mic,
    'poll': poll,
    'room': room,
    'greeting': greeting,
  };

  @override
  Map<String, _isc.ModuleEndpointCaller> get moduleLookup => {
    'serverpod_auth_idp': modules.serverpod_auth_idp,
    'serverpod_auth_core': modules.serverpod_auth_core,
  };
}
