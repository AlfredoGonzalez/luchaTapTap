// ignore_for_file: depend_on_referenced_packages
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucha_tap_tap/services/game_controller.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:url_launcher_platform_interface/link.dart' show LinkDelegate;

import 'game_screen_test.dart' show buttonLabelled, closeApp, pumpApp;

class _FakeLauncher extends UrlLauncherPlatform with MockPlatformInterfaceMixin {
  final List<String> urls = [];
  final List<PreferredLaunchMode> modes = [];

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> canLaunch(String url) async => true;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    urls.add(url);
    modes.add(options.mode);
    return true;
  }
}

void main() {
  const short = Duration(milliseconds: 30);
  late UrlLauncherPlatform previous;
  late _FakeLauncher launcher;

  setUp(() {
    previous = UrlLauncherPlatform.instance;
    launcher = _FakeLauncher();
    UrlLauncherPlatform.instance = launcher;
  });
  tearDown(() => UrlLauncherPlatform.instance = previous);

  testWidgets('rate row shows in Spanish and opens the listing', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('AJUSTES'));
    await tester.pump(short);
    expect(find.text('Califica la app'), findsOneWidget);
    expect(find.text('Cuéntanos qué te parece en Google Play'), findsOneWidget);
    await tester.tap(buttonLabelled('Califica la app'));
    await tester.pump(short);
    expect(launcher.urls, hasLength(1));
    expect(launcher.urls.single, startsWith('https://play.google.com/'));
    expect(launcher.modes.single, PreferredLaunchMode.externalApplication);
    await closeApp(tester);
  });

  testWidgets('rate row shows in English and opens the listing', (tester) async {
    final c = await pumpApp(tester);
    c.read(settingsProvider.notifier).setLanguage('en');
    await tester.pump(short);
    await tester.tap(find.bySemanticsLabel('SETTINGS'));
    await tester.pump(short);
    expect(find.text('Rate the app'), findsOneWidget);
    expect(find.text('Tell us what you think on Google Play'), findsOneWidget);
    await tester.tap(buttonLabelled('Rate the app'));
    await tester.pump(short);
    expect(launcher.urls, hasLength(1));
    expect(launcher.urls.single, c.read(stringsProvider).t('rate_url'));
    await closeApp(tester);
  });

  testWidgets('help row opens the mail app with the studio address', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('AJUSTES'));
    await tester.pump(short);
    await tester.scrollUntilVisible(find.text('Ayuda y comentarios'), 40, scrollable: find.byType(Scrollable).last);
    await tester.ensureVisible(buttonLabelled('Ayuda y comentarios'));
    await tester.pump(short);
    await tester.tap(buttonLabelled('Ayuda y comentarios'));
    await tester.pump(short);
    expect(launcher.urls, hasLength(1));
    expect(launcher.urls.single, startsWith('mailto:23am.studios@gmail.com?subject='));
    expect(launcher.urls.single, contains('Comentarios'));
    await closeApp(tester);
  });

  testWidgets('help row subject is in English with the English language', (tester) async {
    final c = await pumpApp(tester);
    c.read(settingsProvider.notifier).setLanguage('en');
    await tester.pump(short);
    await tester.tap(find.bySemanticsLabel('SETTINGS'));
    await tester.pump(short);
    await tester.scrollUntilVisible(find.text('Help and feedback'), 40, scrollable: find.byType(Scrollable).last);
    await tester.ensureVisible(buttonLabelled('Help and feedback'));
    await tester.pump(short);
    await tester.tap(buttonLabelled('Help and feedback'));
    await tester.pump(short);
    expect(launcher.urls.single, contains('Feedback'));
    await closeApp(tester);
  });
}
