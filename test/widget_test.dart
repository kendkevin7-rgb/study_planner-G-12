import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:study_planner/main.dart';

void main() {
  testWidgets('app shows the goals and the FAB adds a sample goal',
      (WidgetTester tester) async {
    await tester.pumpWidget(MyApp());

    expect(find.text('My Study Planner'), findsOneWidget);
    expect(find.text('Mathematics'), findsOneWidget);
    expect(find.byType(ListTile), findsNWidgets(3));

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pump();

    expect(find.byType(ListTile), findsNWidgets(4));
  });

  testWidgets('tapping a goal tile marks it as done',
      (WidgetTester tester) async {
    await tester.pumpWidget(MyApp());

    await tester.tap(find.text('Mathematics'));
    await tester.pump();

    Checkbox firstCheckbox =
        tester.widget(find.byType(Checkbox).first) as Checkbox;
    expect(firstCheckbox.value, true);
  });

  testWidgets('delete icon removes a goal', (WidgetTester tester) async {
    await tester.pumpWidget(MyApp());

    await tester.tap(find.byIcon(Icons.delete).first);
    await tester.pump();

    expect(find.byType(ListTile), findsNWidgets(2));
  });
}
