import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/app_config.dart';
import '../models/desk_models.dart';

/// Real-time multi-device sync via Supabase Postgres + Realtime.
///
/// Automatically stays dormant when `SUPABASE_URL` / `SUPABASE_ANON_KEY` are not
/// configured, letting the app work 100% locally without errors.
class CloudSyncService {
  static const String _tableName = 'desk_rooms';

  bool _initialized = false;
  RealtimeChannel? _channel;
  String? _subscribedRoomCode;

  bool get isAvailable => _initialized && AppConfig.isCloudConfigured;

  Future<void> initialize() async {
    if (_initialized || !AppConfig.isCloudConfigured) return;
    try {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        publishableKey: AppConfig.supabaseAnonKey,
      );
      _initialized = true;
    } catch (e) {
      debugPrint('CloudSyncService init failed: $e');
      _initialized = false;
    }
  }

  SupabaseClient get _client => Supabase.instance.client;

  Future<void> pushRoomState(DeskRoomState state) async {
    if (!isAvailable) return;
    try {
      await _client.from(_tableName).upsert({
        'room_code': state.roomCode,
        'state_json': state.toJson(),
        'updated_by': state.deviceId,
        'updated_at': state.updatedAt.toUtc().toIso8601String(),
      }, onConflict: 'room_code');
    } catch (e) {
      debugPrint('CloudSyncService push failed: $e');
    }
  }

  Future<DeskRoomState?> fetchRoomState(String roomCode) async {
    if (!isAvailable) return null;
    try {
      final row = await _client
          .from(_tableName)
          .select('state_json')
          .eq('room_code', roomCode)
          .maybeSingle();
      if (row == null || row['state_json'] == null) return null;
      return DeskRoomState.fromJson(
        Map<String, dynamic>.from(row['state_json'] as Map),
      );
    } catch (e) {
      debugPrint('CloudSyncService fetch failed: $e');
      return null;
    }
  }

  Future<void> subscribeRoom({
    required String roomCode,
    required String localDeviceId,
    required void Function(DeskRoomState remoteState) onRemoteUpdate,
  }) async {
    if (!isAvailable) return;
    if (_subscribedRoomCode == roomCode && _channel != null) return;

    await unsubscribe();
    _subscribedRoomCode = roomCode;

    try {
      _channel = _client
          .channel('desk_room_$roomCode')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: _tableName,
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'room_code',
              value: roomCode,
            ),
            callback: (payload) {
              final record = payload.newRecord;
              if (record.isEmpty) return;
              final updatedBy = record['updated_by'] as String?;
              if (updatedBy == localDeviceId) return;
              final rawJson = record['state_json'];
              if (rawJson is Map) {
                try {
                  final remoteState = DeskRoomState.fromJson(
                    Map<String, dynamic>.from(rawJson),
                  );
                  onRemoteUpdate(remoteState);
                } catch (e) {
                  debugPrint('CloudSyncService decode failed: $e');
                }
              }
            },
          )
          .subscribe();
    } catch (e) {
      debugPrint('CloudSyncService subscribe failed: $e');
    }
  }

  Future<void> unsubscribe() async {
    if (_channel != null) {
      try {
        await _client.removeChannel(_channel!);
      } catch (_) {}
      _channel = null;
      _subscribedRoomCode = null;
    }
  }
}
