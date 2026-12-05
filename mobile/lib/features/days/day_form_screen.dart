import 'package:flutter/material.dart';
import 'package:productionflow/core/dates.dart';
import 'package:productionflow/core/widgets/busy_button.dart';
import 'package:productionflow/core/widgets/confirm_dialog.dart';
import 'package:productionflow/core/widgets/form_text_field.dart';
import 'package:productionflow/features/days/day_draft.dart';
import 'package:productionflow/features/days/day_error_message.dart';
import 'package:productionflow/features/days/day_validators.dart';
import 'package:productionflow/features/days/schedule_model.dart';
import 'package:productionflow/features/days/shooting_day.dart';
import 'package:productionflow/features/days/widgets/picker_field.dart';
import 'package:productionflow/features/projects/projects_model.dart';
import 'package:provider/provider.dart';

/// Plans a shooting day. Pops with the saved [ShootingDay]; leaving without
/// saving pops with null.
class DayFormScreen extends StatefulWidget {
  const DayFormScreen({super.key, this.location = ''});

  /// Filled in when the day is planned from a place in the catalogue.
  final String location;

  @override
  State<DayFormScreen> createState() => _DayFormScreenState();
}

class _DayFormScreenState extends State<DayFormScreen> {
  final _form = GlobalKey<FormState>();
  final _dateText = TextEditingController();
  final _timeText = TextEditingController();
  late final _location = TextEditingController(text: widget.location);
  String? _projectId;
  DateTime? _date;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    // Start on the project being looked at, if I may plan days in it.
    final current = context.read<ScheduleModel>().project;
    if (current != null && current.canEdit) _projectId = current.id;
  }

  @override
  void dispose() {
    _dateText.dispose();
    _timeText.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? today,
      // Past dates are allowed: a day that already happened can be recorded.
      firstDate: DateTime(today.year - 1),
      lastDate: DateTime(today.year + 3),
    );
    if (picked == null) return;
    if (!mounted) return;
    setState(() {
      _date = picked;
      _dateText.text = Dates.long(picked);
      _dirty = true;
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 7, minute: 0),
    );
    if (picked == null) return;
    if (!mounted) return;
    setState(() {
      _timeText.text = Dates.time(picked.hour, picked.minute);
      _dirty = true;
    });
  }

  Future<void> _save() async {
    final form = _form.currentState;
    final date = _date;
    final projectId = _projectId;
    if (form == null || !form.validate()) return;
    if (date == null || projectId == null) return; // the validators said so
    final saved = await context.read<ScheduleModel>().create(
      projectId,
      DayDraft(
        shootDate: date,
        callTime: _timeText.text,
        location: _location.text.trim(),
      ),
    );
    if (saved == null) return; // the model keeps the reason; we stay open
    if (!mounted) return;
    Navigator.pop<ShootingDay>(context, saved);
  }

  // R27: Back with unsaved input asks first.
  Future<void> _onPop(bool didPop) async {
    if (didPop) return;
    final leave = await confirm(
      context,
      title: 'Discard this day?',
      message: 'What you entered will be lost.',
      action: 'Discard',
    );
    if (!leave) return;
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<ScheduleModel>();
    final error = model.saveError;
    // Only a producer may plan a day, so only those projects are offered.
    final mine = context.watch<ProjectsModel>().items.where((p) => p.canEdit);
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) => _onPop(didPop),
      child: Scaffold(
        appBar: AppBar(title: const Text('New shooting day')),
        body: Form(
          key: _form,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          onChanged: () => setState(() => _dirty = true),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DropdownButtonFormField<String>(
                initialValue: _projectId,
                decoration: const InputDecoration(labelText: 'Project'),
                validator: DayValidators.project,
                items: [
                  for (final p in mine)
                    DropdownMenuItem(value: p.id, child: Text(p.name)),
                ],
                onChanged: (id) => setState(() => _projectId = id),
              ),
              PickerField(
                controller: _dateText,
                label: 'Date',
                icon: Icons.event,
                validator: DayValidators.date,
                onTap: _pickDate,
              ),
              PickerField(
                controller: _timeText,
                label: 'Call time',
                icon: Icons.schedule,
                validator: DayValidators.callTime,
                onTap: _pickTime,
              ),
              FormTextField(
                controller: _location,
                label: 'Location (optional)',
                action: TextInputAction.done,
                validator: DayValidators.location,
              ),
              const SizedBox(height: 16),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    dayErrorMessage(error),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              BusyButton(busy: model.saving, label: 'Save', onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
