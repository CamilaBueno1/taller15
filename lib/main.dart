import 'package:material_ui/material_ui.dart';

import 'core/network/dio_client.dart';
import 'core/theme/app_theme.dart';
import 'features/match_detail/data/match_detail_data.dart';
import 'features/match_detail/domain/usecases/get_match_detail.dart';
import 'features/match_list/data/match_list_data.dart';
import 'features/match_list/domain/usecases/get_matches_by_date.dart';
import 'features/match_list/presentation/screens/home_screen.dart';
import 'features/matches/data/sports_db_data.dart';

void main() {
  const token = String.fromEnvironment('FOOTBALL_API_TOKEN');
  final client = DioClient(token: token);
  final backup = SportsDbDataSource(DioClient.sportsDb());
  runApp(
    CanchaApp(
      getMatches: GetMatchesByDate(
        token.trim().isEmpty
            ? ApiMatchListRepository.sportsDb(backup)
            : ApiMatchListRepository(
                MatchListRemoteDataSource(client),
                backup: backup,
              ),
      ),
      getDetail: GetMatchDetail(
        ApiMatchDetailRepository(MatchDetailRemoteDataSource(client), backup),
      ),
    ),
  );
}

class CanchaApp extends StatelessWidget {
  const CanchaApp({
    super.key,
    required this.getMatches,
    required this.getDetail,
  });
  final GetMatchesByDate getMatches;
  final GetMatchDetail getDetail;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'CANCHA',
    debugShowCheckedModeBanner: false,
    theme: canchaTheme,
    locale: const Locale('es'),
    supportedLocales: const [Locale('es')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: HomeScreen(getMatches: getMatches, getDetail: getDetail),
  );
}
