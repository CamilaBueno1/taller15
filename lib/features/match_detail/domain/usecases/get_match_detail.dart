import '../../../matches/domain/football_match.dart';

class MatchDetail {
  const MatchDetail(
    this.match, {
    this.matchday,
    this.venue,
    this.competitionArea,
  });
  final FootballMatch match;
  final int? matchday;
  final String? venue, competitionArea;
  String? get area => match.area ?? competitionArea;
}

abstract interface class MatchDetailRepository {
  Future<MatchDetail> fetch(
    int id, {
    MatchProvider provider = MatchProvider.footballData,
  });
}

class GetMatchDetail {
  const GetMatchDetail(this.repository);
  final MatchDetailRepository repository;

  Future<MatchDetail> call(
    int id, {
    MatchProvider provider = MatchProvider.footballData,
  }) => repository.fetch(id, provider: provider);
}
