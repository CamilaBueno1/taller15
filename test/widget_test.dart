import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/matches/domain/football_match.dart';
import 'package:flutter_application_1/core/errors/app_exception.dart';
import 'package:flutter_application_1/core/utils/match_date_utils.dart';
import 'package:flutter_application_1/features/match_detail/domain/usecases/get_match_detail.dart';
import 'package:flutter_application_1/features/match_list/domain/usecases/get_matches_by_date.dart';
import 'package:flutter_application_1/main.dart';

class _ListRepository implements MatchListRepository {
  _ListRepository(this.respond);
  final Future<List<FootballMatch>> Function(DateTime) respond;
  final dates = <DateTime>[];

  @override
  Future<List<FootballMatch>> fetch(DateTime day) {
    dates.add(day);
    return respond(day);
  }
}

class _DetailRepository implements MatchDetailRepository {
  _DetailRepository({this.optionalFields = true});
  final bool optionalFields;
  final ids = <int>[];

  @override
  Future<MatchDetail> fetch(
    int id, {
    MatchProvider provider = MatchProvider.footballData,
  }) async {
    ids.add(id);
    return MatchDetail(
      _match(DateTime.now()),
      matchday: optionalFields ? 7 : null,
      venue: optionalFields ? 'Estadio Central' : null,
    );
  }
}

FootballMatch _match(DateTime day, {bool scheduled = false}) => FootballMatch(
  id: scheduled ? 2 : 1,
  competitionId: scheduled ? 2 : 1,
  league: scheduled ? 'Liga del Sur' : 'Liga del Norte',
  home: scheduled ? 'Equipo Costa' : 'Equipo Sierra',
  away: scheduled ? 'Equipo Río' : 'Equipo Valle',
  kickoff: DateTime(day.year, day.month, day.day, 14, 5).toUtc(),
  status: scheduled ? 'TIMED' : 'FINISHED',
  area: 'Ecuador',
  homeGoals: scheduled ? null : 2,
  awayGoals: scheduled ? null : 1,
);

Future<void> _pump(
  WidgetTester tester,
  _ListRepository list, [
  _DetailRepository? detail,
]) => tester.pumpWidget(
  CanchaApp(
    getMatches: GetMatchesByDate(list),
    getDetail: GetMatchDetail(detail ?? _DetailRepository()),
  ),
);

Future<DatePickerDialog> _openPicker(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.calendar_today_outlined));
  // Advance through the dialog entrance even if the list is still loading.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  return tester.widget<DatePickerDialog>(find.byType(DatePickerDialog));
}

Future<void> _pick(WidgetTester tester) async {
  final picker = await _openPicker(tester);
  final today = calendarDay(DateTime.now());
  final target = today.day == 1 ? 2 : today.day - 1;
  await tester.tap(find.text('$target').first);
  final localizations = MaterialLocalizations.of(
    tester.element(find.byType(DatePickerDialog)),
  );
  await tester.tap(
    find.text(picker.confirmText ?? localizations.okButtonLabel),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('las dos pantallas se adaptan a un teléfono compacto', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _pump(tester, _ListRepository((day) async => [_match(day)]));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Equipo Sierra'));
    await tester.pumpAndSettle();
    expect(find.text('Ficha del partido'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('solo muestra el resultado de la última fecha confirmada', (
    tester,
  ) async {
    final original = Completer<List<FootballMatch>>();
    late DateTime selected;
    final list = _ListRepository((day) {
      if (DateUtils.isSameDay(day, DateTime.now())) return original.future;
      selected = day;
      return Future.value([_match(day)]);
    });
    await _pump(tester, list);
    await _pick(tester);
    final label = MaterialLocalizations.of(
      tester.element(find.text('Equipo Sierra')),
    ).formatFullDate(selected);
    original.complete([]);
    await tester.pumpAndSettle();
    expect(find.text(label), findsOneWidget);
    expect(find.text('Equipo Sierra'), findsOneWidget);
    expect(list.dates, hasLength(2));
  });

  testWidgets('HU01-CA01 consulta inicial y presentación por liga', (
    tester,
  ) async {
    final list = _ListRepository(
      (day) async => [_match(day), _match(day, scheduled: true)],
    );
    await _pump(tester, list);
    await tester.pumpAndSettle();
    expect(list.dates, [calendarDay(DateTime.now())]);
    for (final label in [
      'Liga del Norte',
      'Liga del Sur',
      'Equipo Sierra',
      'Equipo Valle',
      'Equipo Costa',
      'Equipo Río',
      '2 – 1',
      'VS',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('14:05'), findsNWidgets(2));
  });

  testWidgets('HU01-CA02 vacío inicial', (tester) async {
    await _pump(tester, _ListRepository((_) async => []));
    await tester.pumpAndSettle();
    expect(
      find.text('No hay partidos programados en esta fecha'),
      findsOneWidget,
    );
  });

  testWidgets('HU01-CA03 mensaje y detalle técnico', (tester) async {
    await _pump(
      tester,
      _ListRepository((_) async => throw const AppException('HTTP 429.')),
    );
    await tester.pumpAndSettle();
    expect(find.text('No se pudieron cargar los partidos.'), findsOneWidget);
    expect(find.text('HTTP 429.'), findsOneWidget);
  });

  testWidgets('HU01-CA04 carga hasta que termina la consulta', (tester) async {
    final pending = Completer<List<FootballMatch>>();
    await _pump(tester, _ListRepository((_) => pending.future));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.complete([]);
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('HU02-CA01 consulta confirmada con partidos', (tester) async {
    final list = _ListRepository((day) async => [_match(day)]);
    await _pump(tester, list);
    await tester.pumpAndSettle();
    await _pick(tester);
    expect(list.dates, hasLength(2));
    expect(list.dates.last, isNot(list.dates.first));
    expect(find.text('Partidos por fecha'), findsOneWidget);
    expect(find.text('Equipo Sierra'), findsOneWidget);
  });

  testWidgets('HU02-CA02 consulta confirmada vacía', (tester) async {
    await _pump(tester, _ListRepository((_) async => []));
    await tester.pumpAndSettle();
    await _pick(tester);
    expect(
      find.text('No hay partidos programados para esta fecha'),
      findsOneWidget,
    );
  });

  testWidgets('HU02-CA03 rango e inicial dinámicos', (tester) async {
    final list = _ListRepository((_) async => []);
    await _pump(tester, list);
    await tester.pumpAndSettle();
    await _pick(tester);
    final picker = await _openPicker(tester);
    final today = calendarDay(DateTime.now());
    expect(picker.firstDate, DateTime(today.year - 1));
    expect(picker.lastDate, DateTime(today.year + 1, 12, 31));
    expect(picker.initialDate, list.dates.last);
    final selectable = picker.selectableDayPredicate!;
    for (final offset in [-30, 0, 30]) {
      expect(selectable(calendarDay(today, offset)), isTrue);
    }
    for (final offset in [-31, 31]) {
      expect(selectable(calendarDay(today, offset)), isFalse);
    }
  });

  testWidgets(
    'HU02-CA03 navega a un mes fuera del rango y mantiene visible el día inactivo',
    (tester) async {
      final list = _ListRepository((_) async => []);
      await _pump(tester, list);
      await tester.pumpAndSettle();
      final picker = await _openPicker(tester);
      final dialog = find.byType(DatePickerDialog);
      final localizations = MaterialLocalizations.of(tester.element(dialog));
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byTooltip(localizations.nextMonthTooltip));
        await tester.pumpAndSettle();
      }
      final today = list.dates.single;
      final nextMonth = DateTime(today.year, today.month + 2);
      expect(
        find.text(localizations.formatMonthYear(nextMonth)),
        findsOneWidget,
      );
      final inactive = find.descendant(of: dialog, matching: find.text('15'));
      expect(inactive, findsOneWidget);
      expect(
        find.ancestor(
          of: inactive,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.enabled == false,
          ),
        ),
        findsWidgets,
      );
      await tester.tap(inactive, warnIfMissed: false);
      await tester.tap(
        find.text(picker.confirmText ?? localizations.okButtonLabel),
      );
      await tester.pumpAndSettle();
      expect(list.dates, [today, today]);
    },
  );

  testWidgets(
    'HU02-CA03 rechaza fechas inválidas y fuera de rango por teclado',
    (tester) async {
      final list = _ListRepository((_) async => []);
      await _pump(tester, list);
      await tester.pumpAndSettle();
      final picker = await _openPicker(tester);
      final dialog = find.byType(DatePickerDialog);
      final localizations = MaterialLocalizations.of(tester.element(dialog));
      await tester.tap(find.byTooltip(localizations.inputDateModeButtonLabel));
      await tester.pumpAndSettle();
      final input = find.byType(TextField);
      final confirm = find.text(
        picker.confirmText ?? localizations.okButtonLabel,
      );
      await tester.enterText(input, '31/02/2026');
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(find.text(localizations.invalidDateFormatLabel), findsOneWidget);

      final today = list.dates.single;
      for (final offset in [-31, 31]) {
        await tester.enterText(
          input,
          localizations.formatCompactDate(calendarDay(today, offset)),
        );
        await tester.tap(confirm);
        await tester.pumpAndSettle();
        expect(find.text(picker.errorInvalidText!), findsOneWidget);
        expect(list.dates, [today]);
      }

      final boundary = calendarDay(today, 30);
      await tester.enterText(input, localizations.formatCompactDate(boundary));
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(list.dates, [today, boundary]);
    },
  );

  testWidgets('HU02-CA04 cancelar conserva la consulta', (tester) async {
    final list = _ListRepository((day) async => [_match(day)]);
    await _pump(tester, list);
    await tester.pumpAndSettle();
    await _openPicker(tester);
    final localizations = MaterialLocalizations.of(
      tester.element(find.byType(DatePickerDialog)),
    );
    await tester.tap(find.text(localizations.cancelButtonLabel));
    await tester.pumpAndSettle();
    expect(list.dates, [calendarDay(DateTime.now())]);
    expect(find.text('Partidos del día'), findsOneWidget);
    expect(find.text('Equipo Sierra'), findsOneWidget);
  });

  testWidgets(
    'HU03-CA01 CA02 CA03 abre por ID, presenta campos y conserva la lista',
    (tester) async {
      final detail = _DetailRepository();
      final list = _ListRepository((day) async => [_match(day)]);
      await _pump(tester, list, detail);
      await tester.pumpAndSettle();
      await _pick(tester);
      await tester.tap(find.text('Equipo Sierra'));
      await tester.pumpAndSettle();
      expect(detail.ids, [1]);
      expect(find.byType(BackButton), findsOneWidget);
      expect(find.text('El encuentro'), findsOneWidget);
      final context = tester.element(find.text('El encuentro'));
      final date = MaterialLocalizations.of(
        context,
      ).formatFullDate(_match(DateTime.now()).kickoff.toLocal());
      for (final label in [
        'Equipo Sierra',
        'Equipo Valle',
        '2 – 1',
        'Ecuador',
        'Liga del Norte',
        'Jornada',
        '7',
        'Estadio Central',
        date,
        '14:05',
      ]) {
        expect(find.text(label), findsWidgets);
      }
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(list.dates, hasLength(2));
      await tester.tap(find.text('Equipo Sierra'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(detail.ids, [1, 1]);
      expect(list.dates, hasLength(2));
      expect(find.text('Partidos por fecha'), findsOneWidget);
      expect(find.text('Equipo Sierra'), findsOneWidget);
    },
  );

  testWidgets('HU03-CA04 omite jornada y estadio ausentes', (tester) async {
    await _pump(
      tester,
      _ListRepository((day) async => [_match(day)]),
      _DetailRepository(optionalFields: false),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Equipo Sierra'));
    await tester.pumpAndSettle();
    expect(find.text('Jornada'), findsNothing);
    expect(find.text('Estadio'), findsNothing);
    expect(find.byType(ListTile), findsNWidgets(3));
  });
}
