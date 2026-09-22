# health_monitor_app

Aplicación Flutter para seguimiento de salud.

## Firebase

La aplicación usa Firebase Authentication para el acceso por correo y
Cloud Firestore para guardar los perfiles en la colección `users`.

### Configuración local

1. Instala Firebase CLI y FlutterFire CLI:

	```bash
	firebase login
	dart pub global activate flutterfire_cli
	```

2. Desde la raíz del proyecto, vincula un proyecto Firebase:

	```bash
	flutterfire configure
	```

	Esto genera `lib/firebase_options.dart` y configura las plataformas
	seleccionadas. Ese archivo contiene valores públicos del proyecto, pero
	debe mantenerse asociado al proyecto Firebase correcto.

3. En Firebase Console habilita:

	- Authentication > Sign-in method > Email/Password.
	- Cloud Firestore en modo producción o prueba según el entorno.

4. Ejecuta la aplicación:

	```bash
	flutter pub get
	flutter run
	```

Mientras no se ejecute `flutterfire configure`, la interfaz seguirá cargando,
pero las acciones de autenticación mostrarán que Firebase aún no está
configurado.

### Google Sign-In en Android

La app Android de Firebase ya está registrada con el paquete
`com.example.health_monitor_app`, pero Google Sign-In necesita además un cliente
OAuth asociado a la firma del APK. Para el APK debug de este entorno, la huella
SHA-1 es:

```text
95:70:C3:2D:ED:8E:C0:5D:88:A5:F6:37:C8:DD:5C:53:C7:22:9A:CF
```

Añádela en Firebase Console en **Project settings > Your apps > Android app >
SHA certificate fingerprints**. Luego en **Authentication > Sign-in method**
activa Google, descarga el `google-services.json` actualizado y reemplaza el de
`android/app/`. Finalmente ejecuta `flutter clean`, `flutter pub get` y vuelve a
generar el APK. Si no se añade esta huella, Google suele devolver `ApiException:
10` o `DEVELOPER_ERROR`.

### Estructura de datos

Cada usuario tiene un documento en `users/{uid}` con sus datos personales y una
subcolección `healthSamples` para las métricas:

```text
users/{uid}
	nombre, edad, peso, estatura, permisos...

users/{uid}/healthSamples/{sampleId}
	date: Timestamp
	steps: number
	calories: number
```

Las operaciones están separadas en `lib/firebase_service.dart` y
`lib/health_data_service.dart`. Para integrar una API de reloj, podómetro o
sensor, transforma cada lectura a `HealthSample` y llama a
`HealthDataService.addSample(...)`. La suscripción `watchSamples(...)` actualiza
las gráficas en tiempo real desde Firestore.

### Firebase Data Connect y PostgreSQL

Data Connect está desplegado en el proyecto `heart-monitor-dart`:

- Servicio: `healthmonitorapp`
- Región: `us-east4`
- Cloud SQL: `healthmonitorapp-fdc`
- Base de datos: `fdcdb`

El esquema se encuentra en `dataconnect/schema/schema.gql` y contiene
`HealthProfile` y `HealthSample`. Las operaciones tipadas generadas para Dart
están en `lib/dataconnect_generated/`. Para regenerarlas después de cambiar
GraphQL:

```bash
firebase dataconnect:sdk:generate \
	--service healthmonitorapp \
	--location us-east4
firebase deploy --only dataconnect
```

La instancia se creó bajo la prueba sin coste de SQL Connect. Revisa los
términos de Firebase y añade facturación antes de usarla en producción.

### Permisos Android

Los permisos se declaran en `android/app/src/main/AndroidManifest.xml` y se
solicitan al usuario desde `lib/system_permission_service.dart`:

| Servicio | Permiso Android | Uso |
| --- | --- | --- |
| Acelerómetro | No requiere permiso runtime | Movimiento y sensores básicos |
| Podómetro | `ACTIVITY_RECOGNITION` | Pasos y actividad física |
| Bluetooth | `BLUETOOTH_SCAN` y `BLUETOOTH_CONNECT` | Pulseras y dispositivos cercanos |

El registro solicita los permisos reales con `permission_handler`. Si el usuario
los rechaza, la app ofrece abrir los Ajustes del sistema. Declarar un permiso en
el manifiesto no lo concede: en Android 6 o superior siempre se debe solicitar
en runtime, como ya hace la app.

### Conectar una API externa

La integración recomendada tiene tres pasos:

1. Añadir el paquete Flutter oficial o mantenido para el dispositivo.
2. Solicitar el permiso correspondiente con `SystemPermissionService`.
3. Convertir la lectura a `HealthSample` y guardarla.

Ejemplo de adaptador para una lectura de un podómetro:

```dart
final sample = HealthSample(
	date: DateTime.now(),
	steps: lectura.steps,
	calories: lectura.calories,
);
```

Para una API HTTP propia, usa `package:http`, valida la respuesta y ejecuta el
mismo adaptador. Para una pulsera Bluetooth, usa un paquete BLE compatible y
mantén sus suscripciones dentro de un servicio, no dentro de los widgets.

### Reglas iniciales de Firestore

Publica reglas que limiten cada cuenta a sus propios datos:

```text
rules_version = '2';
service cloud.firestore {
	match /databases/{database}/documents {
		match /users/{userId} {
			allow read, write: if request.auth != null
				&& request.auth.uid == userId;
			match /healthSamples/{sampleId} {
				allow read, write: if request.auth != null
					&& request.auth.uid == userId;
			}
		}
	}
}
```
