import '../../../core/errors/app_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/utils/match_date_utils.dart';
import '../../match_detail/domain/usecases/get_match_detail.dart';
import '../domain/football_match.dart';
import 'match_json.dart';

class SportsDbDataSource {
  SportsDbDataSource(this.client);
  final DioClient client;
  final _leagueAreas = <int, String?>{};

  Future<List<FootballMatch>> list(DateTime day) async {
    final start = calendarDay(day).toUtc();
    final last = calendarDay(
      day,
      1,
    ).toUtc().subtract(const Duration(microseconds: 1));
    final matches = <int, FootballMatch>{};
    for (
      var utcDay = DateTime.utc(start.year, start.month, start.day);
      !utcDay.isAfter(last);
      utcDay = utcDay.add(const Duration(days: 1))
    ) {
      final page = await client.get(
        '/eventsday.php',
        (data) {
          final rows = _rows(data, 'events');
          return rows.map((row) => _match(jsonObject(row))).toList();
        },
        query: {'d': utcDay.toIso8601String().split('T').first, 's': 'Soccer'},
      );
      for (final match in page) {
        matches[match.id] = match;
      }
    }
    return matches.values.toList();
  }

  Future<MatchDetail> detail(int id) async {
    final result = await client.get('/lookupevent.php', (data) {
      final rows = _rows(data, 'events');
      if (rows.isEmpty) {
        throw const AppException('El proveedor no encontró el encuentro.');
      }
      final event = jsonObject(rows.first);
      final match = _match(event);
      if (match.id != id) throw const FormatException('ID inesperado');
      final round = _number(event['intRound']);
      return MatchDetail(
        match,
        matchday: round != null && round > 0 ? round : null,
        venue: optionalText(event['strVenue']),
      );
    }, query: {'id': '$id'});

    final league = result.match.competitionId;
    if (!_leagueAreas.containsKey(league)) {
      _leagueAreas[league] = await client.get('/lookupleague.php', (data) {
        final rows = _rows(data, 'leagues');
        if (rows.isEmpty) return null;
        final metadata = jsonObject(rows.first);
        if (requiredId(_number(metadata['idLeague'])) != league) {
          throw const FormatException('ID de competición inesperado');
        }
        return optionalText(metadata['strCountry']);
      }, query: {'id': '$league'});
    }
    return MatchDetail(
      result.match,
      matchday: result.matchday,
      venue: result.venue,
      competitionArea: _leagueAreas[league],
    );
  }

  List<dynamic> _rows(Object? data, String key) {
    final body = jsonObject(data);
    final value = body[key];
    if (value == null && body.containsKey(key)) return const [];
    if (value is List) return value;
    throw const FormatException('Lista ausente o inválida');
  }

  int? _number(Object? value) => switch (value) {
    int number => number,
    String text => int.tryParse(text.trim()),
    _ => null,
  };

  FootballMatch _match(Map<String, dynamic> event) {
    var timestamp = optionalText(event['strTimestamp']);
    if (timestamp == null) {
      final date = requiredText(event['dateEvent']);
      final time = requiredText(event['strTime']);
      timestamp = '${date}T$time';
    }
    // TheSportsDB returns UTC, including timestamps without a zone suffix.
    final hasZone = RegExp(r'(?:[zZ]|[+-]\d{2}:?\d{2})$').hasMatch(timestamp);
    final kickoff = DateTime.tryParse(hasZone ? timestamp : '${timestamp}Z');
    if (kickoff == null) throw const FormatException('Fecha inválida');
    final rawStatus = optionalText(event['strStatus'])?.toUpperCase();
    final hasStarted = switch (rawStatus) {
      '1H' ||
      'HT' ||
      '2H' ||
      'ET' ||
      'BT' ||
      'P' ||
      'FT' ||
      'AET' ||
      'PEN' ||
      'LIVE' ||
      'IN PLAY' ||
      'MATCH FINISHED' ||
      'FINISHED' => true,
      _ => false,
    };
    return FootballMatch(
      id: requiredId(_number(event['idEvent'])),
      competitionId: requiredId(_number(event['idLeague'])),
      league: requiredText(event['strLeague']),
      home: requiredText(event['strHomeTeam']),
      away: requiredText(event['strAwayTeam']),
      kickoff: kickoff,
      status: hasStarted ? rawStatus! : 'SCHEDULED',
      homeGoals: _number(event['intHomeScore']),
      awayGoals: _number(event['intAwayScore']),
      homeCrest: optionalText(event['strHomeTeamBadge']),
      awayCrest: optionalText(event['strAwayTeamBadge']),
      competitionEmblem: optionalText(event['strLeagueBadge']),
      provider: MatchProvider.sportsDb,
    );
  }
}
