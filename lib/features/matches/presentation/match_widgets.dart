import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/football_match.dart';

class PitchHeader extends StatelessWidget {
  const PitchHeader({super.key, required this.child, this.centered = false});
  final Widget child;
  final bool centered;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: ColoredBox(
      color: panel,
      child: CustomPaint(
        painter: _PitchPainter(centered),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 21),
          child: child,
        ),
      ),
    ),
  );
}

class _PitchPainter extends CustomPainter {
  const _PitchPainter(this.centered);
  final bool centered;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(
      size.width * (centered ? .50 : .87),
      size.height * .58,
    );
    final field = Rect.fromCenter(center: origin, width: 330, height: 245);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const RadialGradient(
          colors: [slate, panel],
          center: Alignment(.72, -.6),
          radius: .92,
        ).createShader(Offset.zero & size),
    );
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(-.40);
    canvas.scale(1, .67);
    canvas.translate(-origin.dx, -origin.dy);
    for (var lane = 0; lane < 6; lane += 2) {
      canvas.drawRect(
        Rect.fromLTWH(field.left + lane * 55, field.top, 55, field.height),
        Paint()..color = const Color(0x0CFFFFFF),
      );
    }
    final lines = Paint()
      ..color = const Color(0x367E96AB)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawRect(field, lines);
    canvas.drawLine(field.topCenter, field.bottomCenter, lines);
    canvas.drawCircle(origin, 34, lines);
    for (final x in [field.left, field.right - 56]) {
      canvas.drawRect(Rect.fromLTWH(x, origin.dy - 55, 56, 110), lines);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PitchPainter oldDelegate) =>
      oldDelegate.centered != centered;
}

class Crest extends StatelessWidget {
  const Crest({
    super.key,
    required this.url,
    required this.fallback,
    this.size = 35,
  });
  final String? url;
  final IconData fallback;
  final double size;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url ?? '');
    Widget placeholder() => Icon(fallback, color: muted, size: size * .74);
    final Widget image;
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      image = placeholder();
    } else if (uri.path.toLowerCase().endsWith('.svg')) {
      image = SvgPicture.network(
        uri.toString(),
        fit: BoxFit.contain,
        placeholderBuilder: (_) => placeholder(),
        errorBuilder: (_, _, _) => placeholder(),
      );
    } else {
      image = Image.network(
        uri.toString(),
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => placeholder(),
        frameBuilder: (context, child, frame, synchronous) =>
            synchronous || frame != null ? child : placeholder(),
      );
    }
    return ExcludeSemantics(
      child: SizedBox.square(dimension: size, child: image),
    );
  }
}

class MatchTeams extends StatelessWidget {
  const MatchTeams({super.key, required this.match, this.featured = false});
  final FootballMatch match;
  final bool featured;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: _Team(
          name: match.home,
          crest: match.homeCrest,
          label: featured ? 'Local' : null,
        ),
      ),
      Flexible(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: night,
              border: Border.all(color: border),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              child: Text(
                match.score,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: gold,
                  fontSize: featured ? 27 : 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.45,
                ),
              ),
            ),
          ),
        ),
      ),
      Expanded(
        child: _Team(
          name: match.away,
          crest: match.awayCrest,
          label: featured ? 'Visitante' : null,
        ),
      ),
    ],
  );
}

class _Team extends StatelessWidget {
  const _Team({required this.name, required this.crest, required this.label});
  final String name;
  final String? crest, label;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Crest(
        url: crest,
        fallback: Icons.shield_outlined,
        size: label == null ? 34 : 55,
      ),
      const SizedBox(height: 6),
      Text(
        name,
        textAlign: TextAlign.center,
        style: label == null
            ? Theme.of(context).textTheme.titleSmall
            : Theme.of(context).textTheme.titleMedium,
      ),
      if (label case final value?)
        Text(value, style: const TextStyle(color: muted, fontSize: 12)),
    ],
  );
}

class MatchState extends StatelessWidget {
  const MatchState({
    super.key,
    required this.message,
    required this.icon,
    this.detail,
  });
  final String message;
  final IconData icon;
  final String? detail;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              color: panel,
              shape: BoxShape.circle,
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Icon(icon, color: detail == null ? muted : gold, size: 26),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (detail case final description?) ...[
            const SizedBox(height: 6),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted),
            ),
          ],
        ],
      ),
    ),
  );
}

class MatchError extends StatelessWidget {
  const MatchError({super.key, required this.message, required this.error});
  final String message;
  final Object? error;

  @override
  Widget build(BuildContext context) {
    final cause = error;
    return MatchState(
      message: message,
      icon: Icons.warning_amber_rounded,
      detail: cause is AppException
          ? cause.detail
          : 'Error inesperado al procesar la consulta.',
    );
  }
}

class MatchReveal extends StatelessWidget {
  const MatchReveal({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      builder: (_, opacity, child) => Opacity(opacity: opacity, child: child),
      child: child,
    );
  }
}

String localKickoffTime(BuildContext context, DateTime kickoff) =>
    MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(kickoff.toLocal()),
      alwaysUse24HourFormat: true,
    );
