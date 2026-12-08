import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vitals/app.dart';
import 'package:vitals/screens/auth/login_screen.dart';
import 'package:vitals/screens/auth/register_screen.dart';
import 'package:vitals/screens/auth/welcome_screen.dart';

/// Regresion: la puerta de autenticacion saltaba directo a RegisterScreen,
/// asi que no habia forma de entrar a una cuenta ya creada en el mismo
/// dispositivo. WelcomeScreen y LoginScreen existian, pero AuthGate nunca
/// las alcanzaba.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  /// Monta la app sin sesion guardada.
  ///
  /// Usa [WidgetTester.pump] y no `pumpAndSettle`: la pantalla de bienvenida
  /// tiene animaciones continuas (la atmosfera de fondo) y `pumpAndSettle`
  /// nunca converge, por lo que el test Expira.
  Future<void> pumpGate(WidgetTester tester) async {
    await tester.pumpWidget(const HealthMonitorApp());
    await tester.pump(); // arranca AuthGate y lee la sesion
    await tester.pump(const Duration(milliseconds: 400)); // animaciones
  }

  testWidgets('sin sesion guardada aparece la bienvenida', (tester) async {
    await pumpGate(tester);

    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.text('Crear cuenta'), findsOneWidget);
    expect(find.text('Ya tengo una cuenta'), findsOneWidget);
    expect(find.byType(RegisterScreen), findsNothing);
    expect(find.byType(LoginScreen), findsNothing);
  });

  testWidgets('"Ya tengo una cuenta" abre el login', (tester) async {
    await pumpGate(tester);

    await tester.tap(find.text('Ya tengo una cuenta'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.byType(RegisterScreen), findsNothing);
  });

  testWidgets('"Crear cuenta" abre el registro', (tester) async {
    await pumpGate(tester);

    await tester.tap(find.text('Crear cuenta'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
  });

  testWidgets('desde el login se llega al registro', (tester) async {
    await pumpGate(tester);

    await tester.tap(find.text('Ya tengo una cuenta'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(LoginScreen), findsOneWidget);
    await tester.tap(find.text('Crear una'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(RegisterScreen), findsOneWidget);
  });

  testWidgets('se vuelve a la bienvenida desde el registro', (tester) async {
    await pumpGate(tester);

    await tester.tap(find.text('Crear cuenta'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // El boton de retroceso del registro regresa a la bienvenida.
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(WelcomeScreen), findsOneWidget);
  });
}
