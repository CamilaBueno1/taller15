import '../domain/football_match.dart';

Map<String, dynamic> jsonObject(Object? value) {
  if (value is Map<String, dynamic>) return value;
  throw const FormatException('Objeto requerido');
}

String? optionalText(Object? value) =>
    value is String && value.trim().isNotEmpty ? value.trim() : null;

String requiredText(Object? value) {
  final text = optionalText(value);
  if (text != null) return text;
  throw const FormatException('Texto requerido');
}

int requiredId(Object? value) {
  if (value is int && value > 0) return value;
  throw const FormatException('Identificador inválido');
}

FootballMatch decodeMatch(Map<String, dynamic> json) {
  final competition = jsonObject(json['competition']);
  final area = json['area'];
  final home = jsonObject(json['homeTeam']);
  final away = jsonObject(json['awayTeam']);
  final score = json['score'];
  final fullTime = score == null ? null : jsonObject(score)['fullTime'];
  final goals = fullTime == null ? null : jsonObject(fullTime);
  final homeGoals = goals?['home'];
  final awayGoals = goals?['away'];
  final kickoff = DateTime.tryParse(requiredText(json['utcDate']));
  if (kickoff == null ||
      !kickoff.isUtc ||
      (homeGoals != null && homeGoals is! int) ||
      (awayGoals != null && awayGoals is! int)) {
    throw const FormatException('Fecha o marcador inválido');
  }
  return FootballMatch(
    id: requiredId(json['id']),
    competitionId: requiredId(competition['id']),
    league: requiredText(competition['name']),
    home: requiredText(home['name']),
    away: requiredText(away['name']),
    kickoff: kickoff,
    status: requiredText(json['status']),
    area: area == null ? null : optionalText(jsonObject(area)['name']),
    homeCrest: optionalText(home['crest']),
    awayCrest: optionalText(away['crest']),
    competitionEmblem: optionalText(competition['emblem']),
    homeGoals: homeGoals as int?,
    awayGoals: awayGoals as int?,
  );
}
