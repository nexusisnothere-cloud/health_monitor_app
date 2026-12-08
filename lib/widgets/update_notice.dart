import 'package:material_ui/material_ui.dart';

import '../core/motion.dart';
import '../services/app_updater.dart';
import '../services/notification_service.dart';
import '../services/update_service.dart';

/// Aviso de que hay una version nueva publicada.
///
/// Se muestra al abrir la app y desde el boton "Buscar actualizaciones" de
/// Ajustes. Dos salidas: "Ahora no" descarta el aviso (vuelve a aparecer con
/// la siguiente version) y "Actualizar" abre la release en el navegador.
Future<void> showUpdateDialog(
  BuildContext context, {
  required UpdateCheck check,
}) async {
  final release = check.latest;
  if (release == null || context.mounted == false) return;

  await showDialog<void>(
    context: context,
    builder: (_) => _UpdateDialog(check: check),
  );
}

/// Dialogo de la actualizacion: muestra el avance de la descarga y entrega
/// el APK al instalador de Android cuando termina.
class _UpdateDialog extends StatefulWidget {
  const _UpdateDialog({required this.check});

  final UpdateCheck check;

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  UpdateProgress _progress = const UpdateProgress();
  String? _error;

  AppRelease get _release => widget.check.latest!;

  Future<void> _update() async {
    setState(() => _error = null);

    final result = await AppUpdater.downloadAndInstall(
      _release,
      onProgress: (progress) {
        if (!mounted) return;
        setState(() => _progress = progress);
      },
    );

    if (!mounted) return;
    if (!result.ok) {
      setState(() {
        _error = result.message;
        _progress = const UpdateProgress(phase: DownloadPhase.failed);
      });
      // Si el problema es el permiso, se ofrecen los ajustes.
      if (result.message.contains("Falta permitir")) {
        await AppUpdater.openInstallSettings();
      }
      return;
    }

    // Android ya tiene el APK y muestra su propio dialogo de instalacion.
    Navigator.of(context).pop();
  }

  String get _progressLabel => switch (_progress.phase) {
    DownloadPhase.downloading => "Descargando... ${_progress.percent}%",
    DownloadPhase.installing => "Preparando la instalacion...",
    DownloadPhase.done => "Listo",
    DownloadPhase.failed => _error ?? "No se pudo actualizar.",
    DownloadPhase.idle => "",
  };

  @override
  Widget build(BuildContext context) {
    final release = _release;
    final theme = Theme.of(context);
    final working = _progress.isWorking;
    final downloadable = AppUpdater.canDownload(release);

    return AlertDialog(
      icon: const Icon(Icons.system_update_rounded),
      title: const Text("Hay una version nueva"),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Instalada: v${widget.check.currentVersion}",
            style: theme.textTheme.bodySmall,
          ),
          Text(
            "Disponible: v${release.version}",
            style: theme.textTheme.titleSmall,
          ),
          if (release.notes.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              UpdateService.summary(release),
              style: theme.textTheme.bodyMedium,
            ),
          ],
          if (_progress.phase == DownloadPhase.downloading) ...[
            const SizedBox(height: 16),
            LinearProgressIndicator(value: _progress.fraction),
            const SizedBox(height: 8),
          ],
          if (_progressLabel.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              _progressLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                color: _progress.phase == DownloadPhase.failed
                    ? theme.colorScheme.error
                    : null,
              ),
            ),
          ],
          if (!downloadable) ...[
            const SizedBox(height: 12),
            Text(
              "Esta release no tiene un APK adjunto, asi que se abrira la "
              "pagina de descarga.",
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: working
              ? null
              : () {
                  UpdateService.dismiss(release.version);
                  Navigator.of(context).pop();
                },
          child: const Text("Ahora no"),
        ),
        FilledButton(
          onPressed: working ? null : _update,
          child: working
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(downloadable ? "Actualizar" : "Ver descarga"),
        ),
      ],
    );
  }
}

/// Aviso discreto (banda) para la pantalla de inicio.
///
/// Aparece solo si la version es mas nueva y la persona no la descarto. Al
/// tocarlo abre el mismo dialog que [showUpdateDialog].
class UpdateBanner extends StatelessWidget {
  const UpdateBanner({super.key, required this.check});

  final UpdateCheck check;

  @override
  Widget build(BuildContext context) {
    final check = this.check;
    final release = check.latest;
    final theme = Theme.of(context);
    if (release == null || !check.shouldPrompt) return const SizedBox.shrink();

    return RevealIn(
      index: 0,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        child: Material(
          color: theme.colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => showUpdateDialog(context, check: check),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(
                    Icons.system_update_rounded,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Version v${release.version} disponible',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                        Text(
                          UpdateService.summary(release),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lanza la notificacion del sistema por una version nueva.
///
/// Se dispara una sola vez por version ([UpdateService.shouldNotify]).
Future<void> notifyAboutUpdate(UpdateCheck check) async {
  final release = check.latest;
  if (release == null || !check.shouldNotify) return;
  await NotificationService.showUpdateAvailable(
    version: release.version,
    body: UpdateService.summary(release),
  );
  await UpdateService.markNotified(release.version);
}
