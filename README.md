# health_monitor_app

App móvil VITALS de monitoreo de salud.

## Funcionalidades de VITALS

VITALS es una app móvil de monitoreo de salud desarrollada con Flutter y Material 3 Expressive. Sus principales funciones son:

- **Registro de actividad física**: pasos, calorías y movimiento detectados mediante sensores del teléfono y podómetro.
- **Perfil de usuario**: datos personales (nombre, edad, peso, estatura) almacenados en Firestore.
- **Métricas de salud**: historial de muestras de salud con fecha, pasos y calorías, visualizadas en gráficas.
- **Recordatorios**: recordatorios diarios programables con notificaciones locales, incluso tras reiniciar el dispositivo.
- **Notificaciones**: avisos de actualización de la app, metas alcanzadas y alertas del sistema.
- **Actualizaciones automáticas**: la app consulta GitHub Releases y Firestore para notificar versiones nuevas.
- **Autenticación**: inicio de sesión con correo y contraseña mediante Firebase Authentication.
- **Google Sign-In**: acceso con cuenta de Google en Android.
- **Sincronización en la nube**: los datos de salud y perfil se guardan en Cloud Firestore.
- **Widgets de pantalla de inicio**: widgets de motivación y actividad.
- **Sensores**: acelerómetro, podómetro y biometría (huella digital / reconocimiento facial).

---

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

## Avisos de actualizacion (GitHub Releases + Firestore)

Cuando se publica una version nueva, la app avisa a las personas usuarias con
una banda en la pantalla de inicio, un dialogo con "Actualizar" y una
notificacion del sistema (canal `vitals_updates`).

### Como decide la app que hay version nueva

`lib/services/update_service.dart` compara la version instalada (de
`pubspec.yaml`, via `package_info_plus`) con la ultima release publicada. Las
etiquetas se normalizan a semver, asi que los tags cortos del proyecto se
entienden sin cambiar la convencion:

| Etiqueta     | Se interpreta como |
|--------------|--------------------|
| `v10`        | `0.0.10`           |
| `v9.1`       | `0.9.1`            |
| `v0.0.11`    | `0.0.11`           |
| `0.0.11+12`  | `0.0.11`           |

Las partes que falten se rellenan por la izquierda con ceros, porque la
convencion del repositorio es `vN` en la etiqueta y `0.0.N` en `pubspec.yaml`
(`v8` -> `0.0.8`, `v9` -> `0.0.9`, `v10` -> `0.0.10`).

Hay dos fuentes, en este orden:

1. **GitHub Releases**: `GET /repos/<owner>/<repo>/releases/latest`.
   Se activa completando `githubOwner` y `githubRepo` en
   `lib/core/app_config.dart`.
2. **Firestore** (respaldo): documento `app_updates/latest` con los campos
   `version`, `tag_name`, `url`, `notes` y `publishedAt`. Funciona aunque el
   repositorio sea privado o no haya red.

El chequeo automatico ocurre al entrar a la pantalla principal y respeta un
intervalo de 6 horas (`AppConfig.updateCheckIntervalHours`). Ademas, Ajustes
tiene el boton **Buscar actualizaciones**, que fuerza la consulta.

Una version solo se anuncia una vez: "Ahora no" la guarda como descartada y la
notificacion del sistema se marca como ya enviada, ambas en
SharedPreferences (`AppConfig.keyUpdateDismissedVersion` y
`keyUpdateNotifiedVersion`).

### Opcion A: publicar desde GitHub (repo publico)

1. Crea el repositorio y conectalo:

   ```bash
   git remote add origin https://github.com/<TU_USUARIO>/health_monitor_app.git
   git push -u origin main --tags
   ```

2. En `lib/core/app_config.dart`, completa:

   ```dart
   static const String githubOwner = 'TU_USUARIO';
   static const String githubRepo = 'health_monitor_app';
   ```

3. Publica una version:

   ```bash
   # 1) sube el numero de version en pubspec.yaml, por ejemplo 0.0.11+11
   # 2) commit y etiqueta
   git add pubspec.yaml
   git commit -m "build: v0.0.11"
   git tag v0.0.11
   git push origin main --tags
   ```

   El workflow `.github/workflows/release.yml` crea la release con las notas
   de los commits y compila el APK. Si el repositorio es publico, no hace
   falta nada mas: la app ve la release en su proximo chequeo.

### Opcion B: publicar en Firestore (repo privado o sin repo)

Ejecuta el workflow **Publicar version en Firestore** (Actions >
workflow_dispatch):

| Entrada        | Ejemplo                                        |
|----------------|------------------------------------------------|
| `tag`          | `v0.0.11` (obligatoria)                        |
| `url`          | `https://github.com/.../v0.0.11.apk`           |
| `notes`        | `Recordatorios de agua corregidos`              |

Necesita dos cosas en el repositorio de GitHub:

- Secreto `FIREBASE_SERVICE_ACCOUNT`: el JSON de una cuenta de servicio con
  rol de administrador de Firestore.
- Variable `FIREBASE_PROJECT_ID`: el id del proyecto de Firebase.

O bien escribe el documento a mano desde la consola de Firebase:

```json
{
  "version": "v0.0.11",
  "tag_name": "v0.0.11",
  "url": "https://github.com/TU_USUARIO/health_monitor_app/releases/tag/v0.0.11",
  "notes": "Recordatorios de agua corregidos",
  "publishedAt": 1767322800000
}
```

### Reglas de Firestore para `app_updates`

Las personas pueden **leer** el documento de version, pero no escribirlo.
Anade este bloque a tus reglas:

```text
match /app_updates/{docId} {
  allow read: if true;
  allow write: if false;
}
```

El workflow publica con la cuenta de servicio (que ignora las reglas), asi que
esta regla solo protege el lado de los clientes.

### Nota sobre "rama nueva" y "release"

Un aviso de version se dispara con una **release** (etiqueta `v*`), no con una
rama de trabajo: `main` cambia continuamente y avisar en cada commit
saturaria a las personas. La convencion del proyecto ya es por tags (`v6` a
`v10`), asi que el flujo encaja con lo que haces. Si necesitas algo distinto
(por ejemplo, avisar cuando una rama `beta` entra en produccion), se cambia el
disparador del workflow y la clave del documento, no la app.
