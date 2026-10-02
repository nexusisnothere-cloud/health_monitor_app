import 'package:flutter/material.dart';

import '../core/motion.dart';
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
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.system_update_rounded),
      title: const Text('Hay una version nueva'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Instalada: v${check.currentVersion}',
            style: Theme.of(dialogContext).textTheme.bodySmall,
          ),
          Text(
            'Disponible: v${release.version}',
            style: Theme.of(dialogContext).textTheme.titleSmall,
          ),
          if (release.notes.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              UpdateService.summary(release),
              style: Theme.of(dialogContext).textTheme.bodyMedium,
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            UpdateService.dismiss(release.version);
            Navigator.of(dialogContext).pop();
          },
          child: const Text('Ahora no'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(dialogContext).pop();
            UpdateService.openRelease(release);
          },
          child: const Text('Actualizar'),
        ),
      ],
    ),
  );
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
