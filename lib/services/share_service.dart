import 'package:share_plus/share_plus.dart';

import '../core/enums.dart';
import '../core/models.dart';

class ShareService {
  static String formatMatchResult(MatchResultSummary r) {
    final status = r.playerWon ? 'WON!' : (r.isTie ? 'TIED!' : 'Good fight!');
    return [
      '🏏 CricketMania — ${r.mode.label}',
      '${r.headline} ($status)',
      '${r.playerTeamName}: ${r.playerScore}/${r.playerWickets} (${r.playerOvers} ov)',
      if (r.mode != GameMode.endlessBatting)
        '${r.opponentTeamName}: ${r.opponentScore}/${r.opponentWickets} (${r.opponentOvers} ov)',
      'Boundaries: ${r.playerFours}x4, ${r.playerSixes}x6 | Best: ${r.highestIndividualScore}*',
      'Can you beat my score in CricketMania?',
    ].join('\n');
  }

  static Future<void> shareMatchResult(MatchResultSummary r) async {
    await SharePlus.instance.share(
      ShareParams(
        text: formatMatchResult(r),
        subject: 'CricketMania Match Result',
      ),
    );
  }

  static Future<void> shareDailyChallenge(
    String dateKey,
    int target,
    int bestScore,
  ) async {
    final text = [
      '🏏 CricketMania Daily Challenge ($dateKey)',
      'Target: $target runs',
      'My Best: $bestScore runs',
      'Play offline & beat my mark!',
    ].join('\n');
    await SharePlus.instance.share(
      ShareParams(text: text, subject: 'CricketMania Daily Challenge'),
    );
  }
}
