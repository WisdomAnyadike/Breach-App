// lib/core/network/websocket_service.dart
import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/io.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:my_breach_app/core/storage/secure_storage.dart';
import 'package:my_breach_app/core/constants/api_constants.dart';

class WebsocketService {
  IOWebSocketChannel? _channel;
  StreamController<Map<String, dynamic>>? _eventsController;
  StreamController<bool>? _connectionController;

  /// Stream of parsed events (Map) from the server.
  Stream<Map<String, dynamic>> get eventsStream {
    _eventsController ??= StreamController<Map<String, dynamic>>.broadcast();
    return _eventsController!.stream;
  }

  /// Stream of connection boolean states.
  Stream<bool> get connectionStateStream {
    _connectionController ??= StreamController<bool>.broadcast();
    return _connectionController!.stream;
  }

  bool get isConnected => _channel != null;

  /// Connect (idempotent). Throws on unrecoverable error so callers can show a message.
  Future<void> connect() async {
    if (isConnected) return;

    final token = await SecureStorage.readToken();
    if (token == null || token.isEmpty) {
      throw Exception('No token found for websocket authentication.');
    }

    final uri = Uri.parse(ApiConstants.wsUrl);
    final query = {...uri.queryParameters, 'token': token};
    final uriWithToken = uri.replace(queryParameters: query);

    _eventsController ??= StreamController<Map<String, dynamic>>.broadcast();
    _connectionController ??= StreamController<bool>.broadcast();

    try {
      // debug
      // ignore: avoid_print
      print('WebsocketService: connecting to ${uriWithToken.toString()}');

      _channel = IOWebSocketChannel.connect(uriWithToken.toString());

      // notify connected
      _connectionController!.add(true);

      _channel!.stream.listen((message) {
        try {
          if (message == null) return;
          final str = message is String ? message : message.toString();
          final parsed = jsonDecode(str);
          if (parsed is Map<String, dynamic>) {
            _eventsController?.add(parsed);
          } else if (parsed is List) {
            for (final item in parsed) {
              if (item is Map<String, dynamic>) _eventsController?.add(item);
            }
          } else {
            _eventsController?.add({'message': str});
          }
        } catch (e) {
          // non-JSON or parse error -> forward raw message with parseError so UI can show something
          _eventsController?.add(
              {'message': message.toString(), 'parseError': e.toString()});
        }
      }, onDone: () {
        // ignore: avoid_print
        print('WebsocketService: connection closed (onDone).');
        _connectionController?.add(false);
        _channel = null;
      }, onError: (err) {
        // ignore: avoid_print
        print('WebsocketService: stream error: $err');
        _connectionController?.add(false);
        _channel = null;
      }, cancelOnError: true);
    } catch (e) {
      _channel = null;
      _connectionController?.add(false);
      // ignore: avoid_print
      print('WebsocketService: connect failed: $e');
      rethrow;
    }
  }

  void disconnect() {
    try {
      _channel?.sink.close();
    } catch (_) {}
    _channel = null;
    try {
      _eventsController?.close();
    } catch (_) {}
    _eventsController = null;
    try {
      _connectionController?.close();
    } catch (_) {}
    _connectionController = null;
  }
}

/// Riverpod provider that exposes a singleton-ish WebsocketService instance.
///
/// It will be created when first read and disconnected when the provider is disposed.
/// Import this provider where you need the service and use `ref.read/websocketServiceProvider` or `ref.watch`.
final websocketServiceProvider = Provider<WebsocketService>((ref) {
  final svc = WebsocketService();

  // Optional: when the provider is disposed (app termination/hot-restart), disconnect the socket.
  ref.onDispose(() {
    try {
      svc.disconnect();
    } catch (_) {}
  });

  return svc;
});
