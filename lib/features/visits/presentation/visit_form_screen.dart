import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/visit.dart';

class VisitForm extends StatefulWidget {
  const VisitForm({super.key, required this.onSave});
  final Future<void> Function(String shop, Outcome outcome, String note) onSave;
  @override
  State<VisitForm> createState() => _VisitFormState();
}

class _VisitFormState extends State<VisitForm> {
  final _form = GlobalKey<FormState>();
  final _shop = TextEditingController();
  final _note = TextEditingController();
  Outcome? _outcome;
  bool _saving = false;
  bool _saved = false;
  String? _error;
  bool get _dirty =>
      _shop.text.isNotEmpty || _note.text.isNotEmpty || _outcome != null;

  @override
  void dispose() {
    _shop.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(_shop.text, _outcome!, _note.text);
      if (!mounted) {
        return;
      }
      setState(() {
        _saved = true;
        _saving = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context, true);
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error =
              'Could not save to this device. Your form is still here. Free up storage and try again.';
        });
      }
    }
  }

  Future<void> _confirmLeave() async {
    if (_saving) return;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard this visit?'),
        content: const Text('This form has not been saved yet.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) {
      setState(() => _saved = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _saved || (!_dirty && !_saving),
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) _confirmLeave();
    },
    child: Scaffold(
      appBar: AppBar(title: const Text('Log a visit')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Form(
            key: _form,
            onChanged: () => setState(() {}),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'A small note.\nA step forward.',
                    style: TextStyle(
                      fontSize: 34,
                      height: 1.12,
                      fontWeight: FontWeight.w800,
                      color: ink,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Capture the essentials while they’re fresh.',
                    style: TextStyle(color: Color(0xFF68756E), fontSize: 16),
                  ),
                  const SizedBox(height: 28),
                  const _Label('SHOP NAME'),
                  TextFormField(
                    key: const Key('shop-field'),
                    controller: _shop,
                    enabled: !_saving,
                    maxLength: 100,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Shop name',
                      hintText: 'e.g. Corner General Store',
                      prefixIcon: Icon(Icons.storefront_outlined),
                    ),
                    validator: validateShop,
                  ),
                  const SizedBox(height: 18),
                  const _Label('VISIT OUTCOME'),
                  DropdownButtonFormField<Outcome>(
                    initialValue: _outcome,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Outcome',
                      prefixIcon: Icon(Icons.flag_outlined),
                    ),
                    hint: const Text('How did it go?'),
                    items: Outcome.values
                        .map(
                          (o) =>
                              DropdownMenuItem(value: o, child: Text(o.label)),
                        )
                        .toList(),
                    onChanged: _saving
                        ? null
                        : (value) => setState(() => _outcome = value),
                    validator: (value) =>
                        value == null ? 'Choose an outcome' : null,
                  ),
                  const SizedBox(height: 30),
                  const _Label('FIELD NOTE · OPTIONAL'),
                  TextFormField(
                    key: const Key('note-field'),
                    validator: validateNote,
                    controller: _note,
                    enabled: !_saving,
                    maxLength: 1000,
                    minLines: 4,
                    maxLines: 7,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Note (optional)',
                      alignLabelWithHint: true,
                      hintText: 'What should you remember for next time?',
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: lime.withValues(alpha: .35),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.phonelink_lock_outlined, color: ink),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Saved on your device first.\nSync can happen later.',
                            style: TextStyle(color: ink, height: 1.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text(
                        _error!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  const SizedBox(height: 28),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check),
                    label: Text(_saving ? 'Saving to device…' : 'Save visit'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        letterSpacing: 1.8,
        fontWeight: FontWeight.w700,
        color: ink,
      ),
    ),
  );
}
