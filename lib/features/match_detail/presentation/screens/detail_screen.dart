import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../matches/presentation/match_widgets.dart';
import '../../../matches/domain/football_match.dart';
import '../../domain/usecases/get_match_detail.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen({
    super.key,
    required this.id,
    required this.getDetail,
    this.provider = MatchProvider.footballData,
  });
  final int id;
  final MatchProvider provider;
  final GetMatchDetail getDetail;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  late final Future<MatchDetail> _detail;

  @override
  void initState() {
    super.initState();
    _detail = widget.getDetail(widget.id, provider: widget.provider);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('El encuentro')),
    body: SafeArea(
      child: FutureBuilder<MatchDetail>(
        future: _detail,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return MatchError(
              message: 'No se pudo cargar el encuentro.',
              error: snapshot.error,
            );
          }
          final detail = snapshot.requireData;
          final match = detail.match;
          final date = MaterialLocalizations.of(
            context,
          ).formatFullDate(match.kickoff.toLocal());
          final fields = <(IconData, String, String)>[
            (Icons.calendar_today_outlined, 'Fecha', date),
            (Icons.schedule, 'Hora', localKickoffTime(context, match.kickoff)),
            if (detail.area case final area?)
              (Icons.public, 'País o área', area),
            if (detail.matchday case final day?)
              (Icons.numbers, 'Jornada', '$day'),
            if (detail.venue case final venue?)
              (Icons.stadium_outlined, 'Estadio', venue),
          ];
          return MatchReveal(
            child: ListView(
              children: [
                PitchHeader(
                  centered: true,
                  child: Column(
                    children: [
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 5,
                        children: [
                          Crest(
                            url: match.competitionEmblem,
                            fallback: Icons.emoji_events_outlined,
                            size: 26,
                          ),
                          Text(
                            match.league,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                      const SizedBox(height: 21),
                      MatchTeams(match: match, featured: true),
                    ],
                  ),
                ),
                const Divider(height: 1, color: border),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 17, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ficha del partido',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 10),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: panel,
                          border: Border.all(color: border),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Column(
                          children: [
                            for (var i = 0; i < fields.length; i++) ...[
                              if (i > 0)
                                const Divider(
                                  height: 1,
                                  indent: 52,
                                  endIndent: 16,
                                  color: border,
                                ),
                              ListTile(
                                leading: Icon(
                                  fields[i].$1,
                                  color: gold,
                                  size: 19,
                                ),
                                title: Text(
                                  fields[i].$2,
                                  style: const TextStyle(
                                    color: muted,
                                    fontSize: 12,
                                  ),
                                ),
                                subtitle: Text(
                                  fields[i].$3,
                                  style: const TextStyle(color: warmWhite),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}
