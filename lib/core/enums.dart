enum GameMode {
  quickMatch,
  superOver,
  endlessBatting,
  chaseMaster,
  career,
  tournament,
  dailyChallenge,
  passAndPlay,
  practice,
}

enum Difficulty { rookie, pro, expert, legend }

enum ShotType { defensive, grounded, lofted }

enum ShotDirection { straight, cover, onDrive, pull, cut, sweep, hook }

enum TimingRating { perfect, good, early, late, missed }

enum DeliveryType {
  normalPace,
  fast,
  yorker,
  bouncer,
  goodLength,
  slower,
  inswing,
  outswing,
  offSpin,
  legSpin,
}

enum DeliveryLength { yorker, full, goodLength, short, bouncer }

enum DeliveryLine { wideOff, outsideOff, offStump, middle, legStump, wideLeg }

enum PitchType { balanced, bouncy, spinning, batting }

enum StadiumTheme { dayStadium, nightStadium, localGround }

enum DismissalType { bowled, caught, lbw, runOut, stumped }

enum ExtraType { none, wide, noBall }

enum CareerRank {
  rookie,
  clubPlayer,
  domesticPlayer,
  professional,
  internationalStar,
  cricketLegend,
}

enum MatchFormat { battingOnly, fullMatch }

enum CosmeticType { bat, jersey, stadium }

enum MatchRole { batter, bowler, allRounder, keeper }

extension GameModeX on GameMode {
  String get label => switch (this) {
    GameMode.quickMatch => 'Quick Match',
    GameMode.superOver => 'Super Over',
    GameMode.endlessBatting => 'Endless Batting',
    GameMode.chaseMaster => 'Chase Master',
    GameMode.career => 'Career Mode',
    GameMode.tournament => 'Tournament',
    GameMode.dailyChallenge => 'Daily Challenge',
    GameMode.passAndPlay => 'Pass & Play',
    GameMode.practice => 'Practice Mode',
  };

  String get subtitle => switch (this) {
    GameMode.quickMatch => '1–20 overs • Batting or Full Match',
    GameMode.superOver => '6 balls • 2 wickets • High tension',
    GameMode.endlessBatting => 'Keep swinging until dismissed',
    GameMode.chaseMaster => '32 thrilling target scenarios',
    GameMode.career => 'Rookie to Cricket Legend journey',
    GameMode.tournament => '8-team league & knockout trophy',
    GameMode.dailyChallenge => 'Fresh deterministic daily target',
    GameMode.passAndPlay => '2 friends on one device',
    GameMode.practice => 'Unlimited balls & timing lab',
  };
}

extension DifficultyX on Difficulty {
  String get label => switch (this) {
    Difficulty.rookie => 'Rookie',
    Difficulty.pro => 'Pro',
    Difficulty.expert => 'Expert',
    Difficulty.legend => 'Legend',
  };

  double get speedMultiplier => switch (this) {
    Difficulty.rookie => 0.85,
    Difficulty.pro => 1.0,
    Difficulty.expert => 1.15,
    Difficulty.legend => 1.28,
  };

  double get timingWindowScale => switch (this) {
    Difficulty.rookie => 1.55,
    Difficulty.pro => 1.12,
    Difficulty.expert => 0.90,
    Difficulty.legend => 0.76,
  };

  double get aiSkill => switch (this) {
    Difficulty.rookie => 0.38,
    Difficulty.pro => 0.56,
    Difficulty.expert => 0.72,
    Difficulty.legend => 0.85,
  };

  double get xpMultiplier => switch (this) {
    Difficulty.rookie => 1.0,
    Difficulty.pro => 1.25,
    Difficulty.expert => 1.6,
    Difficulty.legend => 2.0,
  };
}

extension DeliveryTypeX on DeliveryType {
  String get label => switch (this) {
    DeliveryType.normalPace => 'Normal Pace',
    DeliveryType.fast => 'Express Fast',
    DeliveryType.yorker => 'Yorker',
    DeliveryType.bouncer => 'Bouncer',
    DeliveryType.goodLength => 'Good Length',
    DeliveryType.slower => 'Slower Ball',
    DeliveryType.inswing => 'Inswing',
    DeliveryType.outswing => 'Outswing',
    DeliveryType.offSpin => 'Off-Spin',
    DeliveryType.legSpin => 'Leg-Spin',
  };

  String get shortLabel => switch (this) {
    DeliveryType.normalPace => 'Pace',
    DeliveryType.fast => 'Fast',
    DeliveryType.yorker => 'Yorker',
    DeliveryType.bouncer => 'Bouncer',
    DeliveryType.goodLength => 'Good',
    DeliveryType.slower => 'Slower',
    DeliveryType.inswing => 'Inswing',
    DeliveryType.outswing => 'Outswing',
    DeliveryType.offSpin => 'Off-Spin',
    DeliveryType.legSpin => 'Leg-Spin',
  };

  bool get isSpin =>
      this == DeliveryType.offSpin || this == DeliveryType.legSpin;
}

extension PitchTypeX on PitchType {
  String get label => switch (this) {
    PitchType.balanced => 'Balanced',
    PitchType.bouncy => 'Green / Bouncy',
    PitchType.spinning => 'Dusty / Spin',
    PitchType.batting => 'Flat / Batting',
  };

  String get hint => switch (this) {
    PitchType.balanced => 'Even bounce & swing',
    PitchType.bouncy => 'Extra pace & carry',
    PitchType.spinning => 'Sharp turn & slower pace',
    PitchType.batting => 'True bounce for big shots',
  };
}

extension StadiumThemeX on StadiumTheme {
  String get label => switch (this) {
    StadiumTheme.dayStadium => 'Day Stadium',
    StadiumTheme.nightStadium => 'Night Arena',
    StadiumTheme.localGround => 'Local Ground',
  };
}

extension CareerRankX on CareerRank {
  String get label => switch (this) {
    CareerRank.rookie => 'Rookie',
    CareerRank.clubPlayer => 'Club Player',
    CareerRank.domesticPlayer => 'Domestic Player',
    CareerRank.professional => 'Professional',
    CareerRank.internationalStar => 'International Star',
    CareerRank.cricketLegend => 'Cricket Legend',
  };

  int get xpThreshold => switch (this) {
    CareerRank.rookie => 0,
    CareerRank.clubPlayer => 250,
    CareerRank.domesticPlayer => 700,
    CareerRank.professional => 1500,
    CareerRank.internationalStar => 2800,
    CareerRank.cricketLegend => 4500,
  };
}

extension ShotDirectionX on ShotDirection {
  String get label => switch (this) {
    ShotDirection.straight => 'Straight',
    ShotDirection.cover => 'Cover',
    ShotDirection.onDrive => 'On Drive',
    ShotDirection.pull => 'Pull',
    ShotDirection.cut => 'Cut',
    ShotDirection.sweep => 'Sweep',
    ShotDirection.hook => 'Hook',
  };

  /// Field angle in radians where 0 is straight down the ground,
  /// negative is off-side (right for right-hander), positive is leg-side (left).
  double get fieldAngle => switch (this) {
    ShotDirection.straight => 0.0,
    ShotDirection.cover => -0.68,
    ShotDirection.cut => -1.32,
    ShotDirection.onDrive => 0.58,
    ShotDirection.sweep => 1.05,
    ShotDirection.pull => 1.28,
    ShotDirection.hook => 1.62,
  };
}
