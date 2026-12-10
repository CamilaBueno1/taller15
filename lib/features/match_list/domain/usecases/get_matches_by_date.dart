import '../../../matches/domain/football_match.dart';
import '../../../../core/utils/match_date_utils.dart';

abstract interface class MatchListRepository {
  Future<List<FootballMatch>> fetch(DateTime day);
}

class GetMatchesByDate {
  const GetMatchesByDate(this.repository);
  final MatchListRepository repository;

  Future<List<FootballMatch>> call(DateTime day) async {
    final start = calendarDay(day);
    final end = calendarDay(day, 1);
    final matches = await repository.fetch(start);
    return matches
        .where(
          (match) =>
              !match.kickoff.isBefore(start) && match.kickoff.isBefore(end),
        )
        .toList()
      ..sort((a, b) => a.kickoff.compareTo(b.kickoff));
  }
}
