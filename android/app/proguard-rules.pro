# Keep DotDesk native Home Screen Widget Provider & home_widget bridge
-keep class com.dotdesk.dot_desk.DotDeskWidgetProvider { *; }
-keep class es.antonborri.home_widget.** { *; }

# Keep Flutter & AndroidX AppWidget runtime reflection hooks
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-dontwarn io.flutter.embedding.**
