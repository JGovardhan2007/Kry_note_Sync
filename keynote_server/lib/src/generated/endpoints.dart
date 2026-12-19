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
import 'dart:typed_data' as _idt;
import 'package:keynote_server/src/generated/scene.dart' as _i09at1lx;
import 'package:serverpod/serverpod.dart' as _is;
import 'package:serverpod_auth_core_server/serverpod_auth_core_server.dart'
    as _iacs;
import 'package:serverpod_auth_idp_server/serverpod_auth_idp_server.dart'
    as _iais;
import '../auth/email_idp_endpoint.dart' as _iuc1hd5t;
import '../auth/jwt_refresh_endpoint.dart' as _inwq3ztq;
import '../endpoints/mic_endpoint.dart' as _irzr54c8;
import '../endpoints/poll_endpoint.dart' as _ip1ycqqu;
import '../endpoints/room_endpoint.dart' as _io7erjyw;
import '../greetings/greeting_endpoint.dart' as _il624ik7;

class Endpoints extends _is.EndpointDispatch {
  @override
  void initializeEndpoints(_is.Server server) {
    initializeOwnEndpoints(server);
    modules['serverpod_auth_idp'] = _iais.Endpoints()
      ..initializeOwnEndpoints(server);
    modules['serverpod_auth_core'] = _iacs.Endpoints()
      ..initializeOwnEndpoints(server);
  }

  @override
  void initializeOwnEndpoints(_is.Server server) {
    var endpoints = <String, _is.Endpoint>{
      'emailIdp': _iuc1hd5t.EmailIdpEndpoint()
        ..initialize(
          server,
          'emailIdp',
          null,
        ),
      'jwtRefresh': _inwq3ztq.JwtRefreshEndpoint()
        ..initialize(
          server,
          'jwtRefresh',
          null,
        ),
      'mic': _irzr54c8.MicEndpoint()
        ..initialize(
          server,
          'mic',
          null,
        ),
      'poll': _ip1ycqqu.PollEndpoint()
        ..initialize(
          server,
          'poll',
          null,
        ),
      'room': _io7erjyw.RoomEndpoint()
        ..initialize(
          server,
          'room',
          null,
        ),
      'greeting': _il624ik7.GreetingEndpoint()
        ..initialize(
          server,
          'greeting',
          null,
        ),
    };
    connectors['emailIdp'] = _is.EndpointConnector(
      name: 'emailIdp',
      endpoint: endpoints['emailIdp']!,
      methodConnectors: {
        'startOtpLogin': _is.MethodConnector(
          name: 'startOtpLogin',
          params: {
            'email': _is.ParameterDescription(
              name: 'email',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['emailIdp'] as _iuc1hd5t.EmailIdpEndpoint)
                  .startOtpLogin(
                    session,
                    email: params['email'],
                  ),
        ),
        'verifyOtpLoginCode': _is.MethodConnector(
          name: 'verifyOtpLoginCode',
          params: {
            'otpLoginRequestId': _is.ParameterDescription(
              name: 'otpLoginRequestId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'verificationCode': _is.ParameterDescription(
              name: 'verificationCode',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['emailIdp'] as _iuc1hd5t.EmailIdpEndpoint)
                  .verifyOtpLoginCode(
                    session,
                    otpLoginRequestId: params['otpLoginRequestId'],
                    verificationCode: params['verificationCode'],
                  ),
        ),
        'finishOtpLogin': _is.MethodConnector(
          name: 'finishOtpLogin',
          params: {
            'otpLoginToken': _is.ParameterDescription(
              name: 'otpLoginToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['emailIdp'] as _iuc1hd5t.EmailIdpEndpoint)
                  .finishOtpLogin(
                    session,
                    otpLoginToken: params['otpLoginToken'],
                  ),
        ),
        'finishOtpRegistration': _is.MethodConnector(
          name: 'finishOtpRegistration',
          params: {
            'otpLoginToken': _is.ParameterDescription(
              name: 'otpLoginToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'password': _is.ParameterDescription(
              name: 'password',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['emailIdp'] as _iuc1hd5t.EmailIdpEndpoint)
                  .finishOtpRegistration(
                    session,
                    otpLoginToken: params['otpLoginToken'],
                    password: params['password'],
                  ),
        ),
        'login': _is.MethodConnector(
          name: 'login',
          params: {
            'email': _is.ParameterDescription(
              name: 'email',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'password': _is.ParameterDescription(
              name: 'password',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['emailIdp'] as _iuc1hd5t.EmailIdpEndpoint).login(
                    session,
                    email: params['email'],
                    password: params['password'],
                  ),
        ),
        'startRegistration': _is.MethodConnector(
          name: 'startRegistration',
          params: {
            'email': _is.ParameterDescription(
              name: 'email',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['emailIdp'] as _iuc1hd5t.EmailIdpEndpoint)
                  .startRegistration(
                    session,
                    email: params['email'],
                  ),
        ),
        'verifyRegistrationCode': _is.MethodConnector(
          name: 'verifyRegistrationCode',
          params: {
            'accountRequestId': _is.ParameterDescription(
              name: 'accountRequestId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'verificationCode': _is.ParameterDescription(
              name: 'verificationCode',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['emailIdp'] as _iuc1hd5t.EmailIdpEndpoint)
                  .verifyRegistrationCode(
                    session,
                    accountRequestId: params['accountRequestId'],
                    verificationCode: params['verificationCode'],
                  ),
        ),
        'finishRegistration': _is.MethodConnector(
          name: 'finishRegistration',
          params: {
            'registrationToken': _is.ParameterDescription(
              name: 'registrationToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'password': _is.ParameterDescription(
              name: 'password',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['emailIdp'] as _iuc1hd5t.EmailIdpEndpoint)
                  .finishRegistration(
                    session,
                    registrationToken: params['registrationToken'],
                    password: params['password'],
                  ),
        ),
        'startPasswordReset': _is.MethodConnector(
          name: 'startPasswordReset',
          params: {
            'email': _is.ParameterDescription(
              name: 'email',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['emailIdp'] as _iuc1hd5t.EmailIdpEndpoint)
                  .startPasswordReset(
                    session,
                    email: params['email'],
                  ),
        ),
        'verifyPasswordResetCode': _is.MethodConnector(
          name: 'verifyPasswordResetCode',
          params: {
            'passwordResetRequestId': _is.ParameterDescription(
              name: 'passwordResetRequestId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'verificationCode': _is.ParameterDescription(
              name: 'verificationCode',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['emailIdp'] as _iuc1hd5t.EmailIdpEndpoint)
                  .verifyPasswordResetCode(
                    session,
                    passwordResetRequestId: params['passwordResetRequestId'],
                    verificationCode: params['verificationCode'],
                  ),
        ),
        'finishPasswordReset': _is.MethodConnector(
          name: 'finishPasswordReset',
          params: {
            'finishPasswordResetToken': _is.ParameterDescription(
              name: 'finishPasswordResetToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'newPassword': _is.ParameterDescription(
              name: 'newPassword',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['emailIdp'] as _iuc1hd5t.EmailIdpEndpoint)
                  .finishPasswordReset(
                    session,
                    finishPasswordResetToken:
                        params['finishPasswordResetToken'],
                    newPassword: params['newPassword'],
                  ),
        ),
        'hasAccount': _is.MethodConnector(
          name: 'hasAccount',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['emailIdp'] as _iuc1hd5t.EmailIdpEndpoint)
                  .hasAccount(session),
        ),
      },
    );
    connectors['jwtRefresh'] = _is.EndpointConnector(
      name: 'jwtRefresh',
      endpoint: endpoints['jwtRefresh']!,
      methodConnectors: {
        'refreshAccessToken': _is.MethodConnector(
          name: 'refreshAccessToken',
          params: {
            'refreshToken': _is.ParameterDescription(
              name: 'refreshToken',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['jwtRefresh'] as _inwq3ztq.JwtRefreshEndpoint)
                      .refreshAccessToken(
                        session,
                        refreshToken: params['refreshToken'],
                      ),
        ),
      },
    );
    connectors['mic'] = _is.EndpointConnector(
      name: 'mic',
      endpoint: endpoints['mic']!,
      methodConnectors: {
        'requestMic': _is.MethodConnector(
          name: 'requestMic',
          params: {
            'roomId': _is.ParameterDescription(
              name: 'roomId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'sessionToken': _is.ParameterDescription(
              name: 'sessionToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'topic': _is.ParameterDescription(
              name: 'topic',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['mic'] as _irzr54c8.MicEndpoint).requestMic(
                session,
                params['roomId'],
                params['sessionToken'],
                params['topic'],
              ),
        ),
        'cancelMicRequest': _is.MethodConnector(
          name: 'cancelMicRequest',
          params: {
            'roomId': _is.ParameterDescription(
              name: 'roomId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'sessionToken': _is.ParameterDescription(
              name: 'sessionToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['mic'] as _irzr54c8.MicEndpoint).cancelMicRequest(
                    session,
                    params['roomId'],
                    params['sessionToken'],
                  ),
        ),
        'approveSpeaker': _is.MethodConnector(
          name: 'approveSpeaker',
          params: {
            'roomId': _is.ParameterDescription(
              name: 'roomId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'hostToken': _is.ParameterDescription(
              name: 'hostToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'micRequestId': _is.ParameterDescription(
              name: 'micRequestId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['mic'] as _irzr54c8.MicEndpoint).approveSpeaker(
                    session,
                    params['roomId'],
                    params['hostToken'],
                    params['micRequestId'],
                  ),
        ),
        'endSpeaker': _is.MethodConnector(
          name: 'endSpeaker',
          params: {
            'roomId': _is.ParameterDescription(
              name: 'roomId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'hostToken': _is.ParameterDescription(
              name: 'hostToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'micRequestId': _is.ParameterDescription(
              name: 'micRequestId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['mic'] as _irzr54c8.MicEndpoint).endSpeaker(
                session,
                params['roomId'],
                params['hostToken'],
                params['micRequestId'],
              ),
        ),
        'sendVoiceBurst': _is.MethodConnector(
          name: 'sendVoiceBurst',
          params: {
            'roomId': _is.ParameterDescription(
              name: 'roomId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'sessionToken': _is.ParameterDescription(
              name: 'sessionToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'audioBytes': _is.ParameterDescription(
              name: 'audioBytes',
              type: _is.getType<_idt.ByteData>(),
              nullable: false,
            ),
            'mimeType': _is.ParameterDescription(
              name: 'mimeType',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['mic'] as _irzr54c8.MicEndpoint).sendVoiceBurst(
                    session,
                    params['roomId'],
                    params['sessionToken'],
                    params['audioBytes'],
                    params['mimeType'],
                  ),
        ),
        'watchHostAudio': _is.MethodStreamConnector(
          name: 'watchHostAudio',
          params: {
            'roomId': _is.ParameterDescription(
              name: 'roomId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'hostToken': _is.ParameterDescription(
              name: 'hostToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          streamParams: {},
          returnType: _is.MethodStreamReturnType.streamType,
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
                Map<String, Stream> streamParams,
              ) => (endpoints['mic'] as _irzr54c8.MicEndpoint).watchHostAudio(
                session,
                params['roomId'],
                params['hostToken'],
              ),
        ),
      },
    );
    connectors['poll'] = _is.EndpointConnector(
      name: 'poll',
      endpoint: endpoints['poll']!,
      methodConnectors: {
        'createPoll': _is.MethodConnector(
          name: 'createPoll',
          params: {
            'roomId': _is.ParameterDescription(
              name: 'roomId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'hostToken': _is.ParameterDescription(
              name: 'hostToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'question': _is.ParameterDescription(
              name: 'question',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'options': _is.ParameterDescription(
              name: 'options',
              type: _is.getType<List<String>>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['poll'] as _ip1ycqqu.PollEndpoint).createPoll(
                    session,
                    params['roomId'],
                    params['hostToken'],
                    params['question'],
                    params['options'],
                  ),
        ),
        'submitVote': _is.MethodConnector(
          name: 'submitVote',
          params: {
            'pollId': _is.ParameterDescription(
              name: 'pollId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'sessionToken': _is.ParameterDescription(
              name: 'sessionToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'optionIndex': _is.ParameterDescription(
              name: 'optionIndex',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['poll'] as _ip1ycqqu.PollEndpoint).submitVote(
                    session,
                    params['pollId'],
                    params['sessionToken'],
                    params['optionIndex'],
                  ),
        ),
        'closePoll': _is.MethodConnector(
          name: 'closePoll',
          params: {
            'pollId': _is.ParameterDescription(
              name: 'pollId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'hostToken': _is.ParameterDescription(
              name: 'hostToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['poll'] as _ip1ycqqu.PollEndpoint).closePoll(
                    session,
                    params['pollId'],
                    params['hostToken'],
                  ),
        ),
        'getActivePoll': _is.MethodConnector(
          name: 'getActivePoll',
          params: {
            'roomId': _is.ParameterDescription(
              name: 'roomId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'sessionToken': _is.ParameterDescription(
              name: 'sessionToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['poll'] as _ip1ycqqu.PollEndpoint).getActivePoll(
                    session,
                    params['roomId'],
                    params['sessionToken'],
                  ),
        ),
      },
    );
    connectors['room'] = _is.EndpointConnector(
      name: 'room',
      endpoint: endpoints['room']!,
      methodConnectors: {
        'createRoom': _is.MethodConnector(
          name: 'createRoom',
          params: {
            'title': _is.ParameterDescription(
              name: 'title',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'hostNickname': _is.ParameterDescription(
              name: 'hostNickname',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'parentRoomCode': _is.ParameterDescription(
              name: 'parentRoomCode',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['room'] as _io7erjyw.RoomEndpoint).createRoom(
                    session,
                    params['title'],
                    params['hostNickname'],
                    parentRoomCode: params['parentRoomCode'],
                  ),
        ),
        'listSubRooms': _is.MethodConnector(
          name: 'listSubRooms',
          params: {
            'mainJoinCode': _is.ParameterDescription(
              name: 'mainJoinCode',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['room'] as _io7erjyw.RoomEndpoint).listSubRooms(
                    session,
                    params['mainJoinCode'],
                  ),
        ),
        'getRoomPreview': _is.MethodConnector(
          name: 'getRoomPreview',
          params: {
            'joinCode': _is.ParameterDescription(
              name: 'joinCode',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['room'] as _io7erjyw.RoomEndpoint).getRoomPreview(
                    session,
                    params['joinCode'],
                  ),
        ),
        'joinRoom': _is.MethodConnector(
          name: 'joinRoom',
          params: {
            'joinCode': _is.ParameterDescription(
              name: 'joinCode',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'nickname': _is.ParameterDescription(
              name: 'nickname',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['room'] as _io7erjyw.RoomEndpoint).joinRoom(
                session,
                params['joinCode'],
                params['nickname'],
              ),
        ),
        'getRoomState': _is.MethodConnector(
          name: 'getRoomState',
          params: {
            'roomId': _is.ParameterDescription(
              name: 'roomId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'sessionToken': _is.ParameterDescription(
              name: 'sessionToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['room'] as _io7erjyw.RoomEndpoint).getRoomState(
                    session,
                    params['roomId'],
                    params['sessionToken'],
                  ),
        ),
        'getScenes': _is.MethodConnector(
          name: 'getScenes',
          params: {
            'roomId': _is.ParameterDescription(
              name: 'roomId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'sessionToken': _is.ParameterDescription(
              name: 'sessionToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['room'] as _io7erjyw.RoomEndpoint).getScenes(
                    session,
                    params['roomId'],
                    params['sessionToken'],
                  ),
        ),
        'upsertScene': _is.MethodConnector(
          name: 'upsertScene',
          params: {
            'roomId': _is.ParameterDescription(
              name: 'roomId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'hostToken': _is.ParameterDescription(
              name: 'hostToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'scene': _is.ParameterDescription(
              name: 'scene',
              type: _is.getType<_i09at1lx.Scene>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['room'] as _io7erjyw.RoomEndpoint).upsertScene(
                    session,
                    params['roomId'],
                    params['hostToken'],
                    params['scene'],
                  ),
        ),
        'reorderScenes': _is.MethodConnector(
          name: 'reorderScenes',
          params: {
            'roomId': _is.ParameterDescription(
              name: 'roomId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'hostToken': _is.ParameterDescription(
              name: 'hostToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'sceneIds': _is.ParameterDescription(
              name: 'sceneIds',
              type: _is.getType<List<int>>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['room'] as _io7erjyw.RoomEndpoint).reorderScenes(
                    session,
                    params['roomId'],
                    params['hostToken'],
                    params['sceneIds'],
                  ),
        ),
        'getParticipants': _is.MethodConnector(
          name: 'getParticipants',
          params: {
            'roomId': _is.ParameterDescription(
              name: 'roomId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'hostToken': _is.ParameterDescription(
              name: 'hostToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['room'] as _io7erjyw.RoomEndpoint).getParticipants(
                    session,
                    params['roomId'],
                    params['hostToken'],
                  ),
        ),
        'generateSceneWithAi': _is.MethodConnector(
          name: 'generateSceneWithAi',
          params: {
            'roomId': _is.ParameterDescription(
              name: 'roomId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'hostToken': _is.ParameterDescription(
              name: 'hostToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'prompt': _is.ParameterDescription(
              name: 'prompt',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['room'] as _io7erjyw.RoomEndpoint)
                  .generateSceneWithAi(
                    session,
                    params['roomId'],
                    params['hostToken'],
                    params['prompt'],
                  ),
        ),
        'generate3dMapFromImage': _is.MethodConnector(
          name: 'generate3dMapFromImage',
          params: {
            'roomId': _is.ParameterDescription(
              name: 'roomId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'hostToken': _is.ParameterDescription(
              name: 'hostToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'imageBase64': _is.ParameterDescription(
              name: 'imageBase64',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'startLabel': _is.ParameterDescription(
              name: 'startLabel',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'endLabel': _is.ParameterDescription(
              name: 'endLabel',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['room'] as _io7erjyw.RoomEndpoint)
                  .generate3dMapFromImage(
                    session,
                    params['roomId'],
                    params['hostToken'],
                    params['imageBase64'],
                    params['startLabel'],
                    params['endLabel'],
                  ),
        ),
        'startRoom': _is.MethodConnector(
          name: 'startRoom',
          params: {
            'roomId': _is.ParameterDescription(
              name: 'roomId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'hostToken': _is.ParameterDescription(
              name: 'hostToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'sceneId': _is.ParameterDescription(
              name: 'sceneId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['room'] as _io7erjyw.RoomEndpoint).startRoom(
                    session,
                    params['roomId'],
                    params['hostToken'],
                    params['sceneId'],
                  ),
        ),
        'switchScene': _is.MethodConnector(
          name: 'switchScene',
          params: {
            'roomId': _is.ParameterDescription(
              name: 'roomId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'hostToken': _is.ParameterDescription(
              name: 'hostToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'sceneId': _is.ParameterDescription(
              name: 'sceneId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['room'] as _io7erjyw.RoomEndpoint).switchScene(
                    session,
                    params['roomId'],
                    params['hostToken'],
                    params['sceneId'],
                  ),
        ),
        'pushUrgentAlert': _is.MethodConnector(
          name: 'pushUrgentAlert',
          params: {
            'roomId': _is.ParameterDescription(
              name: 'roomId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'hostToken': _is.ParameterDescription(
              name: 'hostToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'message': _is.ParameterDescription(
              name: 'message',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['room'] as _io7erjyw.RoomEndpoint).pushUrgentAlert(
                    session,
                    params['roomId'],
                    params['hostToken'],
                    params['message'],
                  ),
        ),
        'setPreferredLanguage': _is.MethodConnector(
          name: 'setPreferredLanguage',
          params: {
            'roomId': _is.ParameterDescription(
              name: 'roomId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'sessionToken': _is.ParameterDescription(
              name: 'sessionToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'language': _is.ParameterDescription(
              name: 'language',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['room'] as _io7erjyw.RoomEndpoint)
                  .setPreferredLanguage(
                    session,
                    params['roomId'],
                    params['sessionToken'],
                    params['language'],
                  ),
        ),
        'rotateCheckInToken': _is.MethodConnector(
          name: 'rotateCheckInToken',
          params: {
            'roomId': _is.ParameterDescription(
              name: 'roomId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'hostToken': _is.ParameterDescription(
              name: 'hostToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['room'] as _io7erjyw.RoomEndpoint)
                  .rotateCheckInToken(
                    session,
                    params['roomId'],
                    params['hostToken'],
                  ),
        ),
        'submitCheckIn': _is.MethodConnector(
          name: 'submitCheckIn',
          params: {
            'roomId': _is.ParameterDescription(
              name: 'roomId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'sessionToken': _is.ParameterDescription(
              name: 'sessionToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'token': _is.ParameterDescription(
              name: 'token',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['room'] as _io7erjyw.RoomEndpoint).submitCheckIn(
                    session,
                    params['roomId'],
                    params['sessionToken'],
                    params['token'],
                  ),
        ),
        'endRoom': _is.MethodConnector(
          name: 'endRoom',
          params: {
            'roomId': _is.ParameterDescription(
              name: 'roomId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'hostToken': _is.ParameterDescription(
              name: 'hostToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['room'] as _io7erjyw.RoomEndpoint).endRoom(
                session,
                params['roomId'],
                params['hostToken'],
              ),
        ),
        'getRoomSummary': _is.MethodConnector(
          name: 'getRoomSummary',
          params: {
            'roomId': _is.ParameterDescription(
              name: 'roomId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'sessionToken': _is.ParameterDescription(
              name: 'sessionToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['room'] as _io7erjyw.RoomEndpoint).getRoomSummary(
                    session,
                    params['roomId'],
                    params['sessionToken'],
                  ),
        ),
        'watchRoom': _is.MethodStreamConnector(
          name: 'watchRoom',
          params: {
            'roomId': _is.ParameterDescription(
              name: 'roomId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'sessionToken': _is.ParameterDescription(
              name: 'sessionToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          streamParams: {},
          returnType: _is.MethodStreamReturnType.streamType,
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
                Map<String, Stream> streamParams,
              ) => (endpoints['room'] as _io7erjyw.RoomEndpoint).watchRoom(
                session,
                params['roomId'],
                params['sessionToken'],
              ),
        ),
      },
    );
    connectors['greeting'] = _is.EndpointConnector(
      name: 'greeting',
      endpoint: endpoints['greeting']!,
      methodConnectors: {
        'hello': _is.MethodConnector(
          name: 'hello',
          params: {
            'name': _is.ParameterDescription(
              name: 'name',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['greeting'] as _il624ik7.GreetingEndpoint).hello(
                    session,
                    params['name'],
                  ),
        ),
      },
    );
  }
}
