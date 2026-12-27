import '../enums.dart';
import '../models.dart';

class CosmeticsData {
  static const List<CosmeticItem> all = [
    // Bats
    CosmeticItem(
      id: 'bat_classic',
      name: 'Classic Willow',
      description: 'Timeless natural grain English willow.',
      type: CosmeticType.bat,
      primaryColorHex: 0xFFE6C88A,
      secondaryColorHex: 0xFFFF6B2B,
      requiredXp: 0,
    ),
    CosmeticItem(
      id: 'bat_blaze',
      name: 'Blaze Carbon',
      description: 'Matte ember finish with neon grip.',
      type: CosmeticType.bat,
      primaryColorHex: 0xFFFF6B2B,
      secondaryColorHex: 0xFF1F2A44,
      requiredXp: 250,
    ),
    CosmeticItem(
      id: 'bat_emerald',
      name: 'Emerald Edge',
      description: 'Lightweight pro willow with green trim.',
      type: CosmeticType.bat,
      primaryColorHex: 0xFF19C37D,
      secondaryColorHex: 0xFFEAFBF3,
      requiredXp: 700,
    ),
    CosmeticItem(
      id: 'bat_gold',
      name: 'Legend Gold',
      description: 'Golden championship edition willow.',
      type: CosmeticType.bat,
      primaryColorHex: 0xFFF5C542,
      secondaryColorHex: 0xFF8B5A00,
      requiredXp: 1500,
    ),
    // Jerseys
    CosmeticItem(
      id: 'jersey_team',
      name: 'Team Official',
      description: 'Uses your chosen team colors.',
      type: CosmeticType.jersey,
      primaryColorHex: 0xFFFF6B2B,
      secondaryColorHex: 0xFF121C32,
      requiredXp: 0,
    ),
    CosmeticItem(
      id: 'jersey_navy',
      name: 'Midnight Elite',
      description: 'Deep navy & gold arcade kit.',
      type: CosmeticType.jersey,
      primaryColorHex: 0xFF17274D,
      secondaryColorHex: 0xFFF5C542,
      requiredXp: 400,
    ),
    CosmeticItem(
      id: 'jersey_jade',
      name: 'Jade Storm',
      description: 'Electric emerald striker kit.',
      type: CosmeticType.jersey,
      primaryColorHex: 0xFF0E8F64,
      secondaryColorHex: 0xFF8AF5C8,
      requiredXp: 1000,
    ),
    // Stadiums
    CosmeticItem(
      id: 'stadium_day',
      name: 'Day Stadium',
      description: 'Bright sunlit classic oval.',
      type: CosmeticType.stadium,
      primaryColorHex: 0xFF28965A,
      secondaryColorHex: 0xFF3E91D6,
      requiredXp: 0,
    ),
    CosmeticItem(
      id: 'stadium_night',
      name: 'Night Arena',
      description: 'Glowing floodlights & electric crowd.',
      type: CosmeticType.stadium,
      primaryColorHex: 0xFF15384B,
      secondaryColorHex: 0xFFFFB74D,
      requiredXp: 0,
    ),
    CosmeticItem(
      id: 'stadium_local',
      name: 'Local Ground',
      description: 'Warm neighborhood cricket charm.',
      type: CosmeticType.stadium,
      primaryColorHex: 0xFF4F8A4B,
      secondaryColorHex: 0xFFD99A4E,
      requiredXp: 0,
    ),
  ];

  static CosmeticItem byId(String id) =>
      all.firstWhere((c) => c.id == id, orElse: () => all.first);
}
