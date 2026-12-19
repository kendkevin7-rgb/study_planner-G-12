import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:study_planner/database_helper.dart';
import 'package:study_planner/main.dart';

String statValue(WidgetTester tester, String label) {
  final Finder card = find.ancestor(
    of: find.text(label),
    matching: find.byType(StatCard),
  );
  final Finder valueText =
      find.descendant(of: card, matching: find.byType(Text)).first;
  return tester.widget<Text>(valueText).data!;
}

Future<void> cleanDatabase() async {
  await DatabaseHelper.instance.closeDatabase();
  final String dbPath = join(await getDatabasesPath(), 'goals.db');
  final File file = File(dbPath);
  if (await file.exists()) {
    await file.delete();
  }
}

// Closes and reopens the database, then rebuilds the app from scratch.
Future<void> restartApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    await DatabaseHelper.instance.closeDatabase();
    await DatabaseHelper.instance.initDatabase();
  });
  await tester.pumpWidget(const MyApp());
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    await cleanDatabase();
    await DatabaseHelper.instance.initDatabase();
  });

  tearDown(() async {
    await DatabaseHelper.instance.closeDatabase();
  });

  testWidgets('starts empty and shows the three summary cards',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('My Study Planner'), findsOneWidget);
    expect(find.text('No goals yet. Tap + to add one.'), findsOneWidget);
    expect(find.text('Total hours'), findsOneWidget);
    expect(find.text('Completed goals'), findsOneWidget);
    expect(find.text('Remaining goals'), findsOneWidget);
    expect(statValue(tester, 'Total hours'), '0');
    expect(statValue(tester, 'Completed goals'), '0');
    expect(statValue(tester, 'Remaining goals'), '0');
  });

  testWidgets('add goal screen rejects invalid input',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('Add Goal'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Please enter a subject.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Biology');
    await tester.enterText(find.byType(TextField).at(1), 'abc');
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(
      find.text('Hours must be a number greater than 0.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField).at(1), '0');
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Add Goal'), findsOneWidget);
  });

  testWidgets('valid goal is added, stats update and survive restart',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Mathematics');
    await tester.enterText(find.byType(TextField).at(1), '3');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Mathematics'), findsOneWidget);
    expect(find.text('3 hours'), findsOneWidget);
    expect(find.text('1 goals planned'), findsOneWidget);
    expect(statValue(tester, 'Total hours'), '3');
    expect(statValue(tester, 'Completed goals'), '0');
    expect(statValue(tester, 'Remaining goals'), '1');

    await restartApp(tester);

    expect(find.text('Mathematics'), findsOneWidget);
    expect(statValue(tester, 'Total hours'), '3');
    expect(statValue(tester, 'Remaining goals'), '1');
  });

  testWidgets('toggling done updates stats and is remembered',
      (WidgetTester tester) async {
    await DatabaseHelper.instance.insertGoal({
      'subject': 'Physics',
      'hours': 2,
      'done': false,
    });

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Physics'));
    await tester.pumpAndSettle();

    Checkbox checkbox =
        tester.widget(find.byType(Checkbox).first) as Checkbox;
    expect(checkbox.value, true);
    expect(statValue(tester, 'Completed goals'), '1');
    expect(statValue(tester, 'Remaining goals'), '0');

    await restartApp(tester);

    checkbox = tester.widget(find.byType(Checkbox).first) as Checkbox;
    expect(checkbox.value, true);
    expect(statValue(tester, 'Completed goals'), '1');
  });

  testWidgets('deleting a goal removes it from the database',
      (WidgetTester tester) async {
    await DatabaseHelper.instance.insertGoal({
      'subject': 'Chemistry',
      'hours': 4,
      'done': false,
    });

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.text('Chemistry'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete).first);
    await tester.pumpAndSettle();

    expect(find.text('Chemistry'), findsNothing);
    expect(find.text('No goals yet. Tap + to add one.'), findsOneWidget);
    expect(await DatabaseHelper.instance.getGoals(), isEmpty);
  });
}
