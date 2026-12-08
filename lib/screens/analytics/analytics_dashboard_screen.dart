import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../services/analytics_repository.dart';
import '../../services/analytics_service.dart';

/// Pantalla que muestra los eventos de analítica guardados en Firestore.
/// Sirve para verificar que los datos se reflejan correctamente en la nube.
class AnalyticsDashboardScreen extends StatefulWidget {
  const AnalyticsDashboardScreen({super.key});

  @override
  State<AnalyticsDashboardScreen> createState() => _AnalyticsDashboardScreenState;
}

class _AnalyticsDashboardScreenState extends State<AnalyticsDashboardScreen> {
  final _repo = AnalyticsRepository.instance;
  String? _filterUserId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics VITALS'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          _buildFilterBar(),
          const Divider(height: 1),
          Expanded(
            child: StreamBuilder<List<AnalyticsEvent>>(
              stream: _repo.getEvents(
                userId: _filterUserId,
                limit: 100,
              ),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final events = snap.data ?? <AnalyticsEvent>[];
                if (events.isEmpty) {
                  return const Center(
                    child: Text('No hay eventos en Firestore aún.'),
                  );
                }
                return ListView.builder(
                  itemCount: events.length,
                  itemBuilder: (context, i) {
                    final ev = events[i];
                    return ListTile(
                      leading: CircleAvatar(
                        child: Text(ev.name[0].toUpperCase()),
                      ),
                      title: Text(ev.name),
                      subtitle: Text(
                        'Usuario: ${ev.userId ?? 'anon'}  •  '
                        '${ev.timestamp?.toString() ?? 'sin fecha'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _showEventDetail(context, ev),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          const Text('Usuario:'),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'UID del usuario (vacío = todos)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _filterUserId = v.isEmpty ? null : v),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: () => AnalyticsService.logScreenView(screenName: 'AnalyticsDashboard'),
            icon: const Icon(Icons.refresh),
            label: const Text('Registrar vista'),
          ),
        ],
      ),
    );
  }

  void _showEventDetail(BuildContext context, AnalyticsEvent ev) {
    showDialog(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(ev.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ID: ${ev.id}'),
            Text('Usuario: ${ev.userId ?? 'anon'}'),
            Text('Fecha: ${ev.timestamp?.toString() ?? 'sin fecha'}'),
            const Divider(),
            const Text('Parámetros:', style: TextStyle(fontWeight: FontWeight.bold)),
            ...ev.parameters.entries.map(
              (e) => Text('${e.key}: ${e.value}'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }
}