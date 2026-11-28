import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:dart_pusher_channels/dart_pusher_channels.dart';
import 'package:workmate/core/%20services/logger_service.dart';
import '../../config/app_config.dart';
import '../../domain/model/realtime_connection_status.dart';
import '../exception/app_exception.dart';
import 'constant/realtime_api_constant.dart';
import 'dio_client.dart';
import 'dto/realtime/socket_event.dart';

class SocketClient {
  final DioClient _dioClient;
  PusherChannelsClient? _client;
  PrivateChannel? _channel;
  final List<StreamSubscription<dynamic>> _subs = [];
  final _events = StreamController<SocketEvent>.broadcast();
  final _status = StreamController<RealtimeConnectionStatus>.broadcast();
  final _errors = StreamController<AppException>.broadcast();

  Future<void> _tail = Future.value();
  RealtimeConnectionStatus _currentStatus =
      RealtimeConnectionStatus.disconnected;
  bool _disposed = false;
  int? _userId;

  SocketClient(this._dioClient);

  Stream<SocketEvent> get events => _events.stream;
  Stream<RealtimeConnectionStatus> get connectionStatus => _status.stream;
  Stream<AppException> get errors => _errors.stream;
  RealtimeConnectionStatus get currentStatus => _currentStatus;
  Stream<void> get onConnected => _status.stream
      .where((s) => s == RealtimeConnectionStatus.connected)
      .map((_) {});

  Future<void> connect({required int userId}) =>
      _enqueue(() => _connect(userId));

  Future<void> disconnect() => _enqueue(_disconnect);

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await disconnect();
    await _events.close();
    await _status.close();
    await _errors.close();
  }

  Future<T> _enqueue<T>(Future<T> Function() operation) {
    final result = _tail.then((_) => operation());
    _tail = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  Future<void> _connect(int userId) async {
    if (_disposed) {
      throw const UnknownException(message: 'Socket client has been disposed');
    }
    if (_userId == userId) return;
    if (_userId != null) await _disconnect(); // a different user was connected

    _emitStatus(RealtimeConnectionStatus.connecting);

    try {
      // Reverb is Pusher-protocol compatible but lives on our own host:
      // wss://{REVERB_HOST}:{REVERB_PORT}/app/{REVERB_APP_KEY}
      final client = PusherChannelsClient.websocket(
        options: PusherChannelsOptions.fromHost(
          scheme: 'wss',
          host: AppConfig.reverbHost,
          port: AppConfig.reverbPort,
          key: AppConfig.reverbAppKey,
          shouldSupplyMetadataQueries: true,
          metadata: PusherChannelsOptionsMetadata.byDefault(),
        ),
        connectionErrorHandler: (exception, trace, refresh) {
          logger.e(
            'Socket connection error',
            error: exception,
            stackTrace: trace,
          );
          _emitStatus(RealtimeConnectionStatus.reconnecting);
          refresh();
        },
      );

      final channel = client.privateChannel(
        _channelFor(userId),
        authorizationDelegate: _ChannelAuthDelegate(
          authorize: _authorize,
          onFailed: (e, st) =>
              _emitError(UnknownException(message: 'Subscription failed: $e')),
        ),
      );

      _subs
        ..add(client.lifecycleStream.listen((s) => _emitStatus(_mapStatus(s))))
        // Re-subscribe on every (re)connect.
        ..add(
          client.onConnectionEstablished.listen(
            (_) => channel.subscribeIfNotUnsubscribed(),
          ),
        )
        ..add(
          client.pusherErrorEventStream.listen(
            (e) => _emitError(
              NetworkException(message: '${e.rootObject['data']}'),
            ),
            onError: (_) {},
          ),
        )
        ..add(channel.bindToAll().listen(_onEvent));

      _client = client;
      _channel = channel;
      _userId = userId;

      unawaited(client.connect());
    } catch (e, st) {
      logger.e('Socket connect failed', error: e, stackTrace: st);
      await _teardown();
      _userId = null;
      _emitStatus(RealtimeConnectionStatus.failed);
      if (e is AppException) rethrow;
      throw const NetworkException(
        message: 'Could not connect to the real-time server',
      );
    }
  }

  Future<void> _disconnect() async {
    _userId = null;
    await _teardown();
    _emitStatus(RealtimeConnectionStatus.disconnected);
  }

  Future<void> _teardown() async {
    for (final sub in _subs) {
      await sub.cancel();
    }
    _subs.clear();
    try {
      _channel?.unsubscribe();
    } catch (_) {}
    try {
      _client?.dispose();
    } catch (_) {}
    _channel = null;
    _client = null;
  }

  Future<Map<String, dynamic>> _authorize(
    String channelName,
    String socketId,
  ) async {
    try {
      final response = await _dioClient.post(
        RealtimeApiConstant.realtimeAuthorize,
        data: {'socket_id': socketId, 'channel_name': channelName},
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      return Map<String, dynamic>.from(response.data as Map);
    } on AppException catch (e) {
      _emitError(e);
      rethrow; // the plugin must know the authorization failed
    }
  }

  void _onEvent(ChannelReadEvent event) {
    final name = event.rootObject['event']?.toString() ?? '';
    if (name.startsWith('pusher')) return;
    try {
      final raw = event.rootObject['data'];
      final decoded = raw is String ? jsonDecode(raw) : raw;
      _emitEvent(
        SocketEvent(
          name: name,
          data: Map<String, dynamic>.from(decoded as Map),
        ),
      );
    } catch (e) {
      logger.e('Dropped malformed socket event $name', error: e);
    }
  }

  void _emitStatus(RealtimeConnectionStatus status) {
    _currentStatus = status;
    if (!_status.isClosed) _status.add(status);
  }

  void _emitError(AppException error) {
    if (!_errors.isClosed) _errors.add(error);
  }

  void _emitEvent(SocketEvent event) {
    if (!_events.isClosed) _events.add(event);
  }

  RealtimeConnectionStatus _mapStatus(
    PusherChannelsClientLifeCycleState state,
  ) => switch (state) {
    PusherChannelsClientLifeCycleState.establishedConnection =>
      RealtimeConnectionStatus.connected,
    PusherChannelsClientLifeCycleState.pendingConnection =>
      RealtimeConnectionStatus.connecting,
    PusherChannelsClientLifeCycleState.reconnecting ||
    PusherChannelsClientLifeCycleState.connectionError =>
      RealtimeConnectionStatus.reconnecting,
    _ => RealtimeConnectionStatus.disconnected,
  };

  String _channelFor(int userId) => 'private-users.$userId';
}

class _ChannelAuthDelegate
    implements
        EndpointAuthorizableChannelAuthorizationDelegate<
          PrivateChannelAuthorizationData
        > {
  final Future<Map<String, dynamic>> Function(
    String channelName,
    String socketId,
  )
  authorize;
  final EndpointAuthFailedCallback onFailed;

  const _ChannelAuthDelegate({required this.authorize, required this.onFailed});

  @override
  EndpointAuthFailedCallback? get onAuthFailed => onFailed;

  @override
  Future<PrivateChannelAuthorizationData> authorizationData(
    String socketId,
    String channelName,
  ) async {
    final json = await authorize(channelName, socketId);
    return PrivateChannelAuthorizationData(authKey: json['auth'] as String);
  }
}
