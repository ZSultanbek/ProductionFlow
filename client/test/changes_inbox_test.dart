import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/core/models.dart';
import 'package:productionflow/features/shooting_day/call_sheet_page.dart';

import 'support/fake_backend.dart';
import 'support/pump.dart';

// The change feed (US-08) and the Inbox (US-09).

ChangeEvent dayMoved(Project project, ShootingDay day) => ChangeEvent(
  id: '3f9a0c2e-7b1d-4e8f-a6c5-b2d1e0f9a8b7',
  projectId: project.id,
  actorName: 'Madina',
  entityType: ChangeEvent.shootingDay,
  entityId: day.id,
  entityLabel: '2026-11-04',
  diff: const {
    'shoot_date': FieldChange(from: '2026-11-02', to: '2026-11-04'),
    'call_time': FieldChange(from: '07:30', to: '08:00'),
  },
  // Two hours before testNow (9:00 local).
  createdAt: testNow.subtract(const Duration(hours: 2)).toUtc(),
);

void main() {
  group('the change feed (US-08)', () {
    testWidgets('reads like a git log: who, what, a short id, and - / + lines', (tester) async {
      usePhoneSurface(tester);
      final backend = FakeBackend();
      final project = backend.addProject('Dead Air', role: Roles.crew);
      final day = backend.addDay(project.id, '2026-11-04', '08:00', 'Kok-Tobe');
      final scene = backend.addScene(project.id, '14', dayId: day.id);
      backend.events.addAll([
        ChangeEvent(
          id: 'aa11bb22-0000-4000-8000-000000000000',
          projectId: project.id,
          actorName: 'Madina',
          entityType: ChangeEvent.scene,
          entityId: scene.id,
          entityLabel: '14',
          diff: {'shooting_day_id': FieldChange(from: null, to: day.id)},
          createdAt: testNow.subtract(const Duration(minutes: 5)).toUtc(),
        ),
        dayMoved(project, day),
      ]);
      await pumpApp(tester, backend: backend, session: madinaSession, location: '/app/projects/${project.id}/changes');

      expect(find.text('Madina put scene 14 on Wed 4 Nov'), findsOneWidget);
      expect(find.text('Madina moved Mon 2 Nov'), findsOneWidget);
      expect(find.text('3f9a0c2'), findsOneWidget);
      expect(find.text('  ·  2 h ago'), findsOneWidget);
      expect(find.text('- date  Mon 2 Nov'), findsOneWidget);
      expect(find.text('+ date  Wed 4 Nov'), findsOneWidget);
      expect(find.text('- call  07:30'), findsOneWidget);
      expect(find.text('+ call  08:00'), findsOneWidget);
    });

    testWidgets('a project with no changes says so', (tester) async {
      final backend = FakeBackend();
      final project = backend.addProject('Dead Air');
      await pumpApp(tester, backend: backend, session: madinaSession, location: '/app/projects/${project.id}/changes');

      expect(find.text('No changes yet. When a day moves, it shows up here.'), findsOneWidget);
    });
  });

  group('the inbox (US-09)', () {
    late FakeBackend backend;
    late Project project;
    late ShootingDay day;

    setUp(() {
      backend = FakeBackend();
      project = backend.addProject('Dead Air', role: Roles.crew);
      day = backend.addDay(project.id, '2026-11-04', '08:00', 'Kok-Tobe');
      backend.inbox.add(
        AppNotification(
          id: 'n1',
          projectId: project.id,
          projectName: 'Dead Air',
          event: dayMoved(project, day),
          createdAt: testNow.subtract(const Duration(hours: 2)).toUtc(),
          read: false,
        ),
      );
    });

    testWidgets('Today points at unread news, and the Inbox tab carries a badge', (tester) async {
      backend.todayAnswer = Today(
        date: '2026-11-04',
        isToday: false,
        days: [
          AgendaDay(
            id: day.id,
            projectId: project.id,
            projectName: 'Dead Air',
            shootDate: '2026-11-04',
            callTime: '08:00',
            location: 'Kok-Tobe',
            myScenes: const [],
            iAmOnSetAllDay: true,
          ),
        ],
      );
      await pumpApp(tester, backend: backend, session: madinaSession, location: '/app');

      expect(find.text('1 change to your schedule'), findsOneWidget);
      expect(find.byType(Badge), findsOneWidget);

      await tester.tap(find.text('1 change to your schedule'));
      await tester.pumpAndSettle();
      expect(find.text('Dead Air · Mon 2 Nov moved'), findsOneWidget);
    });

    testWidgets('says what changed; opening one marks it read and shows the day', (tester) async {
      usePhoneSurface(tester);
      await pumpApp(tester, backend: backend, session: madinaSession, location: '/app/notifications');

      expect(find.text('Dead Air · Mon 2 Nov moved'), findsOneWidget);
      expect(find.text('Date Mon 2 Nov → Wed 4 Nov · Call 07:30 → 08:00'), findsOneWidget);
      expect(find.text('Madina · 2 h ago'), findsOneWidget);
      expect(find.text('new'), findsOneWidget);

      await tester.tap(find.text('Dead Air · Mon 2 Nov moved'));
      await tester.pumpAndSettle();

      expect(backend.inbox.single.read, isTrue);
      expect(find.byType(CallSheetPage), findsOneWidget);
      expect(find.byType(Badge), findsNothing);
    });

    testWidgets('mark all read clears the badge', (tester) async {
      await pumpApp(tester, backend: backend, session: madinaSession, location: '/app/notifications');

      await tester.tap(find.text('Mark all read'));
      await tester.pumpAndSettle();

      expect(backend.inbox.single.read, isTrue);
      expect(find.text('new'), findsNothing);
      expect(find.text('Mark all read'), findsNothing);
    });

    testWidgets('with nothing new, the inbox is calm about it', (tester) async {
      backend.inbox.clear();
      await pumpApp(tester, backend: backend, session: madinaSession, location: '/app/notifications');

      expect(find.text('All quiet'), findsOneWidget);
      expect(find.byType(Badge), findsNothing);
    });
  });
}
