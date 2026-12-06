/// Application configuration for DotDesk.
///
/// Pass Supabase credentials at build/run time to activate live multi-device
/// realtime sync across Android and iOS:
/// ```bash
/// flutter run \
///   --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
///   --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
/// ```
/// Without these defines, the app runs seamlessly in Local + Demo Partner mode
/// so users and store reviewers can use every feature immediately with zero setup.
class AppConfig {
  const AppConfig._();

  static const String appName = '도트책상';
  static const String appEnglishName = 'DotDesk';
  static const String appVersion = '1.0.0';

  /// Must match the App Group configured in Xcode for both Runner & DotDeskWidget.
  static const String iosAppGroupId = 'group.com.dotdesk.dotDesk';

  /// Must match the Swift WidgetKit `kind` in `DotDeskWidget.swift`.
  static const String iosWidgetKind = 'DotDeskWidget';

  /// Must match the Kotlin AppWidgetProvider class name in AndroidManifest.xml.
  static const String androidWidgetProviderName = 'DotDeskWidgetProvider';

  /// Shared key read by both Android AppWidgetProvider and iOS WidgetKit.
  static const String widgetPayloadKey = 'dotdesk_widget_payload';

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static bool get isCloudConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
