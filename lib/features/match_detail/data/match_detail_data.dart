import '../../../core/network/dio_client.dart';
import '../../matches/data/match_json.dart';
import '../../matches/data/sports_db_data.dart';
import '../../matches/domain/football_match.dart';
import '../domain/usecases/get_match_detail.dart';

class MatchDetailRemoteDataSource {
  MatchDetailRemoteDataSource(this.client);
  final DioClient client;
  final _areas = <int, Future<String?>>{};

  Future<MatchDetail> fetch(int id) async {
    final detail = await client.get('/matches/$id', (data) {
      final json = jsonObject(data);
      final match = decodeMatch(json);
      if (match.id != id) throw const FormatException('ID inesperado');
      final stage = json['stage'];
      final matchday = json['matchday'];
      return MatchDetail(
        match,
        matchday:
            (stage == null ||
                    stage == 'REGULAR_SEASON' ||
                    stage == 'GROUP_STAGE' ||
                    stage == 'LEAGUE_STAGE') &&
                matchday is int &&
                matchday > 0
            ? matchday
            : null,
        venue: optionalText(json['venue']),
      );
    });
    final match = detail.match;
    if (match.area != null) return detail;

    final area = await _competitionArea(match.competitionId);
    return MatchDetail(
      match,
      matchday: detail.matchday,
      venue: detail.venue,
      competitionArea: area,
    );
  }

  Future<String?> _competitionArea(int id) async {
    final pending = _areas.putIfAbsent(
      id,
      () => client.get('/competitions/$id', (data) {
        final competition = jsonObject(data);
        if (requiredId(competition['id']) != id) {
          throw const FormatException('ID de competición inesperado');
        }
        final area = competition['area'];
        return area == null ? null : optionalText(jsonObject(area)['name']);
      }),
    );
    try {
      return await pending;
    } catch (_) {
      if (identical(_areas[id], pending)) _areas.remove(id);
      rethrow;
    }
  }
}

class ApiMatchDetailRepository implements MatchDetailRepository {
  const ApiMatchDetailRepository(this.source, this.backup);
  final MatchDetailRemoteDataSource source;
  final SportsDbDataSource backup;

  @override
  Future<MatchDetail> fetch(
    int id, {
    MatchProvider provider = MatchProvider.footballData,
  }) => switch (provider) {
    MatchProvider.footballData => source.fetch(id),
    MatchProvider.sportsDb => backup.detail(id),
  };
}
