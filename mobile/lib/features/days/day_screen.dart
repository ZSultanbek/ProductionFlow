import 'package:flutter/material.dart';
import 'package:productionflow/core/widgets/error_view.dart';
import 'package:productionflow/core/widgets/loading_view.dart';
import 'package:productionflow/features/days/call_sheet.dart';
import 'package:productionflow/features/days/day_detail_model.dart';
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

  @override
  Widget build(BuildContext context) {
    final model = context.watch<DayDetailModel>();
    final sheet = model.sheet;
    final error = model.error;
    return Scaffold(
      appBar: AppBar(title: const Text('Call sheet')),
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
