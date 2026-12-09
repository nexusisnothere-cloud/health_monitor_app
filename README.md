# health_monitor_app

App móvil VITALS de monitoreo de salud.

## Funcionalidades de VITALS

VITALS es una app móvil de monitoreo de salud desarrollada con Flutter y Material 3 Expressive. Sus principales funciones son:

- **Registro de actividad física**: pasos, calorías y movimiento detectados mediante sensores del teléfono y podómetro.
- **Perfil de usuario**: datos personales (nombre, edad, peso, estatura) almacenados en Firestore.
- **Métricas de salud**: historial de muestras de salud con fecha, pasos y calorías, visualizadas en gráficas.
- **Recordatorios**: recordatorios diarios programables con notificaciones locales, incluso tras reiniciar el dispositivo.
- **Notificaciones**: avisos de actualización de la app, metas alcanzadas y alertas del sistema.
- **Actualizaciones automáticas**: la app consulta GitHub Releases y Firestore para notificar versiones nuevas. (EN DESARROLLO Y DISPONIBLE PROXIMAMENTE)
  
- **Autenticación**: inicio de sesión con correo y contraseña mediante Firebase Authentication.
- **Google Sign-In**: acceso con cuenta de Google en Android.
- **Sincronización en la nube**: los datos de salud y perfil se guardan en Cloud Firestore.
- **Widgets de pantalla de inicio**: widgets de motivación y actividad.
  
- **Sensores**: acelerómetro, podómetro y biometría (huella digital / reconocimiento facial) (EN DESARROLLO Y DISPONIBLE PROXIMAMENTE) 
