import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/cancha_mark.dart';
import '../../../../core/utils/match_date_utils.dart';
import '../../../match_detail/domain/usecases/get_match_detail.dart';
import '../../../match_detail/presentation/screens/detail_screen.dart';
import '../../../matches/domain/football_match.dart';
import '../../../matches/presentation/match_widgets.dart';
import '../../domain/usecases/get_matches_by_date.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.getMatches,
    required this.getDetail,
  });
  final GetMatchesByDate getMatches;
  final GetMatchDetail getDetail;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late DateTime _day;
  late Future<List<FootballMatch>> _matches;
  bool _picked = false;

  @override
  void initState() {
    super.initState();
    _day = calendarDay(DateTime.now());
    _matches = widget.getMatches(_day);
  }

  Future<void> _selectDate() async {
    final today = calendarDay(DateTime.now());
    final firstAllowed = calendarDay(today, -30);
    final lastAllowed = calendarDay(today, 30);
    bool isSelectable(DateTime day) =>
        !day.isBefore(firstAllowed) && !day.isAfter(lastAllowed);

    final date = await showDatePicker(
      context: context,
      initialDate: isSelectable(_day) ? _day : today,
      currentDate: today,
      firstDate: DateTime(today.year - 1),
      lastDate: DateTime(today.year + 1, 12, 31),
      selectableDayPredicate: isSelectable,
      errorInvalidText:
          'Selecciona una fecha dentro de los 30 días antes o después de hoy.',
    );
    if (!mounted || date == null) return;
    setState(() {
      _picked = true;
      _day = date;
      _matches = widget.getMatches(date);
    });
  }

  void _openMatch(FootballMatch match) {
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => DetailScreen(
          id: match.id,
          provider: match.provider,
          getDetail: widget.getDetail,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.isSameDay(_day, DateTime.now());
    final localizations = MaterialLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: constraints.maxHeight * .62,
                ),
                child: SingleChildScrollView(
                  child: PitchHeader(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          children: [
                            const CanchaMark(),
                            Text(
                              'CANCHA',
                              style: text.titleLarge?.copyWith(
                                color: warmWhite,
                                letterSpacing: 2,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          today ? 'Partidos del día' : 'Partidos por fecha',
                          style: text.headlineMedium,
                        ),
                        const SizedBox(height: 7),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: warmWhite,
                            backgroundColor: night,
                            side: const BorderSide(color: border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: _selectDate,
                          icon: const Icon(
                            Icons.calendar_today_outlined,
                            size: 17,
                            color: gold,
                          ),
                          label: Text(localizations.formatFullDate(_day)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Divider(height: 1, color: border),
              Expanded(
                child: SafeArea(
                  top: false,
                  child: FutureBuilder<List<FootballMatch>>(
                    future: _matches,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return MatchError(
                          message: 'No se pudieron cargar los partidos.',
                          error: snapshot.error,
                        );
                      }
                      final matches = snapshot.requireData;
                      if (matches.isEmpty) {
                        return MatchState(
                          icon: Icons.event_busy_outlined,
                          message: _picked
                              ? 'No hay partidos programados para esta fecha'
                              : 'No hay partidos programados en esta fecha',
                        );
                      }
                      return MatchReveal(
                        key: ValueKey(_day),
                        child: _Leagues(matches: matches, onMatch: _openMatch),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Leagues extends StatelessWidget {
  const _Leagues({required this.matches, required this.onMatch});
  final List<FootballMatch> matches;
  final ValueChanged<FootballMatch> onMatch;

  @override
  Widget build(BuildContext context) {
    final leagues = <int, List<FootballMatch>>{};
    for (final match in matches) {
      (leagues[match.competitionId] ??= []).add(match);
    }
    final groups = leagues.values.toList();
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
      itemCount:
          groups.length +
          (matches.first.provider == MatchProvider.sportsDb ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == groups.length) {
          return const Text(
            'TheSportsDB · Cobertura limitada del plan gratuito',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted),
          );
        }
        final group = groups[index];
        final league = group.first;
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Material(
            color: panel,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
              side: const BorderSide(color: border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ColoredBox(
                  color: slate,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    child: Row(
                      children: [
                        Crest(
                          url: league.competitionEmblem,
                          fallback: Icons.emoji_events_outlined,
                          size: 26,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                league.league,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              if (league.area case final area?)
                                Text(
                                  area,
                                  style: const TextStyle(
                                    color: muted,
                                    fontSize: 12,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                for (final match in group) ...[
                  const Divider(height: 1, color: border),
                  _MatchCard(match: match, onTap: () => onMatch(match)),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({required this.match, required this.onTap});
  final FootballMatch match;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 11),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  localKickoffTime(context, match.kickoff),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: muted,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right, size: 17, color: muted),
            ],
          ),
          MatchTeams(match: match),
        ],
      ),
    ),
  );
}
