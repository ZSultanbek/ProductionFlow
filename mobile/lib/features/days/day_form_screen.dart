import 'package:flutter/material.dart';
import 'package:productionflow/core/app/routes.dart';
import 'package:productionflow/core/dates.dart';
import 'package:productionflow/core/widgets/busy_button.dart';
import 'package:productionflow/core/widgets/confirm_dialog.dart';
import 'package:productionflow/core/widgets/form_error.dart';
import 'package:productionflow/core/widgets/form_text_field.dart';
import 'package:productionflow/features/days/day_draft.dart';
import 'package:productionflow/features/days/day_error_message.dart';
import 'package:productionflow/features/days/day_validators.dart';
import 'package:productionflow/features/days/schedule_model.dart';
import 'package:productionflow/features/days/shooting_day.dart';
import 'package:productionflow/features/days/widgets/picker_field.dart';
import 'package:productionflow/features/days/widgets/project_field.dart';
import 'package:provider/provider.dart';

/// Plans a shooting day, or (with [day]) moves one. Pops with the saved
/// [ShootingDay]; leaving without saving pops with null.
class DayFormScreen extends StatefulWidget {
  const DayFormScreen({super.key, this.location = '', this.day});

  /// For a new day: filled in when it is planned from a place.
  final String location;

  /// The day to move; null plans a new one.
  final ShootingDay? day;

  @override
  State<DayFormScreen> createState() => _DayFormScreenState();
}

class _DayFormScreenState extends State<DayFormScreen> {
  final _form = GlobalKey<FormState>();
  final _dateText = TextEditingController();
  final _timeText = TextEditingController();
  final _location = TextEditingController();
  String? _projectId;
  DateTime? _date;
  bool _dirty = false;

  /// Moving: the move would change nothing. Shown above the button.
  bool _noChange = false;

  @override
  void initState() {
    super.initState();
    final day = widget.day;
    if (day != null) {
      _projectId = day.projectId;
      _date = day.shootDate;
      _dateText.text = Dates.long(day.shootDate);
      _timeText.text = day.callTime;
      _location.text = day.location;
      return;
    }
    _location.text = widget.location;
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
    // Start from the time in the field (a move), else from a usual call time.
    final now = _timeText.text.split(':').map(int.tryParse).toList();
    final picked = await showTimePicker(
      context: context,
      initialTime: now.length == 2
          ? TimeOfDay(hour: now[0] ?? 7, minute: now[1] ?? 0)
          : const TimeOfDay(hour: 7, minute: 0),
    );
    if (picked == null) return;
    if (!mounted) return;
    setState(() {
      _timeText.text = Dates.time(picked.hour, picked.minute);
      _dirty = true;
    });
  }

  Future<void> _submit() async {
    final form = _form.currentState;
    final date = _date;
    final projectId = _projectId;
    if (form == null || !form.validate()) return;
    if (date == null || projectId == null) return; // the validators said so
    final draft = DayDraft(
      shootDate: date,
      callTime: _timeText.text,
      location: _location.text.trim(),
    );
    final day = widget.day;
    final ShootingDay? saved;
    if (day == null) {
      saved = await context.read<ScheduleModel>().create(projectId, draft);
    } else if (draft.sameAs(day)) {
      setState(() => _noChange = true);
      return;
    } else {
      // A day is never just overwritten: the next screen shows who the move
      // affects, and returns the moved day once it is confirmed there.
      saved = await Navigator.pushNamed<ShootingDay>(
        context,
        Routes.dayMove,
        arguments: (day, draft),
      );
    }
    if (saved == null) return; // refused or cancelled: we stay open
    if (!mounted) return;
    Navigator.pop<ShootingDay>(context, saved);
  }

  // R27: Back with unsaved input asks first.
  Future<void> _onPop(bool didPop) async {
    if (didPop) return;
    final leave = await confirm(
      context,
      title: 'Discard your changes?',
      message: 'What you entered will be lost.',
      action: 'Discard',
    );
    if (!leave) return;
    if (!mounted) return;
    Navigator.pop(context);
  }

  // When and where: the same three fields for a new day and for a move.
  List<Widget> _fields() => [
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
  ];

  @override
  Widget build(BuildContext context) {
    final model = context.watch<ScheduleModel>();
    final error = model.saveError;
    final moving = widget.day != null;
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) => _onPop(didPop),
      child: Scaffold(
        appBar: AppBar(
          title: Text(moving ? 'Move the day' : 'New shooting day'),
        ),
        body: Form(
          key: _form,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          onChanged: () => setState(() {
            _dirty = true;
            _noChange = false;
          }),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // A day stays in its project: moving changes when and where.
              if (!moving)
                ProjectField(
                  value: _projectId,
                  onChanged: (id) => setState(() => _projectId = id),
                ),
              ..._fields(),
              const SizedBox(height: 16),
              if (_noChange)
                const FormError(
                  'Nothing would change: the day is already there.',
                ),
              if (error != null && !moving) FormError(dayErrorMessage(error)),
              BusyButton(
                busy: model.saving,
                label: moving ? 'See who it affects' : 'Save',
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
