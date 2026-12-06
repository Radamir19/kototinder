import 'package:flutter/material.dart';
import '../data/models.dart';
import 'style.dart';
import 'reference_link.dart';

class StatePanel extends StatelessWidget {
  const StatePanel({
    required this.loading,
    required this.onRetry,
    this.error,
    this.onConnect,
    this.onSkipPhoto,
    super.key,
  });
  final String loading;
  final Trouble? error;
  final VoidCallback onRetry;
  final VoidCallback? onConnect;
  final VoidCallback? onSkipPhoto;
  @override
  Widget build(BuildContext context) {
    final problem = error;
    final waiting = problem == null;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: waiting ? sage : const Color(0xfff3e8dc),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (waiting)
              const SizedBox.square(
                dimension: 27,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Icon(
                problem == Trouble.access
                    ? Icons.vpn_key_outlined
                    : Icons.cloud_off_outlined,
                size: 33,
                color: rust,
              ),
            const SizedBox(height: 18),
            Semantics(
              liveRegion: true,
              child: Text(problem?.title ?? loading, style: titleStyle(27)),
            ),
            if (problem != null) ...[
              const SizedBox(height: 6),
              Text(
                problem.message,
                style: const TextStyle(color: muted, height: 1.4),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Marker(
                    'retry_button',
                    child: FilledButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Повторить'),
                    ),
                  ),
                  if (onConnect != null)
                    TextButton(
                      onPressed: onConnect,
                      child: const Text('Настроить доступ'),
                    ),
                  if (onSkipPhoto != null)
                    TextButton(
                      onPressed: onSkipPhoto,
                      child: const Text('Другой кот'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class SourceChoice {
  const SourceChoice(this.offline, [this.key]);
  final bool offline;
  final String? key;
}

Future<SourceChoice?> sourceSheet(
  BuildContext context, {
  required bool offline,
}) => showModalBottomSheet<SourceChoice>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: sheet,
  builder: (_) => _SourceForm(offline: offline),
);

class _SourceForm extends StatefulWidget {
  const _SourceForm({required this.offline});
  final bool offline;
  @override
  State<_SourceForm> createState() => _SourceFormState();
}

class _SourceFormState extends State<_SourceForm> {
  final _key = TextEditingController();
  bool _show = false;
  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  void _connect() => Navigator.of(context).pop(
    SourceChoice(false, _key.text.trim().isEmpty ? null : _key.text.trim()),
  );

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      24,
      0,
      24,
      24 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: SafeArea(
      top: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Источник данных', style: titleStyle(29)),
          const SizedBox(height: 8),
          const Text(
            'Для сетевого каталога нужен бесплатный ключ TheCatAPI. Введённый здесь ключ действует до закрытия приложения.',
            style: TextStyle(color: muted, height: 1.45),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: ReferenceLink((
              label: 'Получить бесплатный ключ',
              url: Uri.https('thecatapi.com', '/signup'),
            )),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _key,
            obscureText: !_show,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _connect(),
            decoration: InputDecoration(
              labelText: 'Ключ TheCatAPI',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: _show ? 'Скрыть ключ' : 'Показать ключ',
                onPressed: () => setState(() => _show = !_show),
                icon: Icon(
                  _show
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _connect,
            child: const Text('Открыть TheCatAPI'),
          ),
          if (!widget.offline) ...[
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.pop(context, const SourceChoice(true)),
              child: const Text('Открыть офлайн-подборку'),
            ),
          ],
        ],
      ),
    ),
  );
}
