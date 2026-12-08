import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vitals/core/app_colors.dart';
import 'package:vitals/services/update_service.dart';
import 'package:vitals/state/settings_scope.dart';
import 'package:vitals/widgets/update_notice.dart';

/// Monta [child] con el SettingsScope que exigen las secciones.
Widget _host(Widget child) {
  return SettingsScope(
    themeMode: ThemeMode.light,
    seedColor: AppColors.seed,
    amoled: false,
    useSystemColor: false,
    onThemeModeChanged: (_) {},
    onSeedColorChanged: (_) {},
    onAmoledChanged: (_) {},
    onUseSystemColorChanged: (_) {},
    child: MaterialApp(home: Scaffold(body: child)),
  );
}

/// Interfaz del aviso de actualizacion: banda en Inicio y dialogo con las
/// acciones "Ahora no" y "Actualizar".
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await UpdateService.ensureLoaded();
  });

  UpdateCheck build({String latest = '0.0.11', String current = '0.0.10'}) {
    return UpdateCheck(
      currentVersion: current,
      latest: AppRelease(
        version: latest,
        url: 'https://ejemplo.com/v.apk',
        notes: 'Correcciones de los recordatorios',
      ),
      source: UpdateSource.github,
    );
  }

  testWidgets('la banda muestra la version disponible', (tester) async {
    await tester.pumpWidget(_host(UpdateBanner(check: build())));

    expect(find.text('Version v0.0.11 disponible'), findsOneWidget);
    expect(
      find.textContaining('Correcciones de los recordatorios'),
      findsOneWidget,
    );
  });

  testWidgets('la banda no aparece si no hay version nueva', (tester) async {
    await tester.pumpWidget(
      _host(UpdateBanner(check: build(latest: '0.0.10'))),
    );

    expect(find.textContaining('disponible'), findsNothing);
  });

  testWidgets('la banda no aparece si la version fue descartada', (
    tester,
  ) async {
    await UpdateService.dismiss('0.0.11');
    await tester.pumpWidget(_host(UpdateBanner(check: build())));

    expect(find.textContaining('disponible'), findsNothing);
  });

  testWidgets('el dialogo ofrece actualizar y ahora no', (tester) async {
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showUpdateDialog(context, check: build()),
            child: const Text('abrir'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Hay una version nueva'), findsOneWidget);
    expect(find.text('Instalada: v0.0.10'), findsOneWidget);
    expect(find.text('Disponible: v0.0.11'), findsOneWidget);
    expect(find.text('Ahora no'), findsOneWidget);
    expect(find.text('Actualizar'), findsOneWidget);
  });

  testWidgets('"Ahora no" descarta la version', (tester) async {
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showUpdateDialog(context, check: build()),
            child: const Text('abrir'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ahora no'));
    await tester.pumpAndSettle();

    expect(find.text('Hay una version nueva'), findsNothing);
    expect(UpdateService.isDismissed('0.0.11'), isTrue);
  });

  testWidgets('sin release no se intenta abrir ningun dialogo', (tester) async {
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showUpdateDialog(
              context,
              check: const UpdateCheck(currentVersion: '0.0.10'),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
  });
}
