enum MatchProvider { footballData, sportsDb }

class FootballMatch {
  const FootballMatch({
    required this.id,
    required this.competitionId,
    required this.league,
    required this.home,
    required this.away,
    required this.kickoff,
    required this.status,
    this.provider = MatchProvider.footballData,
    this.area,
    this.homeGoals,
    this.awayGoals,
    this.homeCrest,
    this.awayCrest,
    this.competitionEmblem,
  });

  final MatchProvider provider;
  final int id, competitionId;
  final String league, home, away, status;
  final DateTime kickoff;
  final String? area, homeCrest, awayCrest, competitionEmblem;
  final int? homeGoals, awayGoals;

  String get score {
    if (status == 'SCHEDULED' || status == 'TIMED') return 'VS';
    final local = homeGoals;
    final visitor = awayGoals;
    if (local == null || visitor == null || local < 0 || visitor < 0) {
      return 'VS';
    }
    return '$local – $visitor';
  }
}
