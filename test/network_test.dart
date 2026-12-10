import 'package:flutter/foundation.dart';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/matches/domain/football_match.dart';
import 'package:flutter_application_1/core/errors/app_exception.dart';
import 'package:flutter_application_1/core/network/dio_client.dart';
import 'package:flutter_application_1/core/utils/match_date_utils.dart';
import 'package:flutter_application_1/features/match_detail/data/match_detail_data.dart';
import 'package:flutter_application_1/features/match_list/data/match_list_data.dart';
import 'package:flutter_application_1/features/matches/data/sports_db_data.dart';
import 'package:flutter_application_1/features/match_list/domain/usecases/get_matches_by_date.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);
  final ResponseBody Function(RequestOptions) respond;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(String value, [int status = 200]) => ResponseBody.fromString(
  value,
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

String _match(int id, DateTime time) =>
    '''
{"id":$id,"area":{"name":"Ecuador"},"competition":{"id":5,"name":"Liga","emblem":"https://crests.football-data.org/PL.png"},
"homeTeam":{"name":"Local","crest":"https://crests.football-data.org/531.svg"},"awayTeam":{"name":"Visitante"},
"utcDate":"${time.toUtc().toIso8601String()}","status":"TIMED",
"score":{"fullTime":{"home":null,"away":null}},"stage":"FINAL","matchday":1}
''';

void main() {
  test(
    'usa TheSportsDB para un día vacío y consulta el estadio por su propio ID',
    () async {
      final day = DateTime(2026, 12, 10);
      final kickoff = DateTime(day.year, day.month, day.day, 12).toUtc();
      final event =
          '''
{"idEvent":"10","idLeague":"5","strLeague":"Liga","strHomeTeam":"Local",
"strAwayTeam":"Visitante","strTimestamp":"${kickoff.toIso8601String().replaceFirst('Z', '')}",
"strHomeTeamBadge":"https://example.com/home.png","strAwayTeamBadge":"https://example.com/away.png",
"strLeagueBadge":"https://example.com/league.png",
"strCountry":"País del estadio","strVenue":"Estadio Central","strStatus":"FT",
"intHomeScore":"0","intAwayScore":"0","intRound":"4"}
''';
      final primary = _Adapter((options) {
        if (options.path == '/matches/10') return _json(_match(10, kickoff));
        return _json('{"matches":[]}');
      });
      final secondary = _Adapter((options) {
        if (options.path == '/lookupleague.php') {
          return _json(
            '{"leagues":[{"idLeague":"5","strCountry":"Área de la liga"}]}',
          );
        }
        return _json('{"events":[$event]}');
      });
      final client = DioClient(token: 'test-token', adapter: primary);
      final sports = SportsDbDataSource(DioClient.sportsDb(adapter: secondary));
      final list = GetMatchesByDate(
        ApiMatchListRepository(
          MatchListRemoteDataSource(client),
          backup: sports,
        ),
      );
      final match = (await list(day)).single;
      expect(match.provider, MatchProvider.sportsDb);
      expect(match.kickoff, kickoff);
      expect(match.score, '0 – 0');
      expect(
        secondary.requests.first.uri.path,
        '/api/v1/json/123/eventsday.php',
      );
      expect(secondary.requests.first.headers['X-Auth-Token'], isNull);

      final detail = ApiMatchDetailRepository(
        MatchDetailRemoteDataSource(client),
        sports,
      );
      final backupResult = await detail.fetch(
        match.id,
        provider: match.provider,
      );
      expect(backupResult.venue, 'Estadio Central');
      expect(match.homeCrest, 'https://example.com/home.png');
      expect(match.awayCrest, 'https://example.com/away.png');
      expect(match.competitionEmblem, 'https://example.com/league.png');
      expect(backupResult.match.homeCrest, match.homeCrest);
      expect(backupResult.match.awayCrest, match.awayCrest);
      expect(backupResult.area, 'Área de la liga');
      expect(backupResult.matchday, 4);
      expect(primary.requests.map((r) => r.path), ['/matches']);
      expect(
        secondary.requests
            .where((r) => r.path == '/lookupevent.php')
            .single
            .queryParameters,
        {'id': '10'},
      );

      expect(
        (await detail.fetch(10)).match.provider,
        MatchProvider.footballData,
      );
      expect(primary.requests.last.path, '/matches/10');
    },
  );

  test('un fallo HTTP de Football-Data.org no activa el respaldo', () async {
    final primary = _Adapter((_) => _json('{}', 429));
    final secondary = _Adapter((_) => _json('{"events":null}'));
    final repository = ApiMatchListRepository(
      MatchListRemoteDataSource(
        DioClient(token: 'test-token', adapter: primary),
      ),
      backup: SportsDbDataSource(DioClient.sportsDb(adapter: secondary)),
    );
    await expectLater(
      repository.fetch(DateTime(2026, 12, 10)),
      throwsA(isA<AppException>()),
    );
    expect(secondary.requests, isEmpty);
  });

  test(
    'el detalle toma el área oficial de la liga y reutiliza sus metadatos',
    () async {
      final day = DateTime(2026, 5, 1);
      final adapter = _Adapter((options) {
        if (options.path == '/competitions/5') {
          return _json('{"id":5,"area":{"name":"Ecuador"}}');
        }
        final id = int.parse(options.path.split('/').last);
        return _json(
          _match(id, day).replaceFirst('"area":{"name":"Ecuador"},', ''),
        );
      });
      final source = MatchDetailRemoteDataSource(
        DioClient(token: 'test-token', adapter: adapter),
      );
      final first = await source.fetch(10);
      final second = await source.fetch(11);
      expect(first.area, 'Ecuador');
      expect(second.area, 'Ecuador');
      expect(adapter.requests.map((r) => r.path), [
        '/matches/10',
        '/competitions/5',
        '/matches/11',
      ]);
    },
  );

  test('el marcador distingue partidos sin resultado y ceros reales', () {
    FootballMatch match(String status, int? home, int? away) => FootballMatch(
      id: 1,
      competitionId: 1,
      league: 'Liga',
      home: 'Local',
      away: 'Visitante',
      kickoff: DateTime.utc(2026, 1, 1),
      status: status,
      homeGoals: home,
      awayGoals: away,
    );
    expect(match('TIMED', 0, 0).score, 'VS');
    expect(match('IN_PLAY', 1, null).score, 'VS');
    expect(match('IN_PLAY', 1, 0).score, '1 – 0');
    expect(match('FINISHED', 0, 0).score, '0 – 0');
  });

  test('registra el diagnóstico HTTP sin token ni contenido remoto', () async {
    final messages = <String>[];
    final original = debugPrint;
    debugPrint = (message, {wrapWidth}) {
      if (message != null) messages.add(message);
    };
    addTearDown(() => debugPrint = original);
    final adapter = _Adapter((_) => _json('{"message":"dato privado"}', 429));
    final source = MatchListRemoteDataSource(
      DioClient(token: 'test-token', adapter: adapter),
    );
    await expectLater(
      source.fetch(DateTime.now()),
      throwsA(isA<AppException>()),
    );
    expect(messages.single, contains('GET /matches'));
    expect(messages.single, contains('HTTP 429'));
    expect(messages.single, isNot(contains('test-token')));
    expect(messages.single, isNot(contains('dato privado')));
  });

  test(
    'autenticación y timeouts compartidos; detalle por ID sin jornada eliminatoria',
    () async {
      final day = DateTime(2026, 5, 1);
      final adapter = _Adapter(
        (options) => options.path == '/matches/10'
            ? _json(_match(10, day))
            : _json('{"matches":[]}'),
      );
      final client = DioClient(token: 'test-token', adapter: adapter);
      expect(await MatchListRemoteDataSource(client).fetch(day), isEmpty);
      final detail = await MatchDetailRemoteDataSource(client).fetch(10);
      expect(detail.match.id, 10);
      expect(detail.match.score, 'VS');
      expect(
        detail.match.homeCrest,
        'https://crests.football-data.org/531.svg',
      );
      expect(detail.match.awayCrest, isNull);
      expect(
        detail.match.competitionEmblem,
        'https://crests.football-data.org/PL.png',
      );
      expect(detail.matchday, isNull);
      expect(detail.venue, isNull);
      expect(adapter.requests.map((r) => r.uri.path), [
        '/v4/matches',
        '/v4/matches/10',
      ]);
      for (final request in adapter.requests) {
        expect(request.headers['X-Auth-Token'], 'test-token');
        expect(request.connectTimeout, const Duration(seconds: 10));
        expect(request.sendTimeout, const Duration(seconds: 10));
        expect(request.receiveTimeout, const Duration(seconds: 15));
      }
    },
  );

  test('intervalo UTC exclusivo y filtrado del día local', () async {
    final day = DateTime(2026, 5, 1);
    final next = calendarDay(day, 1);
    final before = day.subtract(const Duration(seconds: 1));
    final adapter = _Adapter(
      (_) => _json(
        '{"matches":[${_match(9, before)},${_match(10, day)},${_match(11, next)}]}',
      ),
    );
    final useCase = GetMatchesByDate(
      ApiMatchListRepository(
        MatchListRemoteDataSource(
          DioClient(token: 'test-token', adapter: adapter),
        ),
      ),
    );
    final result = await useCase(day);
    expect(result.map((m) => m.id), [10]);
    expect(result.single.kickoff.toLocal(), day);
    final query = adapter.requests.single.uri.queryParameters;
    expect(query, utcDateParameters(day));
    final from = DateTime.parse("${query['dateFrom']}T00:00:00Z");
    final to = DateTime.parse("${query['dateTo']}T00:00:00Z");
    expect(from.isAfter(day), isFalse);
    expect(from.add(const Duration(days: 1)).isAfter(day), isTrue);
    expect(to.isBefore(next), isFalse);
    expect(to.subtract(const Duration(days: 1)).isBefore(next), isTrue);
  });

  test('token ausente evita la petición', () async {
    final adapter = _Adapter((_) => _json('{"matches":[]}'));
    final client = DioClient(token: ' ', adapter: adapter);
    await expectLater(
      MatchListRemoteDataSource(client).fetch(DateTime.now()),
      throwsA(isA<AppException>()),
    );
    expect(adapter.requests, isEmpty);
  });

  for (final type in [
    DioExceptionType.connectionTimeout,
    DioExceptionType.receiveTimeout,
    DioExceptionType.sendTimeout,
  ]) {
    test('traduce $type sin reintento', () async {
      final adapter = _Adapter(
        (options) => throw DioException(requestOptions: options, type: type),
      );
      final client = DioClient(token: 'test-token', adapter: adapter);
      await expectLater(
        MatchListRemoteDataSource(client).fetch(DateTime.now()),
        throwsA(
          isA<AppException>().having(
            (e) => e.detail,
            'detalle',
            contains('agotado'),
          ),
        ),
      );
      expect(adapter.requests, hasLength(1));
    });
  }

  test(
    'traduce HTTP 429 y distingue formato inválido de lista vacía',
    () async {
      for (final (body, status, expected) in [
        ('{}', 429, 'HTTP 429'),
        ('{"matches":null}', 200, 'inválida'),
        ('{"matches":[{"id":10}]}', 200, 'inválida'),
        ('{', 200, 'inválida'),
      ]) {
        final adapter = _Adapter((_) => _json(body, status));
        final source = MatchListRemoteDataSource(
          DioClient(token: 'test-token', adapter: adapter),
        );
        await expectLater(
          source.fetch(DateTime.now()),
          throwsA(
            isA<AppException>().having(
              (e) => e.detail,
              'detalle',
              contains(expected),
            ),
          ),
        );
        expect(adapter.requests, hasLength(1));
      }
    },
  );
}
