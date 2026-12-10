import '../../matches/domain/football_match.dart';
import '../../../core/network/dio_client.dart';
import '../../matches/data/match_json.dart';
import '../../matches/data/sports_db_data.dart';
import '../../../core/utils/match_date_utils.dart';
import '../domain/usecases/get_matches_by_date.dart';

class MatchListRemoteDataSource {
  const MatchListRemoteDataSource(this.client);
  final DioClient client;

  Future<List<FootballMatch>> fetch(DateTime day) =>
      client.get('/matches', (data) {
        final matches = jsonObject(data)['matches'];
        if (matches is! List) {
          throw const FormatException('Lista de partidos requerida');
        }
        return matches.map((item) => decodeMatch(jsonObject(item))).toList();
      }, query: utcDateParameters(day));
}

class ApiMatchListRepository implements MatchListRepository {
  const ApiMatchListRepository(
    MatchListRemoteDataSource this.source, {
    this.backup,
  });
  const ApiMatchListRepository.sportsDb(SportsDbDataSource this.backup)
    : source = null;
  final MatchListRemoteDataSource? source;
  final SportsDbDataSource? backup;

  @override
  Future<List<FootballMatch>> fetch(DateTime day) async {
    final primary = source;
    if (primary == null) return backup!.list(day);
    final matches = await primary.fetch(day);
    final secondary = backup;
    final start = calendarDay(day);
    final end = calendarDay(day, 1);
    if (secondary == null ||
        matches.any(
          (m) => !m.kickoff.isBefore(start) && m.kickoff.isBefore(end),
        )) {
      return matches;
    }
    return secondary.list(day);
  }
}
