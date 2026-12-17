import 'package:flutter/material.dart';

import '../api/irrigation_api.dart';
import '../api/models.dart';
import 'home_screen.dart';
import 'strings.dart';

/// Ask the agent in your own words. Shows the answer, and an expandable list
/// of the tools the agent called and what the safety gate decided.
class AgentScreen extends StatefulWidget {
  const AgentScreen({
    super.key,
    required this.api,
    required this.farm,
    required this.language,
  });

  final IrrigationApi api;
  final Farm farm;
  final ValueNotifier<String> language;

  @override
  State<AgentScreen> createState() => _AgentScreenState();
}

class _Turn {
  _Turn(this.question);
  final String question;
  AgentResult? result;
  String? error;
}

class _AgentScreenState extends State<AgentScreen> {
  final _input = TextEditingController();
  final List<_Turn> _turns = [];
  bool _busy = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _ask([String? text]) async {
    final question = (text ?? _input.text).trim();
    if (_busy) return;
    final turn = _Turn(question);
    setState(() {
      _busy = true;
      _turns.add(turn);
      _input.clear();
    });
    try {
      turn.result = await widget.api.askAgent(
        widget.farm.id,
        question,
        widget.language.value,
      );
    } on ApiFailure catch (e) {
      turn.error = e.message;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: widget.language,
      builder: (context, lang, _) {
        final s = S(lang);
        return Directionality(
          textDirection: s.direction,
          child: Scaffold(
            appBar: AppBar(title: Text(s.t('ask_agent'))),
            body: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      if (_turns.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: FilledButton.tonal(
                            onPressed: _busy ? null : () => _ask(''),
                            child: Text('${s.t('today')}?'),
                          ),
                        ),
                      for (final t in _turns) ...[
                        if (t.question.isNotEmpty)
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: Card(
                              color: Theme.of(
                                context,
                              ).colorScheme.primaryContainer,
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Text(t.question),
                              ),
                            ),
                          ),
                        if (t.error != null)
                          Text(
                            t.error!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        if (t.result != null)
                          _AnswerCard(result: t.result!, s: s),
                      ],
                      if (_busy)
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: CircularProgressIndicator()),
                        ),
                    ],
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _input,
                            maxLength: 2000,
                            minLines: 1,
                            maxLines: 4,
                            decoration: InputDecoration(
                              hintText: s.t('type_question'),
                              counterText: '',
                              border: const OutlineInputBorder(),
                            ),
                            onSubmitted: (_) => _ask(),
                          ),
                        ),
                        IconButton.filled(
                          tooltip: s.t('send'),
                          onPressed: _busy ? null : () => _ask(),
                          icon: const Icon(Icons.send),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AnswerCard extends StatelessWidget {
  const _AnswerCard({required this.result, required this.s});
  final AgentResult result;
  final S s;

  @override
  Widget build(BuildContext context) {
    final color = actionColors[result.actionToday] ?? Colors.grey;
    final a = result.amounts;
    final tools = result.trace.where((t) => t.type == 'tool').toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(actionIcons[result.actionToday], color: color),
                const SizedBox(width: 8),
                Text(
                  s.t(result.actionToday),
                  style: TextStyle(color: color, fontWeight: FontWeight.w600),
                ),
                if (a != null) Text('  ·  ${a.grossInches} ${s.t('inches')}'),
              ],
            ),
            const SizedBox(height: 8),
            Text(result.message, style: const TextStyle(fontSize: 16)),
            for (final q in result.followUps)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '❓ $q',
                  style: const TextStyle(fontStyle: FontStyle.italic),
                ),
              ),
            if (result.decidedBy == 'fallback')
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  s.t('fallback_note'),
                  style: const TextStyle(color: Colors.black54, fontSize: 12),
                ),
              ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(
                '${s.t('how_decided')} (${tools.length})',
                style: const TextStyle(fontSize: 13),
              ),
              children: [
                for (final t in tools)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      t.ok ? Icons.check_circle : Icons.cancel,
                      color: t.ok ? Colors.green : Colors.red,
                      size: 18,
                    ),
                    title: Text(
                      t.tool ?? '',
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
                    subtitle: Text(t.summary, textDirection: TextDirection.ltr),
                  ),
                Text(
                  'model: ${result.model} · gate rejections: ${result.gateRejections}',
                  style: const TextStyle(fontSize: 11, color: Colors.black45),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
