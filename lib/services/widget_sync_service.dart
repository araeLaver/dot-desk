import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import '../config/app_config.dart';
import '../models/desk_models.dart';

/// Bridges Flutter desk state into native Android AppWidget & iOS WidgetKit storage.
class WidgetSyncService {
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    try {
      await HomeWidget.setAppGroupId(AppConfig.iosAppGroupId);
      _initialized = true;
    } catch (e) {
      debugPrint('WidgetSyncService init skipped: $e');
    }
  }

  Future<bool> pushDeskToHomeWidget(DeskRoomState state) async {
    if (kIsWeb) return false;
    try {
      await initialize();
      final payload = jsonEncode(state.toWidgetPayloadJson());
      await HomeWidget.saveWidgetData<String>(
        AppConfig.widgetPayloadKey,
        payload,
      );
      await HomeWidget.saveWidgetData<String>(
        'dotdesk_title',
        state.isPaired ? '${state.myName} ♥ ${state.partnerName}' : '${state.myName}의 도트책상',
      );
      await HomeWidget.saveWidgetData<String>(
        'dotdesk_note',
        state.lastHeadlineNote,
      );
      await HomeWidget.saveWidgetData<String>(
        'dotdesk_room_code',
        state.roomCode,
      );
      await HomeWidget.saveWidgetData<bool>(
        'dotdesk_is_paired',
        state.isPaired,
      );
      await HomeWidget.saveWidgetData<String>(
        'dotdesk_my_name',
        state.myName,
      );
      await HomeWidget.saveWidgetData<String>(
        'dotdesk_partner_name',
        state.partnerName,
      );
      if (AppConfig.isCloudConfigured) {
        await HomeWidget.saveWidgetData<String>(
          'dotdesk_supabase_url',
          AppConfig.supabaseUrl,
        );
        await HomeWidget.saveWidgetData<String>(
          'dotdesk_supabase_key',
          AppConfig.supabaseAnonKey,
        );
      }
      await HomeWidget.updateWidget(
        androidName: AppConfig.androidWidgetProviderName,
        iOSName: AppConfig.iosWidgetKind,
      );
      return true;
    } catch (e) {
      debugPrint('WidgetSyncService update skipped: $e');
      return false;
    }
  }
}
