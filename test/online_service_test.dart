import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ludo_king/logic/online_multiplayer_service.dart';
import 'package:ludo_king/models/ludo_enums.dart';

void main() {
  test('OnlineMultiplayerService creates room and parses session', () async {
    final mockClient = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/rooms');
      return http.Response(
        jsonEncode({
          'roomCode': 'AB12CD',
          'seatToken': 'token-123',
          'playerColor': 'red',
          'state': {
            'roomCode': 'AB12CD',
            'mode': 'classic',
            'status': 'waiting',
            'phase': 'waitingForRoll',
            'hostColor': 'red',
            'players': [],
          },
        }),
        201,
      );
    });

    final service = OnlineMultiplayerService(
      httpClient: mockClient,
      baseUrl: 'https://example.run.app',
    );

    final session = await service.createRoom(
      playerName: 'Jay',
      avatarIndex: 0,
      mode: GameMode.classic,
      maxPlayers: 4,
      isPublic: false,
    );

    expect(session.roomCode, 'AB12CD');
    expect(session.seatToken, 'token-123');
    expect(session.playerColor, PlayerColor.red);
  });

  test('OnlineMultiplayerService surfaces server error messages', () async {
    final mockClient = MockClient((request) async {
      return http.Response(
        jsonEncode({'error': 'Room not found'}),
        404,
      );
    });

    final service = OnlineMultiplayerService(
      httpClient: mockClient,
      baseUrl: 'https://example.run.app',
    );

    expect(
      () => service.joinRoom(
        roomCode: 'XXXXXX',
        playerName: 'Jay',
        avatarIndex: 0,
      ),
      throwsA(isA<OnlineException>()),
    );
  });
}
