import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async'; // Required for Future.delayed and Timer
import 'dart:math'; // Required for max() and min()

// --- RPG Placeholder Images ---
const String _kPlayerImageUrl = 'https://www.gstatic.com/flutter-onestack-prototype/genui/example_1.jpg';
const String _kWeaponImageUrl = 'https://www.gstatic.com/flutter-onestack-prototype/genui/example_1.jpg';
const String _kArmorImageUrl = 'https://www.gstatic.com/flutter-onestack-prototype/genui/example_1.jpg';
const String _kCompanionImageUrl = 'https://www.gstatic.com/flutter-onestack-prototype/genui/example_1.jpg';
const String _kEnemyImageUrl = 'https://www.gstatic.com/flutter-onestack-prototype/genui/example_1.jpg';
const String _kDungeonImageUrl = 'https://www.gstatic.com/flutter-onestack-prototype/genui/example_1.jpg';
const String _kSpellImageUrl = 'https://www.gstatic.com/flutter-onestack-prototype/genui/example_1.jpg'; // Placeholder for spells

// --- RPG Data Models ---

/// Defines the type of an equipment item.
enum EquipmentType { weapon, armor }

/// Represents a single piece of equipment that a player can own and equip.
class Equipment {
  final String id; // Unique identifier for equipment
  final String name;
  final EquipmentType type;
  final int attackBonus;
  final int defenseBonus;
  final int cost;
  final String imageUrl;
  final String description;

  const Equipment({
    required this.id,
    required this.name,
    required this.type,
    this.attackBonus = 0,
    this.defenseBonus = 0,
    required this.cost,
    required this.imageUrl,
    required this.description,
  });
}

/// Defines the type of effect a spell can have.
enum SpellEffectType { damage, heal, buff, debuff }

/// Represents a spell that a player can learn and cast.
class Spell {
  final String id; // Unique identifier for spell
  final String name;
  final String description;
  final int cost; // Gold cost to learn
  final int baseMpCost; // Base MP cost to cast
  final int baseEffectValue; // Base damage/heal value, can be 0 for buffs
  final SpellEffectType effectType;
  final String imageUrl;

  const Spell({
    required this.id,
    required this.name,
    required this.description,
    required this.cost,
    required this.baseMpCost,
    required this.baseEffectValue,
    required this.effectType,
    required this.imageUrl,
  });
}

/// Represents a non-player character (NPC) companion that assists the player.
class Companion {
  final String id; // Unique identifier for companion
  final String name;
  int level;
  int autoAttackDamage; // Passive damage contribution per auto-combat tick
  int healAmount; // Passive healing contribution per auto-combat tick
  int cost;
  final String imageUrl;
  final String description;

  Companion({
    required this.id,
    required this.name,
    this.level = 1,
    this.autoAttackDamage = 1,
    this.healAmount = 0, // Default to 0 for companions that don't heal
    required this.cost,
    required this.imageUrl,
    required this.description,
  });

  /// Increases the companion's level and passive attack/healing.
  void levelUp() {
    level++;
    autoAttackDamage += 1; // Increase damage contribution
    healAmount += 1; // Increase healing contribution
  }
}

/// Represents the player character, including their stats, level, and equipped items.
class Player extends ChangeNotifier {
  String name;
  int level;
  late int currentHealth; // This is the mutable health value, set in constructor body
  int baseAttack; // Base attack before equipment and attributes
  int baseDefense; // Base defense before equipment and attributes
  int currentExperience;
  int experienceToNextLevel;

  Equipment? equippedWeapon;
  Equipment? equippedArmor;

  // Attributes
  int strength; // Força
  int dexterity; // Destreza
  int intelligence; // Inteligência
  int constitution; // Constituição
  int perception; // Percepção
  int attributePoints; // Points to spend on attributes

  // Skills
  final Map<String, int> _skills; // Changed the initial skills

  // Magic
  late int currentMagicPoints; // Set in constructor body
  int spellPoints; // Points to spend on leveling up spells
  final Map<String, int> _spells; // New map for spells

  Player({
    this.name = 'Herói',
    this.level = 1,
    int? initialHealth, // Use this for custom initial health, otherwise default to full effectiveMaxHealth
    this.baseAttack = 10,
    this.baseDefense = 5,
    this.currentExperience = 0,
    this.experienceToNextLevel = 100,
    this.equippedWeapon,
    this.equippedArmor,
    this.strength = 10,
    this.dexterity = 10,
    this.intelligence = 10,
    this.constitution = 10,
    this.perception = 10,
    this.attributePoints = 0,
    this.spellPoints = 0, // Initialize spell points
    int? initialMagicPoints,
  })  : _skills = <String, int>{
          'Liderança': 1, // Influence over companions, better quest rewards
          'Furtividade': 1, // Chance to avoid combat, find hidden paths
          'Negociação': 1, // Better prices in shops (buy/sell)
          'Primeiros Socorros': 1, // Small passive healing bonus, or enhanced healing item effect
        },
        _spells = <String, int>{}, // Initialize as empty, RpgGameData will populate defaults
        // These are set in the constructor body, as they depend on other 'this' members
        // (intelligence, constitution) which are finalized after initializer list.
        // We use 'late' to indicate they will be initialized before use.
        super() {
    currentHealth = initialHealth?.clamp(0, effectiveMaxHealth) ?? effectiveMaxHealth;
    currentMagicPoints = initialMagicPoints?.clamp(0, effectiveMaxMagicPoints) ?? effectiveMaxMagicPoints;
  }

  // Internal helper for max health calculation
  int _calculateEffectiveMaxHealthInternal() {
    return (100 + (level - 1) * 20) + (constitution - 10) * 10;
  }

  // New getter for max magic points (derived from Intelligence)
  int get effectiveMaxMagicPoints => (10 + (intelligence - 10) * 5).clamp(1, 999); // Minimum 1 MP

  // Getters using new attribute calculations
  int get effectiveMaxHealth => _calculateEffectiveMaxHealthInternal();
  int get effectiveAttack => baseAttack + (equippedWeapon?.attackBonus ?? 0) + (strength - 10) * 2;
  int get effectiveDefense => baseDefense + (equippedArmor?.defenseBonus ?? 0) + (dexterity - 10) * 1;

  /// Reduces the player's current health, ensuring it doesn't go below zero.
  void takeDamage(int damage) {
    currentHealth = (currentHealth - damage).clamp(0, effectiveMaxHealth);
  }

  /// Increases the player's current health, ensuring it doesn't exceed effectiveMaxHealth.
  /// Returns the actual amount healed.
  int heal(int amount) {
    final int healthBefore = currentHealth;
    currentHealth = (currentHealth + amount).clamp(0, effectiveMaxHealth);
    return currentHealth - healthBefore;
  }

  /// Restores player's magic points.
  void restoreMagicPoints(int amount) {
    currentMagicPoints = (currentMagicPoints + amount).clamp(0, effectiveMaxMagicPoints);
  }

  /// Consumes magic points. Returns true if successful, false if not enough MP.
  bool consumeMagicPoints(int amount) {
    if (currentMagicPoints >= amount) {
      currentMagicPoints -= amount;
      return true;
    }
    return false;
  }

  /// Adds experience points to the player. Returns true if the player leveled up.
  bool addExperience(int exp) {
    currentExperience += exp;
    if (currentExperience >= experienceToNextLevel) {
      levelUp();
      return true; // Leveled up
    }
    return false; // Did not level up
  }

  /// Increases the player's level, boosts stats, and scales experience requirements.
  void levelUp() {
    // Removed @override as Player does not inherit a levelUp method from ChangeNotifier
    level++;
    // Adjust current health based on the new effectiveMaxHealth
    final int oldEffectiveMaxHealth = effectiveMaxHealth; // This will use the OLD level
    baseAttack += 5; // Base attack also increases from leveling up
    baseDefense += 3; // Base defense also increases from leveling up

    final int newEffectiveMaxHealth = _calculateEffectiveMaxHealthInternal(); // This uses the NEW level
    currentHealth = min(currentHealth + (newEffectiveMaxHealth - oldEffectiveMaxHealth), newEffectiveMaxHealth);
    if (currentHealth <= 0) currentHealth = newEffectiveMaxHealth; // Full heal if defeated at level up.

    currentExperience = currentExperience - experienceToNextLevel;
    experienceToNextLevel = (experienceToNextLevel * 1.5).toInt();
    attributePoints += 2; // Grant attribute points on level up
    spellPoints += 1; // Grant spell points on level up

    // Restore MP on level up to new max (which depends on current intelligence, not level)
    currentMagicPoints = effectiveMaxMagicPoints; // Fill to current max MP
  }

  void addAttribute(String attributeName) {
    if (attributePoints <= 0) return;

    switch (attributeName) {
      case 'Força':
        strength++;
        break;
      case 'Destreza':
        dexterity++;
        break;
      case 'Inteligência':
        intelligence++;
        // If intelligence increases, effectiveMaxMagicPoints increases, refill MP to new max
        currentMagicPoints = effectiveMaxMagicPoints;
        break;
      case 'Constituição':
        constitution++;
        // If constitution increases, effectiveMaxHealth increases, refill HP to new max
        currentHealth = effectiveMaxHealth;
        break;
      case 'Percepção':
        perception++;
        break;
      default:
        return;
    }
    attributePoints--;
    notifyListeners(); // Notify listeners as attributes and potentially HP/MP have changed
  }

  void addSkillLevel(String skillName) {
    if (attributePoints <= 0) return; // Still using attribute points for skills for simplicity, as before
    _skills.update(skillName, (int value) => value + 1, ifAbsent: () => 1);
    attributePoints--;
    notifyListeners();
  }

  int getSkillLevel(String skillName) => _skills[skillName] ?? 0;
  Map<String, int> get skills => Map<String, int>.unmodifiable(_skills);

  void addSpellLevel(String spellName) {
    if (spellPoints <= 0) return;
    _spells.update(spellName, (int value) => value + 1, ifAbsent: () => 1);
    spellPoints--;
    notifyListeners();
  }

  int getSpellLevel(String spellName) => _spells[spellName] ?? 0;
  Map<String, int> get spells => Map<String, int>.unmodifiable(_spells);
}

/// Represents an enemy character with combat stats and rewards.
class Enemy {
  final String id; // Unique identifier for enemy type
  final String name;
  int currentHealth;
  int maxHealth;
  final int attack;
  final int defense;
  final int rewardGold;
  final int rewardExperience;
  final String imageUrl;
  final String description;

  Enemy({
    required this.id,
    required this.name,
    required this.currentHealth,
    required this.maxHealth,
    required this.attack,
    required this.defense,
    required this.rewardGold,
    required this.rewardExperience,
    required this.imageUrl,
    required this.description,
  });

  /// Reduces the enemy's current health, ensuring it doesn't go below zero.
  void takeDamage(int damage) {
    currentHealth = (currentHealth - damage).clamp(0, maxHealth);
  }

  /// Checks if the enemy has been defeated.
  bool get isDefeated => currentHealth <= 0;
}

/// Represents a template for an enemy within a specific dungeon.
class DungeonEnemyTemplate {
  final String id;
  final String name;
  final int baseHealth;
  final int baseAttack;
  final int baseDefense;
  final int baseRewardGold;
  final int baseRewardExperience;
  final String imageUrl;
  final String description;

  const DungeonEnemyTemplate({
    required this.id,
    required this.name,
    required this.baseHealth,
    required this.baseAttack,
    required this.baseDefense,
    required this.baseRewardGold,
    required this.baseRewardExperience,
    required this.imageUrl,
    required this.description,
  });
}

/// Represents a dungeon that the player can enter to fight enemies.
class Dungeon {
  final String id;
  final String name;
  final String description;
  final int requiredPlayerLevel;
  final int baseEnemyLevel; // Reference level for scaling enemies in this dungeon
  final List<DungeonEnemyTemplate> enemyTemplates;
  final String imageUrl;

  const Dungeon({
    required this.id,
    required this.name,
    required this.description,
    required this.requiredPlayerLevel,
    required this.baseEnemyLevel,
    required this.enemyTemplates,
    required this.imageUrl,
  });
}

// Scaling factors for dungeon enemies
const double _healthScaleFactor = 0.1; // 10% health increase per level difference
const double _attackScaleFactor = 0.05; // 5% attack increase per level difference
const double _defenseScaleFactor = 0.02; // 2% defense increase per level difference
const double _goldScaleFactor = 0.03; // 3% gold increase per level difference
const double _expScaleFactor = 0.04; // 4% exp increase per level difference

/// Enum to categorize different types of combat effects for floating text.
enum CombatEffectType { damageToEnemy, damageToPlayer, healPlayer, mpRestorePlayer }

/// Represents a pending combat effect to be displayed in the UI.
class _PendingCombatEffect {
  final CombatEffectType type;
  final int value;
  final Key key; // Unique key for widget identification

  _PendingCombatEffect({required this.type, required this.value}) : key = UniqueKey();
}

/// Defines whose turn it is in combat.
enum CombatTurn {
  player,
  enemy,
  resolving, // Indicates a state where actions are being processed or waiting for a delay
  playerDefeated, // Player was defeated
  enemyDefeated, // Enemy was defeated
}

/// DATA_MODEL
/// Manages the entire state of the RPG game, including player, enemies,
/// inventory, team, and combat mechanics.
class RpgGameData extends ChangeNotifier {
  Player _player;
  int _gold;
  Enemy? _currentEnemy;
  final List<Equipment> _inventory;
  final List<Companion> _team;
  final List<Spell> _learnedSpells; // Spells the player has learned (actual Spell objects)
  final List<String> _combatLog;

  Dungeon? _activeDungeon; // The dungeon the player is currently in
  int _currentDungeonEnemyIndex; // Index of the current enemy in the active dungeon's template list

  CombatTurn _currentTurn; // Whose turn it is
  bool _playerIsDefending; // Flag for player's defend action
  bool _isProcessingTurn; // Flag to prevent multiple actions during turn resolution

  final List<_PendingCombatEffect> _pendingCombatEffects; // List to store effects for UI to consume

  // Companion level up cost (moved from method to class constant)
  static const int companionLevelUpCost = 100;
  static const int healItemCost = 50;
  static const int healItemAmount = 25; // Base heal amount for "item" action

  // Shop items definitions
  final List<Equipment> _availableEquipment = <Equipment>[
    Equipment(
        id: 'sword1',
        name: 'Espada Curta',
        type: EquipmentType.weapon,
        attackBonus: 10,
        cost: 100,
        imageUrl: _kWeaponImageUrl,
        description: 'Uma espada básica, boa para iniciantes.'),
    Equipment(
        id: 'armor1',
        name: 'Armadura de Couro',
        type: EquipmentType.armor,
        defenseBonus: 10,
        cost: 120,
        imageUrl: _kArmorImageUrl,
        description: 'Armadura leve para proteção básica.'),
    Equipment(
        id: 'sword2',
        name: 'Machado Pesado',
        type: EquipmentType.weapon,
        attackBonus: 25,
        cost: 500,
        imageUrl: _kWeaponImageUrl,
        description: 'Um machado que causa grande dano.'),
    Equipment(
        id: 'armor2',
        name: 'Cota de Malha',
        type: EquipmentType.armor,
        defenseBonus: 25,
        cost: 600,
        imageUrl: _kArmorImageUrl,
        description: 'Oferece proteção sólida contra ataques.'),
    Equipment(
        id: 'longsword',
        name: 'Espada Longa',
        attackBonus: 18,
        cost: 300,
        type: EquipmentType.weapon,
        imageUrl: _kWeaponImageUrl,
        description: 'Uma espada bem balanceada para combate.'),
    Equipment(
        id: 'bow',
        name: 'Arco Longo',
        type: EquipmentType.weapon,
        attackBonus: 15,
        cost: 280,
        imageUrl: _kWeaponImageUrl,
        description: 'Um arco para ataques à distância.'),
    Equipment(
        id: 'plate_armor',
        name: 'Armadura de Placas',
        defenseBonus: 40,
        cost: 1200,
        type: EquipmentType.armor,
        imageUrl: _kArmorImageUrl,
        description: 'Armadura pesada que oferece excelente defesa.'),
    Equipment(
        id: 'mage_robe',
        name: 'Túnica de Mago',
        type: EquipmentType.armor,
        defenseBonus: 8,
        cost: 150,
        imageUrl: _kArmorImageUrl,
        description: 'Leve túnica, favorita de conjuradores.'),
  ];

  final List<Companion> _availableCompanions = <Companion>[
    Companion(
        id: 'comp1',
        name: 'Aprendiz de Guerreiro',
        autoAttackDamage: 2,
        healAmount: 0,
        cost: 150,
        imageUrl: _kCompanionImageUrl,
        description: 'Um jovem guerreiro que te ajuda em combate.'),
    Companion(
        id: 'comp2',
        name: 'Mago Iniciante',
        autoAttackDamage: 4,
        healAmount: 0,
        cost: 300,
        imageUrl: _kCompanionImageUrl,
        description: 'Um mago com feitiços de dano automático.'),
    Companion(
        id: 'healer_apprentice',
        name: 'Curandeiro Aprendiz',
        autoAttackDamage: 1,
        healAmount: 5,
        cost: 200,
        imageUrl: _kCompanionImageUrl,
        description: 'Um curandeiro em treinamento que oferece pequeno suporte.'),
    Companion(
        id: 'rogue_recruit',
        name: 'Recruta Ladino',
        autoAttackDamage: 3,
        healAmount: 0,
        cost: 250,
        imageUrl: _kCompanionImageUrl,
        description: 'Um ladino ágil, bom em ataques rápidos.'),
    Companion(
        id: 'knight_guard',
        name: 'Guarda Cavaleiro',
        autoAttackDamage: 5,
        healAmount: 0,
        cost: 450,
        imageUrl: _kCompanionImageUrl,
        description: 'Um cavaleiro honrado que protege a equipe.'),
  ];

  final List<Spell> _availableSpells = <Spell>[
    Spell(
        id: 'fireball_spell',
        name: 'Bola de Fogo',
        description: 'Atira uma bola de fogo explosiva nos inimigos.',
        cost: 200,
        baseMpCost: 10,
        baseEffectValue: 20,
        effectType: SpellEffectType.damage,
        imageUrl: _kSpellImageUrl),
    Spell(
        id: 'minor_heal_spell',
        name: 'Cura Menor',
        description: 'Restaura uma pequena quantidade de sua saúde.',
        cost: 150,
        baseMpCost: 8,
        baseEffectValue: 20,
        effectType: SpellEffectType.heal,
        imageUrl: _kSpellImageUrl),
    Spell(
        id: 'arcane_shield_spell',
        name: 'Escudo Arcane',
        description: 'Cria um escudo mágico que aumenta sua defesa temporariamente.',
        cost: 250,
        baseMpCost: 12,
        baseEffectValue: 10, // Example: +10 defense
        effectType: SpellEffectType.buff,
        imageUrl: _kSpellImageUrl),
    Spell(
        id: 'lightning_bolt_spell',
        name: 'Raio',
        description: 'Invoca um raio para atingir um único inimigo.',
        cost: 350,
        baseMpCost: 15,
        baseEffectValue: 35,
        effectType: SpellEffectType.damage,
        imageUrl: _kSpellImageUrl),
    Spell(
        id: 'greater_heal_spell',
        name: 'Cura Maior',
        description: 'Restaura uma grande quantidade de sua saúde.',
        cost: 400,
        baseMpCost: 20,
        baseEffectValue: 50,
        effectType: SpellEffectType.heal,
        imageUrl: _kSpellImageUrl),
  ];

  // List of available dungeons
  final List<Dungeon> _availableDungeons = <Dungeon>[
    Dungeon(
      id: 'forest_dungeon',
      name: 'Floresta Sombria',
      description: 'Uma floresta onde goblins espreitam.',
      requiredPlayerLevel: 1,
      baseEnemyLevel: 1,
      imageUrl: _kDungeonImageUrl,
      enemyTemplates: <DungeonEnemyTemplate>[
        DungeonEnemyTemplate(
            id: 'goblin_forest',
            name: 'Goblin da Floresta',
            baseHealth: 50,
            baseAttack: 5,
            baseDefense: 1,
            baseRewardGold: 10,
            baseRewardExperience: 20,
            imageUrl: _kEnemyImageUrl,
            description: 'Um goblin comum da floresta.'),
        DungeonEnemyTemplate(
            id: 'wolf_forest',
            name: 'Lobo Selvagem',
            baseHealth: 70,
            baseAttack: 8,
            baseDefense: 2,
            baseRewardGold: 15,
            baseRewardExperience: 25,
            imageUrl: _kEnemyImageUrl,
            description: 'Um lobo ágil e perigoso.'),
        DungeonEnemyTemplate(
            id: 'goblin_chieftain',
            name: 'Chefe Goblin',
            baseHealth: 100,
            baseAttack: 12,
            baseDefense: 3,
            baseRewardGold: 30,
            baseRewardExperience: 50,
            imageUrl: _kEnemyImageUrl,
            description: 'O líder dos goblins, mais forte que os outros.'),
      ],
    ),
    Dungeon(
      id: 'mountain_pass',
      name: 'Passagem da Montanha',
      description: 'Um caminho rochoso habitado por orcs e trolls.',
      requiredPlayerLevel: 5,
      baseEnemyLevel: 5,
      imageUrl: _kDungeonImageUrl,
      enemyTemplates: <DungeonEnemyTemplate>[
        DungeonEnemyTemplate(
            id: 'orc_grunt',
            name: 'Orc Guerreiro',
            baseHealth: 150,
            baseAttack: 15,
            baseDefense: 5,
            baseRewardGold: 50,
            baseRewardExperience: 80,
            imageUrl: _kEnemyImageUrl,
            description: 'Um orc robusto com um machado.'),
        DungeonEnemyTemplate(
            id: 'mountain_troll',
            name: 'Troll da Montanha',
            baseHealth: 200,
            baseAttack: 20,
            baseDefense: 8,
            baseRewardGold: 70,
            baseRewardExperience: 100,
            imageUrl: _kEnemyImageUrl,
            description: 'Um troll grande e resistente.'),
        DungeonEnemyTemplate(
            id: 'orc_shaman',
            name: 'Xamã Orc',
            baseHealth: 180,
            baseAttack: 22,
            baseDefense: 6,
            baseRewardGold: 90,
            baseRewardExperience: 120,
            imageUrl: _kEnemyImageUrl,
            description: 'Um orc com magia negra.'),
      ],
    ),
  ];

  /// Initializes the game state with starting values for player, gold, and no active dungeon.
  RpgGameData()
      : _player = Player(), // Player constructor now handles initial health based on attributes
        _gold = 200, // Starting gold
        _inventory = <Equipment>[],
        _team = <Companion>[],
        _learnedSpells = <Spell>[], // Initialize learned spells list
        _combatLog = <String>[],
        _currentEnemy = null,
        _activeDungeon = null,
        _currentDungeonEnemyIndex = -1,
        _currentTurn = CombatTurn.resolving, // Default to resolving when not in combat
        _playerIsDefending = false,
        _isProcessingTurn = false,
        _pendingCombatEffects = <_PendingCombatEffect>[] {
    // Add default spells to _learnedSpells and ensure _player._spells map is updated
    final List<String> defaultSpellNames = <String>['Bola de Fogo', 'Cura Menor', 'Escudo Arcane'];
    for (final String spellName in defaultSpellNames) {
      final Spell spell = _availableSpells.firstWhere((Spell s) => s.name == spellName,
          orElse: () =>
              throw Exception('Default spell "$spellName" not found in _availableSpells')); // Ensure spell exists
      if (!_learnedSpells.any((Spell s) => s.id == spell.id)) {
        _learnedSpells.add(spell);
        // Ensure player also has this spell at level 1 in their level-tracking map
        _player._spells.putIfAbsent(spell.name, () => 1);
      }
    }
    _player.addListener(notifyListeners); // Listen to player changes for MP/HP
  }

  // Getters for game state
  Player get player => _player;
  int get gold => _gold;
  Enemy? get currentEnemy => _currentEnemy;
  List<Equipment> get inventory => List<Equipment>.unmodifiable(_inventory);
  List<Companion> get team => List<Companion>.unmodifiable(_team);
  List<Spell> get learnedSpells => List<Spell>.unmodifiable(_learnedSpells);
  List<String> get combatLog => List<String>.unmodifiable(_combatLog);
  List<Equipment> get availableEquipment => List<Equipment>.unmodifiable(_availableEquipment);
  List<Companion> get availableCompanions => List<Companion>.unmodifiable(_availableCompanions);
  List<Spell> get availableSpells => List<Spell>.unmodifiable(_availableSpells);
  List<Dungeon> get availableDungeons => List<Dungeon>.unmodifiable(_availableDungeons);
  Dungeon? get activeDungeon => _activeDungeon;
  CombatTurn get currentTurn => _currentTurn;
  bool get playerIsDefending => _playerIsDefending;
  bool get isProcessingTurn => _isProcessingTurn;

  List<_PendingCombatEffect> get pendingCombatEffects => List<
      _PendingCombatEffect>.unmodifiable(_pendingCombatEffects);

  @override
  void dispose() {
    _player.removeListener(notifyListeners);
    super.dispose();
  }

  /// Adds a message to the combat log, keeping it to a fixed size.
  void _log(String message) {
    _combatLog.insert(0, message); // Add to the beginning to show newest first
    if (_combatLog.length > 5) {
      _combatLog.removeLast(); // Keep log to a manageable size
    }
  }

  /// Adds a combat effect to the list and schedules its removal.
  void _addCombatEffect(_PendingCombatEffect effect) {
    _pendingCombatEffects.add(effect);
    // Schedule to remove the effect after a short display time
    Timer(const Duration(milliseconds: 1500), () {
      if (_pendingCombatEffects.contains(effect)) {
        _pendingCombatEffects.remove(effect);
        notifyListeners(); // Notify UI to remove it
      }
    });
    notifyListeners(); // Notify UI to add it
  }

  /// Helper to check if a player action is currently allowed.
  bool _canPlayerAct() {
    return _currentEnemy != null &&
        _player.currentHealth > 0 &&
        _activeDungeon != null &&
        _currentTurn == CombatTurn.player &&
        !_isProcessingTurn;
  }

  /// Helper function to process the end of player's turn and initiate enemy's turn.
  Future<void> _endPlayerTurnAndStartEnemyTurn() async {
    if (_currentEnemy == null) {
      // Enemy was defeated, or no enemy to begin with.
      _currentTurn = CombatTurn.resolving; // No enemy, combat might be over or dungeon cleared
      notifyListeners();
      return;
    }

    if (_player.currentHealth <= 0) {
      _log('Você foi derrotado. Fim do combate.');
      _handlePlayerDefeat();
      return;
    }

    _currentTurn = CombatTurn.enemy;
    notifyListeners(); // Notify UI that it's now enemy's turn

    // Small delay before enemy acts for better UI flow
    await Future<void>.delayed(const Duration(milliseconds: 1000));
    await _handleEnemyTurn();
  }

  /// Executes the enemy's turn, including companion passive actions.
  Future<void> _handleEnemyTurn() async {
    if (_currentEnemy == null || _player.currentHealth <= 0) {
      _currentTurn = CombatTurn.resolving;
      _isProcessingTurn = false; // Ensure processing flag is reset
      notifyListeners();
      return;
    }

    _isProcessingTurn = true;
    notifyListeners();

    // Companions' passive actions (damage and healing) at the start of each round
    int totalCompanionDamage = _team.fold<int>(0, (int sum, Companion comp) => sum + comp.autoAttackDamage);
    int totalCompanionHealing = _team.fold<int>(0, (int sum, Companion comp) => sum + comp.healAmount);

    if (totalCompanionDamage > 0) {
      _dealDamageToEnemy(totalCompanionDamage, attackerName: 'Seus Companheiros');
      // Delay for effect display
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }

    if (totalCompanionHealing > 0 && _player.currentHealth < _player.effectiveMaxHealth) {
      int actualHealed = _player.heal(totalCompanionHealing);
      if (actualHealed > 0) {
        _log('Seus Companheiros curam você por $actualHealed HP.');
        _addCombatEffect(_PendingCombatEffect(type: CombatEffectType.healPlayer, value: actualHealed));
        // Delay for effect display
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
    }

    // Passive MP regeneration
    int mpRegen = 1 + (_player.intelligence ~/ 10); // Example: 1 MP per turn + 1 for every 10 INT
    if (mpRegen > 0 && _player.currentMagicPoints < _player.effectiveMaxMagicPoints) {
      final int oldMp = _player.currentMagicPoints;
      _player.restoreMagicPoints(mpRegen);
      final int actualMpRestored = _player.currentMagicPoints - oldMp;
      if (actualMpRestored > 0) {
        _log('Você regenerou $actualMpRestored MP.');
        _addCombatEffect(_PendingCombatEffect(type: CombatEffectType.mpRestorePlayer, value: actualMpRestored));
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
    }

    // Check if enemy was defeated by companion auto-damage
    if (_currentEnemy == null || _currentEnemy!.isDefeated) {
      _log('O inimigo foi derrotado pelos seus companheiros!');
      await _handleEnemyDefeat();
      _isProcessingTurn = false;
      notifyListeners();
      return;
    }

    // Enemy attacks
    _enemyAttack();
    // Delay for effect display
    await Future<void>.delayed(const Duration(milliseconds: 500));

    if (_player.currentHealth <= 0) {
      _log('Você foi derrotado pelo ${_currentEnemy!.name}!');
      _handlePlayerDefeat();
    } else {
      _currentTurn = CombatTurn.player; // Back to player's turn
      _playerIsDefending = false; // Reset defense status
    }
    _isProcessingTurn = false;
    notifyListeners();
  }

  /// Spawns a new enemy based on the current active dungeon and player level.
  void _spawnNewEnemy() {
    if (_activeDungeon == null) {
      _currentEnemy = null; // No dungeon active, no enemy
      _currentTurn = CombatTurn.resolving;
      _isProcessingTurn = false; // Ensure processing flag is reset
      notifyListeners();
      return;
    }

    if (_currentDungeonEnemyIndex >= _activeDungeon!.enemyTemplates.length) {
      // Dungeon cleared!
      _log('Você limpou a ${_activeDungeon!.name}!');
      exitDungeon(); // Auto-exit after clearing
      return;
    }

    final DungeonEnemyTemplate template = _activeDungeon!.enemyTemplates[_currentDungeonEnemyIndex];

    // Scale stats based on player level relative to the dungeon's base enemy level
    final int levelDifference = _player.level - _activeDungeon!.baseEnemyLevel;

    int scaledHealth = (template.baseHealth * (1 + levelDifference * _healthScaleFactor)).toInt().clamp(1, 99999);
    int scaledAttack = (template.baseAttack * (1 + levelDifference * _attackScaleFactor)).toInt().clamp(1, 99999);
    int scaledDefense = (template.baseDefense * (1 + levelDifference * _defenseScaleFactor)).toInt().clamp(0, 99999);
    int scaledRewardGold = (template.baseRewardGold * (1 + levelDifference * _goldScaleFactor)).toInt().clamp(1, 99999);
    int scaledRewardExperience = (template.baseRewardExperience * (1 + levelDifference * _expScaleFactor)).toInt().clamp(1, 99999);

    _currentEnemy = Enemy(
        id: template.id,
        name: template.name,
        currentHealth: scaledHealth,
        maxHealth: scaledHealth,
        attack: scaledAttack,
        defense: scaledDefense,
        rewardGold: scaledRewardGold,
        rewardExperience: scaledRewardExperience,
        imageUrl: template.imageUrl,
        description: template.description);
    _log('Um ${template.name} apareceu na ${_activeDungeon!.name}!');
    _currentTurn = CombatTurn.player; // Start player's turn for new enemy
    _playerIsDefending = false; // Reset defense for new combat
    _player.restoreMagicPoints(_player.effectiveMaxMagicPoints ~/ 4); // Restore some MP at start of new fight
    _isProcessingTurn = false; // Ensure processing flag is reset when a new enemy is spawned
    notifyListeners();
  }

  /// Calculates and applies damage from the current enemy to the player.
  void _enemyAttack() {
    if (_currentEnemy == null || _player.currentHealth <= 0) return;

    int enemyAttackValue = _currentEnemy!.attack;
    int playerDefenseValue = _player.effectiveDefense;

    // Apply defense bonus if player is defending
    if (_playerIsDefending) {
      playerDefenseValue = (playerDefenseValue * 1.5).toInt(); // Example: 50% defense increase
      _log('Você está defendendo e sua defesa é aumentada!');
    }

    int damageDealt = max(1, enemyAttackValue - playerDefenseValue); // Minimum 1 damage
    _player.takeDamage(damageDealt);
    _log('${_currentEnemy!.name} ataca você por $damageDealt de dano.');
    _addCombatEffect(_PendingCombatEffect(type: CombatEffectType.damageToPlayer, value: damageDealt));
  }

  /// Calculates and applies damage to the current enemy.
  void _dealDamageToEnemy(int baseDamage, {String attackerName = 'Você'}) {
    if (_currentEnemy == null || _player.currentHealth <= 0 || _activeDungeon == null) return;

    int actualDamage = max(1, baseDamage - _currentEnemy!.defense);
    _currentEnemy!.takeDamage(actualDamage);
    _log('$attackerName causa $actualDamage de dano ao ${_currentEnemy!.name}.');
    _addCombatEffect(_PendingCombatEffect(type: CombatEffectType.damageToEnemy, value: actualDamage));
  }

  /// Handles enemy defeat, rewards player, and moves to next enemy or exits dungeon.
  Future<void> _handleEnemyDefeat() async {
    if (_currentEnemy == null || !_currentEnemy!.isDefeated) return;

    _log('Você derrotou o ${_currentEnemy!.name}!');
    _gold += _currentEnemy!.rewardGold;
    _log('Ganhou ${_currentEnemy!.rewardGold} de ouro.');
    bool leveledUp = _player.addExperience(_currentEnemy!.rewardExperience);
    _log('Ganhou ${_currentEnemy!.rewardExperience} de experiência.');

    if (leveledUp) {
      _log('Você subiu para o Nível ${_player.level}!');
    }

    _currentEnemy = null; // Clear defeated enemy
    _currentDungeonEnemyIndex++; // Prepare for next enemy in dungeon
    _currentTurn = CombatTurn.enemyDefeated; // Temporary state for UI
    notifyListeners(); // Notify of enemy defeat, gold, exp, and level up

    // Short delay before spawning next enemy or exiting dungeon
    await Future<void>.delayed(const Duration(seconds: 2));
    _spawnNewEnemy(); // Will either spawn next or exit dungeon
  }

  /// Handles player defeat: revive, gold penalty, and exit dungeon.
  void _handlePlayerDefeat() {
    _player.currentHealth = _player.effectiveMaxHealth; // Restore to full effectiveMaxHealth
    _player.currentMagicPoints = _player.effectiveMaxMagicPoints; // Restore to full MP
    _gold = max(0, _gold - 50); // Penalty
    _log('Você reviveu, mas perdeu 50 de ouro.');
    _currentEnemy = null;
    _activeDungeon = null; // Exit dungeon
    _currentDungeonEnemyIndex = -1;
    _currentTurn = CombatTurn.playerDefeated; // Set state to player defeated
    _isProcessingTurn = false; // Fix: Reset processing flag after player defeat
    notifyListeners();
  }

  // --- Player Actions (Public API) ---

  /// Attempts to enter a specified dungeon.
  void enterDungeon(Dungeon dungeon) {
    if (_activeDungeon != null) {
      _log('Você já está em uma masmorra!');
      return;
    }
    if (_player.level < dungeon.requiredPlayerLevel) {
      _log('Seu nível (${_player.level}) é muito baixo para entrar na ${dungeon.name} (Requer nível ${dungeon.requiredPlayerLevel}).');
      return;
    }

    _activeDungeon = dungeon;
    _currentDungeonEnemyIndex = 0; // Start with the first enemy
    _log('Você entrou na ${dungeon.name}.');
    _spawnNewEnemy(); // Spawn the first enemy
    notifyListeners();
  }

  /// Exits the current dungeon.
  void exitDungeon() {
    if (_activeDungeon == null) return;
    _log('Você saiu da ${_activeDungeon!.name}.');
    _activeDungeon = null;
    _currentEnemy = null;
    _currentDungeonEnemyIndex = -1;
    _currentTurn = CombatTurn.resolving;
    _playerIsDefending = false;
    _isProcessingTurn = false; // Fix: Reset processing flag when exiting dungeon
    notifyListeners();
  }

  /// Player chooses to attack the current enemy.
  Future<void> playerAttack() async {
    if (!_canPlayerAct()) return;

    _isProcessingTurn = true;
    notifyListeners();

    int playerAttackValue = _player.effectiveAttack;
    _dealDamageToEnemy(playerAttackValue);

    if (_currentEnemy!.isDefeated) {
      await _handleEnemyDefeat();
    }
    await _endPlayerTurnAndStartEnemyTurn(); // End player turn, start enemy turn
  }

  /// Player chooses to defend, reducing incoming damage.
  Future<void> playerDefend() async {
    if (!_canPlayerAct()) return;

    _isProcessingTurn = true;
    _playerIsDefending = true;
    _log('Você escolhe defender. Sua defesa aumentará no próximo ataque.');
    notifyListeners();

    await Future<void>.delayed(const Duration(milliseconds: 500)); // Small delay for UI feedback
    await _endPlayerTurnAndStartEnemyTurn(); // End player turn, start enemy turn
  }

  /// Player attempts to use a healing item.
  Future<void> playerUseHealItem() async {
    if (!_canPlayerAct()) return;
    if (_player.currentHealth == _player.effectiveMaxHealth) {
      _log('Sua saúde já está cheia!');
      return;
    }
    if (_gold < healItemCost) {
      _log('Não tem ouro suficiente para um item de cura (precisa de $healItemCost).');
      return;
    }

    _isProcessingTurn = true;
    notifyListeners();

    _gold -= healItemCost;
    int actualHealed = _player.heal(healItemAmount);
    _log('Você usa um item de cura e recupera $actualHealed HP.');
    _addCombatEffect(_PendingCombatEffect(type: CombatEffectType.healPlayer, value: actualHealed));

    await Future<void>.delayed(const Duration(milliseconds: 500)); // Small delay for UI feedback
    await _endPlayerTurnAndStartEnemyTurn();
  }

  /// Player attempts to cast a spell.
  Future<void> playerCastSpell(Spell spell) async {
    if (!_canPlayerAct()) return;

    final int spellLevel = _player.getSpellLevel(spell.name);
    if (spellLevel == 0) {
      _log('${spell.name} não está aprendida.');
      return;
    }

    final int effectiveMpCost = spell.baseMpCost + (spellLevel - 1) * 2; // MP cost scales with level
    final int effectiveEffectValue = spell.baseEffectValue + (spellLevel - 1) * 5; // Effect scales with level

    if (!_player.consumeMagicPoints(effectiveMpCost)) {
      _log('Não tem MP suficiente para lançar ${spell.name} (precisa de $effectiveMpCost).');
      return;
    }

    _isProcessingTurn = true;
    _log('Você conjura ${spell.name}!');
    notifyListeners(); // Notify immediately that MP has changed

    await Future<void>.delayed(const Duration(milliseconds: 500)); // Spell casting animation/delay

    switch (spell.effectType) {
      case SpellEffectType.damage:
        _dealDamageToEnemy(effectiveEffectValue, attackerName: 'Você (via ${spell.name})');
        if (_currentEnemy!.isDefeated) {
          await _handleEnemyDefeat();
        }
        break;
      case SpellEffectType.heal:
        if (_player.currentHealth == _player.effectiveMaxHealth) {
          _log('Sua saúde já está cheia!');
          break; // Don't end turn if nothing happened, but still consumed MP
        }
        int actualHealed = _player.heal(effectiveEffectValue);
        _log('Você recupera $actualHealed HP (via ${spell.name}).');
        _addCombatEffect(_PendingCombatEffect(type: CombatEffectType.healPlayer, value: actualHealed));
        break;
      case SpellEffectType.buff:
        // Implement temporary buffs (e.g., increase defense/attack for a few turns)
        // This would require a more complex combat state management with turn counters for buffs.
        _log('${spell.name} lança um efeito de buff! (Não totalmente implementado)');
        break;
      case SpellEffectType.debuff:
        // Implement temporary debuffs on enemy
        // This would also require more complex combat state management.
        _log('${spell.name} lança um efeito de debuff no inimigo! (Não totalmente implementado)');
        break;
    }

    await Future<void>.delayed(const Duration(milliseconds: 500)); // Delay for effect display
    await _endPlayerTurnAndStartEnemyTurn(); // End player turn, start enemy turn
  }

  // --- Shop Actions ---

  /// Buys an equipment item from the shop.
  void buyEquipment(Equipment item) {
    if (_gold >= item.cost) {
      _gold -= item.cost;
      _inventory.add(item);
      _log('Comprou ${item.name} por ${item.cost} ouro.');
      notifyListeners();
    } else {
      _log('Não tem ouro suficiente para ${item.name}.');
    }
  }

  /// Equips an item from the inventory.
  void equipItem(Equipment item) {
    if (!_inventory.contains(item)) {
      _log('Item ${item.name} não está no seu inventário.');
      return;
    }

    // Unequip existing item of the same type if present
    if (item.type == EquipmentType.weapon) {
      if (_player.equippedWeapon != null) {
        _inventory.add(_player.equippedWeapon!); // Move old weapon back to inventory
      }
      _player.equippedWeapon = item;
    } else if (item.type == EquipmentType.armor) {
      if (_player.equippedArmor != null) {
        _inventory.add(_player.equippedArmor!); // Move old armor back to inventory
      }
      _player.equippedArmor = item;
    }

    _inventory.remove(item);
    _log('Equipou ${item.name}.');
    _player.notifyListeners(); // Player stats change, so notify
    notifyListeners(); // Inventory also changes
  }

  /// Buys a companion from the shop.
  void buyCompanion(Companion companion) {
    if (_gold >= companion.cost) {
      _gold -= companion.cost;
      _team.add(companion);
      _log('Contratou ${companion.name} por ${companion.cost} ouro.');
      notifyListeners();
    } else {
      _log('Não tem ouro suficiente para ${companion.name}.');
    }
  }

  /// Levels up a companion.
  void levelUpCompanion(Companion companion) {
    if (_gold >= companionLevelUpCost) {
      _gold -= companionLevelUpCost;
      companion.levelUp();
      _log('${companion.name} subiu para o nível ${companion.level}!');
      notifyListeners();
    } else {
      _log('Não tem ouro suficiente para subir o nível de ${companion.name} (precisa de $companionLevelUpCost).');
    }
  }

  /// Buys a spell from the shop.
  void buySpell(Spell spell) {
    if (_learnedSpells.any((Spell s) => s.id == spell.id)) {
      _log('Você já aprendeu ${spell.name}.');
      return;
    }

    if (_gold >= spell.cost) {
      _gold -= spell.cost;
      _learnedSpells.add(spell);
      _player._spells.putIfAbsent(spell.name, () => 1); // Add to player's spell level map at level 1
      _log('Aprendeu ${spell.name} por ${spell.cost} ouro.');
      notifyListeners();
    } else {
      _log('Não tem ouro suficiente para aprender ${spell.name} (precisa de ${spell.cost}).');
    }
  }
}

// --- UI Widgets ---

/// The main application widget.
class RpgApp extends StatelessWidget {
  const RpgApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<RpgGameData>(
      create: (_) => RpgGameData(),
      child: MaterialApp(
        title: 'Flutter RPG',
        theme: ThemeData(
          primarySwatch: Colors.blue,
          visualDensity: VisualDensity.adaptivePlatformDensity,
          scaffoldBackgroundColor: Colors.grey[900],
          appBarTheme: AppBarTheme(
            backgroundColor: Colors.grey[850],
            foregroundColor: Colors.white,
          ),
          textTheme: TextTheme(
            bodyMedium: TextStyle(color: Colors.white70),
            titleLarge: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            titleMedium: TextStyle(color: Colors.white),
            labelLarge: TextStyle(color: Colors.white),
            bodySmall: TextStyle(color: Colors.white54), // Added bodySmall for consistency
          ),
          buttonTheme: ButtonThemeData(
            buttonColor: Colors.blueAccent,
            textTheme: ButtonTextTheme.primary,
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blueAccent,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              textStyle: TextStyle(fontSize: 16),
            ),
          ),
        ),
        home: const RpgHomeScreen(),
      ),
    );
  }
}

/// The main screen of the RPG, displaying player stats and navigation.
class RpgHomeScreen extends StatelessWidget {
  const RpgHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Flutter RPG')),
      body: Consumer<RpgGameData>(
        builder: (BuildContext context, RpgGameData gameData, Widget? child) {
          final Player player = gameData.player;
          return Column(
            children: <Widget>[
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _buildPlayerCard(context, player),
                      const SizedBox(height: 20),
                      _buildPlayerAttributes(context, player, gameData),
                      const SizedBox(height: 20),
                      _buildPlayerSkills(context, player, gameData),
                      const SizedBox(height: 20),
                      _buildPlayerSpells(context, player, gameData),
                      const SizedBox(height: 20),
                      _buildInventoryAndEquipment(context, gameData),
                      const SizedBox(height: 20),
                      _buildTeam(context, gameData),
                    ],
                  ),
                ),
              ),
              _buildNavigationButtons(context, gameData),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPlayerCard(BuildContext context, Player player) {
    return Card(
      color: Colors.grey[800],
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Nome: ${player.name}', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text('Nível: ${player.level}', style: Theme.of(context).textTheme.titleMedium),
            Text('HP: ${player.currentHealth}/${player.effectiveMaxHealth}', style: Theme.of(context).textTheme.titleMedium),
            Text('MP: ${player.currentMagicPoints}/${player.effectiveMaxMagicPoints}', style: Theme.of(context).textTheme.titleMedium),
            Text('EXP: ${player.currentExperience}/${player.experienceToNextLevel}', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            Text('Ataque: ${player.effectiveAttack}', style: Theme.of(context).textTheme.titleMedium),
            Text('Defesa: ${player.effectiveDefense}', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            Text('Ouro: ${Provider.of<RpgGameData>(context).gold}', style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayerAttributes(BuildContext context, Player player, RpgGameData gameData) {
    return Card(
      color: Colors.grey[800],
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Atributos (Pontos: ${player.attributePoints})', style: Theme.of(context).textTheme.titleMedium),
            _buildAttributeRow(context, 'Força', player.strength, player.attributePoints > 0, () => gameData.player.addAttribute('Força')),
            _buildAttributeRow(context, 'Destreza', player.dexterity, player.attributePoints > 0, () => gameData.player.addAttribute('Destreza')),
            _buildAttributeRow(context, 'Inteligência', player.intelligence, player.attributePoints > 0, () => gameData.player.addAttribute('Inteligência')),
            _buildAttributeRow(context, 'Constituição', player.constitution, player.attributePoints > 0, () => gameData.player.addAttribute('Constituição')),
            _buildAttributeRow(context, 'Percepção', player.perception, player.attributePoints > 0, () => gameData.player.addAttribute('Percepção')),
          ],
        ),
      ),
    );
  }

  Widget _buildAttributeRow(BuildContext context, String name, int value, bool canAdd, VoidCallback onAdd) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text('$name: $value', style: Theme.of(context).textTheme.bodyMedium),
          if (canAdd)
            ElevatedButton(
              onPressed: onAdd,
              child: const Text('+'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(30, 30),
                padding: EdgeInsets.zero,
                backgroundColor: Colors.green[700],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPlayerSkills(BuildContext context, Player player, RpgGameData gameData) {
    return Card(
      color: Colors.grey[800],
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Habilidades (Pontos: ${player.attributePoints})', style: Theme.of(context).textTheme.titleMedium), // Reusing attribute points for skills
            for (MapEntry<String, int> entry in player.skills.entries)
              _buildSkillRow(context, entry.key, entry.value, player.attributePoints > 0, () => gameData.player.addSkillLevel(entry.key)),
          ],
        ),
      ),
    );
  }

  Widget _buildSkillRow(BuildContext context, String name, int level, bool canAdd, VoidCallback onAdd) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text('$name (Nível $level)', style: Theme.of(context).textTheme.bodyMedium),
          if (canAdd)
            ElevatedButton(
              onPressed: onAdd,
              child: const Text('+'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(30, 30),
                padding: EdgeInsets.zero,
                backgroundColor: Colors.green[700],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPlayerSpells(BuildContext context, Player player, RpgGameData gameData) {
    return Card(
      color: Colors.grey[800],
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Feitiços (Pontos: ${player.spellPoints})', style: Theme.of(context).textTheme.titleMedium),
            if (player.spells.isEmpty)
              Text('Nenhum feitiço aprendido ainda.', style: Theme.of(context).textTheme.bodyMedium),
            for (MapEntry<String, int> entry in player.spells.entries)
              _buildSpellLevelRow(context, entry.key, entry.value, player.spellPoints > 0, () => gameData.player.addSpellLevel(entry.key)),
          ],
        ),
      ),
    );
  }

  Widget _buildSpellLevelRow(BuildContext context, String name, int level, bool canAdd, VoidCallback onAdd) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text('$name (Nível $level)', style: Theme.of(context).textTheme.bodyMedium),
          if (canAdd)
            ElevatedButton(
              onPressed: onAdd,
              child: const Text('+'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(30, 30),
                padding: EdgeInsets.zero,
                backgroundColor: Colors.green[700],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInventoryAndEquipment(BuildContext context, RpgGameData gameData) {
    return Card(
      color: Colors.grey[800],
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Equipamento', style: Theme.of(context).textTheme.titleMedium),
            Text('Arma: ${gameData.player.equippedWeapon?.name ?? 'Nenhuma'}', style: Theme.of(context).textTheme.bodyMedium),
            Text('Armadura: ${gameData.player.equippedArmor?.name ?? 'Nenhuma'}', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 10),
            Text('Inventário (${gameData.inventory.length} itens)', style: Theme.of(context).textTheme.titleMedium),
            if (gameData.inventory.isEmpty)
              Text('Inventário vazio.', style: Theme.of(context).textTheme.bodyMedium),
            ...gameData.inventory.map<Widget>((Equipment item) => ListTile(
                  title: Text('${item.name} (+${item.attackBonus} Atk, +${item.defenseBonus} Def)', style: Theme.of(context).textTheme.bodyMedium),
                  trailing: ElevatedButton(
                    onPressed: () => gameData.equipItem(item),
                    child: const Text('Equipar'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey),
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildTeam(BuildContext context, RpgGameData gameData) {
    return Card(
      color: Colors.grey[800],
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Equipe (${gameData.team.length} membros)', style: Theme.of(context).textTheme.titleMedium),
            if (gameData.team.isEmpty)
              Text('Nenhum companheiro.', style: Theme.of(context).textTheme.bodyMedium),
            ...gameData.team.map<Widget>((Companion companion) => ListTile(
                  title: Text('${companion.name} (Nível ${companion.level})', style: Theme.of(context).textTheme.bodyMedium),
                  subtitle: Text('Dano: ${companion.autoAttackDamage}, Cura: ${companion.healAmount}', style: Theme.of(context).textTheme.bodySmall),
                  trailing: ElevatedButton(
                    onPressed: () => gameData.levelUpCompanion(companion),
                    child: Text('Up (${RpgGameData.companionLevelUpCost} G)'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.purple),
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildNavigationButtons(BuildContext context, RpgGameData gameData) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: <Widget>[
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (BuildContext context) => const RpgShopScreen()),
                );
              },
              icon: const Icon(Icons.store),
              label: const Text('Loja'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (BuildContext context) => const RpgDungeonScreen()),
                );
              },
              icon: const Icon(Icons.castle),
              label: const Text('Dungeon'),
            ),
          ),
        ],
      ),
    );
  }
}

/// A screen for buying equipment, companions, and spells.
class RpgShopScreen extends StatelessWidget {
  const RpgShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Loja')),
      body: Consumer<RpgGameData>(
        builder: (BuildContext context, RpgGameData gameData, Widget? child) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Ouro: ${gameData.gold}', style: Theme.of(context).textTheme.titleLarge),
                const Divider(color: Colors.grey),
                Text('Equipamentos à Venda', style: Theme.of(context).textTheme.titleMedium),
                ...gameData.availableEquipment.map<Widget>((Equipment item) => _buildShopItemCard(
                      context,
                      item.name,
                      item.description,
                      item.cost,
                      item.imageUrl,
                      'Ataque: +${item.attackBonus}, Defesa: +${item.defenseBonus}',
                      () => gameData.buyEquipment(item),
                      gameData.gold >= item.cost,
                    )),
                const Divider(color: Colors.grey),
                Text('Recrutamento', style: Theme.of(context).textTheme.titleMedium), // Changed text here
                ...gameData.availableCompanions.map<Widget>((Companion companion) => _buildShopItemCard(
                      context,
                      companion.name,
                      companion.description,
                      companion.cost,
                      companion.imageUrl,
                      'Dano por Ataque Automático: ${companion.autoAttackDamage}, Cura: ${companion.healAmount}',
                      () => gameData.buyCompanion(companion),
                      gameData.gold >= companion.cost,
                    )),
                const Divider(color: Colors.grey),
                Text('Feitiços à Venda', style: Theme.of(context).textTheme.titleMedium),
                ...gameData.availableSpells.map<Widget>((Spell spell) => _buildShopItemCard(
                      context,
                      spell.name,
                      spell.description,
                      spell.cost,
                      spell.imageUrl,
                      'Custo de MP: ${spell.baseMpCost}, Efeito Base: ${spell.baseEffectValue}',
                      () => gameData.buySpell(spell),
                      gameData.gold >= spell.cost && !gameData.learnedSpells.any((Spell s) => s.id == spell.id),
                    )),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildShopItemCard(BuildContext context, String name, String description, int cost, String imageUrl, String stats, VoidCallback onBuy, bool canBuy) {
    return Card(
      color: Colors.grey[800],
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: <Widget>[
            Image.network(imageUrl, width: 60, height: 60, fit: BoxFit.cover),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(name, style: Theme.of(context).textTheme.titleMedium),
                  Text(description, style: Theme.of(context).textTheme.bodySmall),
                  Text(stats, style: Theme.of(context).textTheme.bodySmall),
                  Text('Custo: $cost Ouro', style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            ),
            ElevatedButton(
              onPressed: canBuy ? onBuy : null,
              child: const Text('Comprar'),
              style: ElevatedButton.styleFrom(
                backgroundColor: canBuy ? Colors.green : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A screen for choosing and entering dungeons, and handling combat.
class RpgDungeonScreen extends StatelessWidget {
  const RpgDungeonScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dungeons')),
      body: Consumer<RpgGameData>(
        builder: (BuildContext context, RpgGameData gameData, Widget? child) {
          if (gameData.activeDungeon == null) {
            return _buildDungeonSelection(context, gameData);
          } else {
            return _buildCombatScreen(context, gameData);
          }
        },
      ),
    );
  }

  Widget _buildDungeonSelection(BuildContext context, RpgGameData gameData) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Ouro: ${gameData.gold}', style: Theme.of(context).textTheme.titleLarge),
          const Divider(color: Colors.grey),
          Text('Selecione uma Masmorra', style: Theme.of(context).textTheme.titleMedium),
          ...gameData.availableDungeons.map<Widget>((Dungeon dungeon) => _buildDungeonCard(
                context,
                dungeon,
                gameData,
              )),
          const SizedBox(height: 20),
          Text('Log de Combate', style: Theme.of(context).textTheme.titleMedium),
          _buildCombatLog(context, gameData),
        ],
      ),
    );
  }

  Widget _buildDungeonCard(BuildContext context, Dungeon dungeon, RpgGameData gameData) {
    final bool canEnter = gameData.player.level >= dungeon.requiredPlayerLevel;
    return Card(
      color: Colors.grey[800],
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: <Widget>[
            Image.network(dungeon.imageUrl, width: 80, height: 80, fit: BoxFit.cover),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(dungeon.name, style: Theme.of(context).textTheme.titleMedium),
                  Text(dungeon.description, style: Theme.of(context).textTheme.bodySmall),
                  Text('Nível Necessário: ${dungeon.requiredPlayerLevel}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: canEnter ? Colors.green : Colors.red)),
                ],
              ),
            ),
            ElevatedButton(
              onPressed: canEnter ? () => gameData.enterDungeon(dungeon) : null,
              child: const Text('Entrar'),
              style: ElevatedButton.styleFrom(
                backgroundColor: canEnter ? Colors.deepOrange : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCombatScreen(BuildContext context, RpgGameData gameData) {
    final Player player = gameData.player;
    final Enemy? enemy = gameData.currentEnemy;

    if (enemy == null) {
      // This state implies combat just ended or dungeon was cleared.
      // The UI will likely re-render to _buildDungeonSelection quickly.
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const CircularProgressIndicator(),
            const SizedBox(height: 20),
            Text('Processando resultado do combate...', style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
      );
    }

    final bool isPlayerTurn = gameData.currentTurn == CombatTurn.player;
    final bool canAct = isPlayerTurn && !gameData.isProcessingTurn;

    return Column(
      children: <Widget>[
        Expanded(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: <Widget>[
                  // Player and Enemy Info
                  _buildCombatInfo(context, player, enemy),
                  const SizedBox(height: 20),
                  // Combat Log
                  Text('Log de Combate', style: Theme.of(context).textTheme.titleMedium),
                  _buildCombatLog(context, gameData),
                  const SizedBox(height: 20),
                  // Combat Effects (Floating Text)
                  Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      // Placeholder to ensure stack has some size for positioning
                      const SizedBox(width: double.infinity, height: 50),
                      ...gameData.pendingCombatEffects.asMap().entries.map<Positioned>((MapEntry<int, _PendingCombatEffect> entry) {
                        return _buildFloatingCombatEffect(context, entry.value, entry.key);
                      }).toList(),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        // Combat Actions
        _buildCombatActions(context, gameData, canAct),
        // Exit Dungeon Button
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: ElevatedButton.icon(
            onPressed: gameData.isProcessingTurn ? null : () => gameData.exitDungeon(),
            icon: const Icon(Icons.exit_to_app),
            label: const Text('Sair da Masmorra'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
          ),
        ),
      ],
    );
  }

  Widget _buildCombatInfo(BuildContext context, Player player, Enemy enemy) {
    return Column(
      children: <Widget>[
        // Enemy Display
        Card(
          color: Colors.grey[800],
          elevation: 4,
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              children: <Widget>[
                Image.network(enemy.imageUrl, width: 100, height: 100, fit: BoxFit.cover),
                const SizedBox(height: 10),
                Text(enemy.name, style: Theme.of(context).textTheme.titleLarge),
                LinearProgressIndicator(
                  value: enemy.currentHealth / enemy.maxHealth,
                  backgroundColor: Colors.grey[600],
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.red),
                ),
                Text('HP: ${enemy.currentHealth}/${enemy.maxHealth}', style: Theme.of(context).textTheme.titleMedium),
                Text('Ataque: ${enemy.attack}, Defesa: ${enemy.defense}', style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        // Player Display (simplified for combat)
        Card(
          color: Colors.grey[800],
          elevation: 4,
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              children: <Widget>[
                Image.network(_kPlayerImageUrl, width: 100, height: 100, fit: BoxFit.cover),
                const SizedBox(height: 10),
                Text(player.name, style: Theme.of(context).textTheme.titleLarge),
                LinearProgressIndicator(
                  value: player.currentHealth / player.effectiveMaxHealth,
                  backgroundColor: Colors.grey[600],
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.green),
                ),
                Text('HP: ${player.currentHealth}/${player.effectiveMaxHealth}', style: Theme.of(context).textTheme.titleMedium),
                LinearProgressIndicator(
                  value: player.currentMagicPoints / player.effectiveMaxMagicPoints,
                  backgroundColor: Colors.grey[600],
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
                ),
                Text('MP: ${player.currentMagicPoints}/${player.effectiveMaxMagicPoints}', style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCombatLog(BuildContext context, RpgGameData gameData) {
    return Container(
      height: 100,
      decoration: BoxDecoration(
        color: Colors.grey[850],
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(color: Colors.grey[700]!),
      ),
      child: ListView.builder(
        reverse: true, // Show newest messages at the top
        itemCount: gameData.combatLog.length,
        itemBuilder: (BuildContext context, int index) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
            child: Text(
              gameData.combatLog[index],
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white70),
            ),
          );
        },
      ),
    );
  }

  // Modified to take an index for vertical positioning of multiple effects
  Positioned _buildFloatingCombatEffect(BuildContext context, _PendingCombatEffect effect, int index) {
    Color color;
    String text;
    switch (effect.type) {
      case CombatEffectType.damageToEnemy:
        color = Colors.red;
        text = '-${effect.value}';
        break;
      case CombatEffectType.damageToPlayer:
        color = Colors.red;
        text = '-${effect.value}';
        break;
      case CombatEffectType.healPlayer:
        color = Colors.green;
        text = '+${effect.value} HP';
        break;
      case CombatEffectType.mpRestorePlayer:
        color = Colors.blue;
        text = '+${effect.value} MP';
        break;
    }

    // Position effects slightly offset vertically to make them visible if multiple occur quickly
    // Centered horizontally
    return Positioned(
      key: effect.key, // Use unique key for widget
      top: 10.0 + (index * 25.0), // Start from top, offset by index
      left: MediaQuery.of(context).size.width / 2 - 50, // Roughly center the text
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 24,
          fontWeight: FontWeight.bold,
          shadows: const <Shadow>[
            Shadow(offset: Offset(1.0, 1.0), blurRadius: 3.0, color: Colors.black),
          ],
        ),
      ),
    );
  }

  Widget _buildCombatActions(BuildContext context, RpgGameData gameData, bool canAct) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: <Widget>[
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: canAct ? () => gameData.playerAttack() : null,
                  icon: const Icon(Icons.gavel),
                  label: const Text('Atacar'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: canAct ? () => gameData.playerDefend() : null,
                  icon: const Icon(Icons.shield),
                  label: const Text('Defender'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: <Widget>[
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: canAct ? () => gameData.playerUseHealItem() : null,
                  icon: const Icon(Icons.healing),
                  label: Text('Curar (${RpgGameData.healItemCost} G)'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: canAct
                      ? () async {
                          await _showSpellSelectionDialog(context, gameData);
                        }
                      : null,
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('Magia'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showSpellSelectionDialog(BuildContext context, RpgGameData gameData) async {
    final Spell? selectedSpell = await showDialog<Spell>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.grey[800],
          title: Text('Escolha um Feitiço', style: Theme.of(dialogContext).textTheme.titleMedium),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: gameData.learnedSpells.length,
              itemBuilder: (BuildContext listContext, int index) {
                final Spell spell = gameData.learnedSpells[index];
                final int spellLevel = gameData.player.getSpellLevel(spell.name);
                final int effectiveMpCost = spell.baseMpCost + (spellLevel - 1) * 2;
                final int effectiveEffectValue = spell.baseEffectValue + (spellLevel - 1) * 5; // Calculate effective effect value

                final bool canCast = gameData.player.currentMagicPoints >= effectiveMpCost;

                return ListTile(
                  title: Text('${spell.name} (Nível $spellLevel)',
                      style: Theme.of(listContext).textTheme.bodyMedium?.copyWith(color: canCast ? Colors.white : Colors.grey)),
                  subtitle: Text('Custo: $effectiveMpCost MP, Efeito: $effectiveEffectValue (${spell.effectType.name})', // Display effective effect value
                      style: Theme.of(listContext).textTheme.bodySmall?.copyWith(color: canCast ? Colors.white70 : Colors.grey[600])),
                  onTap: canCast ? () => Navigator.pop(dialogContext, spell) : null,
                  enabled: canCast,
                );
              },
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text('Cancelar', style: Theme.of(dialogContext).textTheme.labelLarge),
            ),
          ],
        );
      },
    );

    if (selectedSpell != null) {
      await gameData.playerCastSpell(selectedSpell);
    }
  }
}

// Entry point for the Flutter application
void main() {
  runApp(const RpgApp());
}
