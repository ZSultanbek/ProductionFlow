import 'package:flutter/material.dart';
import 'package:productionflow/core/app/routes.dart';
import 'package:productionflow/core/dates.dart';
import 'package:productionflow/core/widgets/error_view.dart';
import 'package:productionflow/core/widgets/loading_view.dart';
import 'package:productionflow/features/days/call_sheet.dart';
import 'package:productionflow/features/days/day_detail_model.dart';
import 'package:productionflow/features/days/schedule_model.dart';
import 'package:productionflow/features/days/shooting_day.dart';
import 'package:productionflow/features/days/widgets/people_section.dart';
import 'package:productionflow/features/days/widgets/scenes_section.dart';
import 'package:productionflow/features/days/widgets/sheet_header.dart';
import 'package:provider/provider.dart';

/// The call sheet of one shooting day.
class DayScreen extends StatelessWidget {
  const DayScreen({super.key});

  // F6: under 600 px one column; from 600 px the scenes sit beside the day.
  Widget _sheet(CallSheet sheet) => LayoutBuilder(
    builder: (context, constraints) {
      final header = SheetHeader(sheet: sheet);
      final people = PeopleSection(people: sheet.onSetAllDay);
      final scenes = ScenesSection(scenes: sheet.scenes);
      if (constraints.maxWidth < 600) {
        return ListView(children: [header, people, scenes]);
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: ListView(children: [header, people])),
          Expanded(child: ListView(children: [scenes])),
        ],
      );
    },
  );

  // The form and then the preview return the day once the move is confirmed.
  Future<void> _move(BuildContext context, CallSheet sheet) async {
    final detail = context.read<DayDetailModel>();
    final schedule = context.read<ScheduleModel>();
    final messenger = ScaffoldMessenger.of(context);
    final moved = await Navigator.pushNamed<ShootingDay>(
      context,
      Routes.dayForm,
      arguments: sheet.day,
    );
    if (moved == null) return; // left without moving
    schedule.replace(moved);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Moved to ${Dates.long(moved.shootDate)}, ${moved.callTime}',
        ),
      ),
    );
    await detail.load();
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<DayDetailModel>();
    final sheet = model.sheet;
    final error = model.error;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Call sheet'),
        actions: [
          // Only a producer moves a day; the API answers 403 to anyone else.
          if (sheet != null && sheet.canEdit)
            IconButton(
              tooltip: 'Move this day',
              icon: const Icon(Icons.edit_calendar_outlined),
              onPressed: () => _move(context, sheet),
            ),
        ],
      ),
      body: error != null
          // F11: a 404 says "gone" and offers the way back, not a Retry.
          ? ErrorView(
              error: error,
              onRetry: model.load,
              onBack: () => Navigator.pop(context),
            )
          : sheet == null
          ? const LoadingView()
          : RefreshIndicator(onRefresh: model.load, child: _sheet(sheet)),
    );
  }
}
