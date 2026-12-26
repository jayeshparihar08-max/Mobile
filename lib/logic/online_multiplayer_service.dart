import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

import '../models/ludo_enums.dart';

class OnlineException implements Exception {
  OnlineException(this.message);
  final String message;

  @override
  String toString() => message;
}

class PublicRoomSummary {
  const PublicRoomSummary({
    required this.roomCode,
    required this.mode,
    required this.maxPlayers,
    required this.playerCount,
    required this.hostName,
  });

  factory PublicRoomSummary.fromJson(Map<String, dynamic> json) {
    return PublicRoomSummary(
      roomCode: json['roomCode'] as String,
      mode: (json['mode'] as String) == 'quick'
          ? GameMode.quick
          : GameMode.classic,
      maxPlayers: (json['maxPlayers'] as num).toInt(),
      playerCount: (json['playerCount'] as num).toInt(),
      hostName: json['hostName'] as String? ?? 'Host',
    );
  }

  final String roomCode;
  final GameMode mode;
  final int maxPlayers;
  final int playerCount;
  final String hostName;
}

class OnlineRoomSession {
  const OnlineRoomSession({
    required this.roomCode,
    required this.seatToken,
    required this.playerColor,
    required this.initialState,
    required this.serverBaseUrl,
  });

  final String roomCode;
  final String seatToken;
  final PlayerColor playerColor;
  final Map<String, dynamic> initialState;
  final String serverBaseUrl;
}

class OnlineMultiplayerService {
  OnlineMultiplayerService({
    http.Client? httpClient,
    String? baseUrl,
  })  : _http = httpClient ?? http.Client(),
        _explicitBaseUrl = baseUrl;

  static const String defaultServerUrl =
      'https://ludo-king-server-1000910408722.asia-east1.run.app';

  final http.Client _http;
  final String? _explicitBaseUrl;

  String get baseUrl {
    if (_explicitBaseUrl != null && _explicitBaseUrl.isNotEmpty) {
      return _explicitBaseUrl;
    }
    if (kIsWeb) {
      final host = Uri.base.host;
      if (host.endsWith('.run.app') || host.endsWith('.cloud.run')) {
        return Uri.base.origin;
      }
    }
    return defaultServerUrl;
  }

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<OnlineRoomSession> createRoom({
    required String playerName,
    required int avatarIndex,
    required GameMode mode,
    required int maxPlayers,
    required bool isPublic,
  }) async {
    final resp = await _http.post(
      _uri('/api/rooms'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'playerName': playerName,
        'avatarIndex': avatarIndex,
        'mode': mode.name,
        'maxPlayers': maxPlayers,
        'isPublic': isPublic,
      }),
    );
    return _parseJoinResponse(resp);
  }

  Future<OnlineRoomSession> joinRoom({
    required String roomCode,
    required String playerName,
    required int avatarIndex,
  }) async {
    final cleanCode = roomCode.trim().toUpperCase();
    final resp = await _http.post(
      _uri('/api/rooms/$cleanCode/join'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'playerName': playerName,
        'avatarIndex': avatarIndex,
      }),
    );
    return _parseJoinResponse(resp);
  }

  Future<OnlineRoomSession> quickMatch({
    required String playerName,
    required int avatarIndex,
    required GameMode mode,
    required int maxPlayers,
  }) async {
    final resp = await _http.post(
      _uri('/api/matchmake'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'playerName': playerName,
        'avatarIndex': avatarIndex,
        'mode': mode.name,
        'maxPlayers': maxPlayers,
      }),
    );
    return _parseJoinResponse(resp);
  }

  Future<Map<String, dynamic>> startMatch({
    required String roomCode,
    required String seatToken,
    bool fillBots = true,
  }) async {
    final resp = await _http.post(
      _uri('/api/rooms/${roomCode.trim().toUpperCase()}/start'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'seatToken': seatToken,
        'fillBots': fillBots,
      }),
    );
    final body = _decodeJson(resp);
    if (resp.statusCode >= 400) {
      throw OnlineException(body['error'] as String? ?? 'Could not start match');
    }
    return body['state'] as Map<String, dynamic>;
  }

  Future<List<PublicRoomSummary>> fetchPublicRooms() async {
    final resp = await _http.get(_uri('/api/rooms/public'));
    final body = _decodeJson(resp);
    if (resp.statusCode >= 400) {
      throw OnlineException(body['error'] as String? ?? 'Failed to load rooms');
    }
    final list = (body['rooms'] as List<dynamic>? ?? []);
    return list
        .map((e) => PublicRoomSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  WebSocketChannel connectRoomSocket({
    required String roomCode,
    required String seatToken,
  }) {
    final httpUri = Uri.parse(baseUrl);
    final wsScheme = httpUri.scheme == 'https' ? 'wss' : 'ws';
    final wsUri = httpUri.replace(
      scheme: wsScheme,
      path: '/ws',
      queryParameters: {
        'room': roomCode,
        'seat': seatToken,
      },
    );
    return WebSocketChannel.connect(wsUri);
  }

  OnlineRoomSession _parseJoinResponse(http.Response resp) {
    final body = _decodeJson(resp);
    if (resp.statusCode >= 400) {
      throw OnlineException(body['error'] as String? ?? 'Server error');
    }
    return OnlineRoomSession(
      roomCode: body['roomCode'] as String,
      seatToken: body['seatToken'] as String,
      playerColor: PlayerColor.values.firstWhere(
        (c) => c.name == body['playerColor'],
        orElse: () => PlayerColor.red,
      ),
      initialState: body['state'] as Map<String, dynamic>,
      serverBaseUrl: baseUrl,
    );
  }

  Map<String, dynamic> _decodeJson(http.Response resp) {
    try {
      return jsonDecode(resp.body) as Map<String, dynamic>;
    } catch (_) {
      throw OnlineException('Unexpected server response (${resp.statusCode})');
    }
  }
}
