import 'package:flutter_test/flutter_test.dart';
import 'package:liftlog/shared/material.dart';
import 'package:liftlog/app.dart';
import 'package:liftlog/features/exercises/data/tracker_repository.dart';
import '../support/database.dart';

void main() {
  testWidgets('empty state, creation and inline set validation', (
    tester,
  ) async {
    final db = (await tester.runAsync(testDatabase))!;
    addTearDown(db.close);
    final repository = TrackerRepository(db);
    await tester.pumpWidget(LiftlogApp(repository: repository));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    expect(find.text('Create your first exercise'), findsOneWidget);
    await tester.tap(find.text('Create your first exercise'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Exercise name'),
      'Bench Press',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Bench Press'), findsOneWidget);
    await tester.tap(find.text('Bench Press'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save entry'));
    await tester.tap(find.text('Save entry'));
    await tester.pumpAndSettle();
    expect(find.text('Use 0 or more kg'), findsOneWidget);
    expect(find.text('Positive reps; max 1 decimal'), findsOneWidget);
    expect(
      await repository.history((await repository.exercises()).single.id),
      isEmpty,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Weight (kg)'),
      '80',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Repetitions'),
      '10',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Note (optional)'),
      'First session back',
    );
    await tester.ensureVisible(find.text('Save entry'));
    await tester.tap(find.text('Save entry'));
    await tester.pumpAndSettle();
    expect(find.text('Entry saved'), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      0,
    );
    final saved = (await repository.history(
      (await repository.exercises()).single.id,
    )).single;
    expect(saved.sets.single.grams, 80000);
    expect(saved.note, 'First session back');
    await tester.tap(find.text('Bench Press'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('First session back'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Workout creation inherits filters and saving keeps them', (
    tester,
  ) async {
    final db = (await tester.runAsync(testDatabase))!;
    addTearDown(db.close);
    final repository = TrackerRepository(db);
    await repository.saveLocation('Gym 1');
    await repository.saveLocation('Gym 2');
    await repository.saveSplit('Push');
    final gym = (await repository.locations()).first;
    final split = (await repository.splits()).single;
    await repository.saveExercise('Overhead Press', {
      split.id,
    }, locationId: gym.id);
    await repository.saveExercise(
      'Squat',
      {},
      locationId: (await repository.locations()).last.id,
    );
    await tester.pumpWidget(LiftlogApp(repository: repository));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All splits'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Push').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Any location'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gym 1').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New exercise'));
    await tester.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    expect(
      tester
          .widget<CheckboxListTile>(
            find.widgetWithText(CheckboxListTile, 'Push'),
          )
          .value,
      isTrue,
    );
    expect(
      find.descendant(of: dialog, matching: find.text('Gym 1')),
      findsOneWidget,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Exercise name'),
      'Bench Press',
    );
    final note = find.widgetWithText(TextField, 'Note (optional)');
    await tester.enterText(note, 'Use the bench by the mirror');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final exercise = (await repository.exercises(search: 'bench')).single;
    expect(exercise.locationId, gym.id);
    expect(await repository.memberships(exercise.id), {split.id});
    expect(exercise.note, 'Use the bench by the mirror');
    await tester.enterText(
      find.widgetWithText(TextField, 'Search exercises'),
      'bench',
    );
    await tester.pumpAndSettle();
    expect(find.text('Squat'), findsNothing);
    await tester.tap(find.text('Bench Press'));
    await tester.pumpAndSettle();
    expect(find.text('Use the bench by the mirror'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Weight (kg)'),
      '80',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Repetitions'),
      '7.5',
    );
    await tester.ensureVisible(find.text('Save entry'));
    await tester.tap(find.text('Save entry'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      0,
    );
    expect(find.text('Squat'), findsNothing);
    expect(find.text('Overhead Press'), findsNothing);
    expect(find.text('Push'), findsOneWidget);
    expect(find.text('Gym 1'), findsOneWidget);
    expect(find.text('bench'), findsOneWidget);
    expect(await repository.history(exercise.id), hasLength(1));
  });
}
