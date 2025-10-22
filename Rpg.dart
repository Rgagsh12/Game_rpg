import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async'; // Required for Timer
import 'dart:math'; // Required for max() and min()

// --- RPG Placeholder Images ---
const String _kPlayerImageUrl = 'https://www.gstatic.com/flutter-onestack-prototype/genui/example_1.jpg';
const String _kWeaponImageUrl = 'https://www.gstatic.com/flutter-onestack-prototype/genui/example_1.jpg';
const String _kArmorImageUrl = 'https://www.gstatic.com/flutter-onestack-prototype/genui/example_1.jpg';
const String _kCompanionImageUrl = 'https://www.gstatic.com/flutter-onestack-prototype/genui/example_1.jpg';
const String _kEnemyImageUrl = 'https://www.gstatic.com/flutter-onestack-prototype/genui/example_1.jpg';
const String _kDungeonImageUrl = 'https://www.gstatic.com/flutter-onestack-prototype/genui/example_1.jpg';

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
class Player {
  String name;
  int level;
  int currentHealth; // This is the mutable health value
  int baseAttack; // Base attack before equipment and attributes
  int baseDefense; // Base defense before equipment and attributes
  int currentExperience;
  int experienceToNextLevel;

  Equipment? equippedWeapon;
  Equipment? equippedArmor;

  // New Attribute fields
  int strength; // Força
  int dexterity; // Destreza
  int intelligence; // Inteligência
  int constitution; // Constituição
  int perception; // Percepção
  int attributePoints;

  // New Skill map
  Map<String, int> _skills;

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
  })  : _skills = <String, int>{
          'Espada': 1,
          'Arco': 1,
          'Cura': 1,
          'Liderança': 1,
        },
        currentHealth = initialHealth?.clamp(0, (100 + (level - 1) * 20) + (constitution - 10) * 10) ??
            ((100 + (level - 1) * 20) + (constitution - 10) * 10);

  // Internal helper for max health calculation
  int _calculateEffectiveMaxHealthInternal() {
    return (100 + (level - 1) * 20) + (constitution - 10) * 10;
  }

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
        break;
      case 'Constituição':
        constitution++;
        // If constitution increases, effectiveMaxHealth increases, currentHealth should clamp
        final int newEffectiveMaxHealth = effectiveMaxHealth;
        currentHealth = min(currentHealth, newEffectiveMaxHealth);
        break;
      case 'Percepção':
        perception++;
        break;
      default:
        return;
    }
    attributePoints--;
  }

  void addSkillLevel(String skillName) {
    if (attributePoints <= 0) return; // Using attribute points for skills too for simplicity
    _skills.update(skillName, (int value) => value + 1, ifAbsent: () => 1);
    attributePoints--;
  }

  int getSkillLevel(String skillName) => _skills[skillName] ?? 0;
  Map<String, int> get skills => Map<String, int>.unmodifiable(_skills);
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
enum CombatEffectType { damageToEnemy, damageToPlayer, healPlayer }

/// Represents a pending combat effect to be displayed in the UI.
class _PendingCombatEffect {
  final CombatEffectType type;
  final int value;
  const _PendingCombatEffect({required this.type, required this.value});
}

/// DATA_MODEL
/// Manages the entire state of the RPG game, including player, enemies,
/// inventory, team, and combat mechanics.
class RpgGameData extends ChangeNotifier {
  Player _player;
  int _gold;
  Enemy? _currentEnemy;
  List<Equipment> _inventory;
  List<Companion> _team;
  List<String> _combatLog;

  Dungeon? _activeDungeon; // The dungeon the player is currently in
  int _currentDungeonEnemyIndex; // Index of the current enemy in the active dungeon's template list

  Timer? _autoCombatTimer; // For companions' passive attacks and enemy's turn
  static const Duration _autoCombatInterval = Duration(seconds: 2); // Auto-combat tick rate

  final List<_PendingCombatEffect> _pendingCombatEffects; // List to store effects for UI to consume

  // Companion level up cost (moved from method to class constant)
  static const int companionLevelUpCost = 100;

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
    // Added new equipment
    Equipment(
        id: 'longsword',
        name: 'Espada Longa',
        type: EquipmentType.weapon,
        attackBonus: 18,
        cost: 300,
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
        type: EquipmentType.armor,
        defenseBonus: 40,
        cost: 1200,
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
    // Added new companions
    Companion(
        id: 'healer_apprentice',
        name: 'Curandeiro Aprendiz',
        autoAttackDamage: 1, // Minimal damage, primarily for healing theme if mechanics were there
        healAmount: 5, // Starting heal amount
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
        _combatLog = <String>[],
        _currentEnemy = null,
        _activeDungeon = null,
        _currentDungeonEnemyIndex = -1,
        _pendingCombatEffects = <_PendingCombatEffect>[];

  // Getters for game state
  Player get player => _player;
  int get gold => _gold;
  Enemy? get currentEnemy => _currentEnemy;
  List<Equipment> get inventory => List<Equipment>.unmodifiable(_inventory);
  List<Companion> get team => List<Companion>.unmodifiable(_team);
  List<String> get combatLog => List<String>.unmodifiable(_combatLog);
  List<Equipment> get availableEquipment => List<Equipment>.unmodifiable(_availableEquipment);
  List<Companion> get availableCompanions => List<Companion>.unmodifiable(_availableCompanions);
  List<Dungeon> get availableDungeons => List<Dungeon>.unmodifiable(_availableDungeons);
  Dungeon? get activeDungeon => _activeDungeon;
  List<_PendingCombatEffect> get pendingCombatEffects => List<_PendingCombatEffect>.unmodifiable(_pendingCombatEffects);

  @override
  void dispose() {
    _autoCombatTimer?.cancel();
    super.dispose();
  }

  /// Adds a message to the combat log, keeping it to a fixed size.
  void _log(String message) {
    _combatLog.insert(0, message); // Add to the beginning to show newest first
    if (_combatLog.length > 5) {
      _combatLog.removeLast(); // Keep log to a manageable size
    }
  }

  /// Clears all pending combat effects. Should be called by UI after displaying them.
  void clearPendingCombatEffects() {
    _pendingCombatEffects.clear();
  }

  /// Starts or restarts the timer for auto-combat (companion attacks and enemy turns).
  void _startAutoCombatTimer() {
    _autoCombatTimer?.cancel(); // Cancel existing timer if any

    // Only start if player is alive and there's an enemy in an active dungeon
    if (_player.currentHealth > 0 && _activeDungeon != null && _currentEnemy != null) {
      _autoCombatTimer = Timer.periodic(_autoCombatInterval, (Timer timer) {
        if (_currentEnemy == null || _player.currentHealth <= 0 || _activeDungeon == null) {
          timer.cancel(); // Stop auto-combat if no enemy, player defeated, or dungeon exited
          notifyListeners();
          return;
        }
        _performAutoCombat();
        notifyListeners(); // Notify after auto-combat actions
      });
    }
  }

  /// Executes one round of auto-combat, including companion attacks, companion healing, and enemy attacks.
  void _performAutoCombat() {
    int totalCompanionDamage = _team.fold<int>(0, (int sum, Companion comp) => sum + comp.autoAttackDamage);
    int totalCompanionHealing = _team.fold<int>(0, (int sum, Companion comp) => sum + comp.healAmount);

    if (totalCompanionDamage > 0) {
      _dealDamageToEnemy(totalCompanionDamage, attackerName: 'Seus Companheiros');
    }

    if (totalCompanionHealing > 0 && _player.currentHealth < _player.effectiveMaxHealth) {
      // Player.heal() returns the actual amount healed, which is useful for logging/effects
      int actualHealed = _player.heal(totalCompanionHealing);
      if (actualHealed > 0) {
        _log('Seus Companheiros curam você por $actualHealed HP.');
        _pendingCombatEffects.add(_PendingCombatEffect(type: CombatEffectType.healPlayer, value: actualHealed));
      }
    }

    // Only enemy attacks if player is alive and enemy is still standing
    if (_currentEnemy != null && _currentEnemy!.currentHealth > 0 && _player.currentHealth > 0) {
      _enemyAttack();
    }
  }

  /// Spawns a new enemy based on the current active dungeon and player level.
  void _spawnNewEnemy() {
    if (_activeDungeon == null) {
      _currentEnemy = null; // No dungeon active, no enemy
      _autoCombatTimer?.cancel();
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
    notifyListeners();
    _startAutoCombatTimer();
  }

  /// Calculates and applies damage to the current enemy.
  void _dealDamageToEnemy(int baseDamage, {String attackerName = 'Você'}) {
    if (_currentEnemy == null || _player.currentHealth <= 0 || _activeDungeon == null) return;

    int actualDamage = max(1, baseDamage - _currentEnemy!.defense);
    _currentEnemy!.takeDamage(actualDamage);
    _log('$attackerName causa $actualDamage de dano ao ${_currentEnemy!.name}.');
    _pendingCombatEffects.add(_PendingCombatEffect(type: CombatEffectType.damageToEnemy, value: actualDamage));

    if (_currentEnemy!.isDefeated) {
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
      Future<void>.delayed(const Duration(seconds: 2), () {
        _spawnNewEnemy(); // Spawn new enemy or clear dungeon after a delay
        notifyListeners();
      });
    }
  }

  /// Calculates and applies damage from the current enemy to the player.
  void _enemyAttack() {
    if (_currentEnemy == null || _player.currentHealth <= 0) return;

    int actualDamage = max(1, _currentEnemy!.attack - _player.effectiveDefense);
    _player.takeDamage(actualDamage);
    _log('${_currentEnemy!.name} ataca você, causando $actualDamage de dano.');
    _pendingCombatEffects.add(_PendingCombatEffect(type: CombatEffectType.damageToPlayer, value: actualDamage));

    if (_player.currentHealth <= 0) {
      _log('Você foi derrotado pelo ${_currentEnemy!.name}!');
      // Player defeated: reset health, apply gold penalty, and exit dungeon.
      _player.currentHealth = _player.effectiveMaxHealth; // Restore to full effectiveMaxHealth
      _gold = max(0, _gold - 50); // Penalty
      _log('Você reviveu, mas perdeu 50 de ouro.');
      exitDungeon(); // Exit dungeon upon defeat
    }
  }

  // --- Public Action Methods ---

  /// Initiates a manual attack from the player against the current enemy.
  void playerAttack() {
    if (_currentEnemy == null || _player.currentHealth <= 0 || _activeDungeon == null) {
      _log('Nenhum inimigo para atacar!');
      return;
    }
    _dealDamageToEnemy(_player.effectiveAttack, attackerName: _player.name);
    notifyListeners();
  }

  /// Attempts to buy an equipment item from the shop.
  void buyEquipment(Equipment item) {
    if (_gold >= item.cost) {
      _gold -= item.cost;
      _inventory.add(item);
      _log('Comprou ${item.name} por ${item.cost} de ouro.');
      notifyListeners();
    } else {
      _log('Não há ouro suficiente para ${item.name}.');
    }
  }

  /// Equips an item to the player. If it's a weapon, it replaces the current weapon.
  /// If it's armor, it replaces the current armor.
  void equipItem(Equipment item) {
    if (!_inventory.contains(item)) return; // Item must be in inventory

    if (item.type == EquipmentType.weapon) {
      _player.equippedWeapon = item;
      _log('Equipou ${item.name}. (Ataque total: ${_player.effectiveAttack})');
    } else if (item.type == EquipmentType.armor) {
      _player.equippedArmor = item;
      _log('Equipou ${item.name}. (Defesa total: ${_player.effectiveDefense})');
    }
    notifyListeners();
  }

  /// Attempts to recruit a companion for the player's team.
  void recruitCompanion(Companion companion) {
    if (_gold >= companion.cost) {
      _gold -= companion.cost;
      _team.add(companion);
      _log('Recrutou ${companion.name} por ${companion.cost} de ouro.');
      _startAutoCombatTimer(); // Restart to update auto-damage/heal contribution
      notifyListeners();
    } else {
      _log('Não há ouro suficiente para recrutar ${companion.name}.');
    }
  }

  /// Attempts to level up a specific companion.
  void levelUpCompanion(Companion companion) {
    if (_team.contains(companion)) {
      if (_gold >= companionLevelUpCost) {
        _gold -= companionLevelUpCost;
        companion.levelUp();
        _log('${companion.name} subiu para o Nível ${companion.level}!');
        notifyListeners();
      } else {
        _log('Não há ouro suficiente para subir o nível de ${companion.name}.');
      }
    }
  }

  /// Attempts to heal the player by a specified amount for a cost in gold.
  /// Returns the actual amount of health restored, or 0 if healing failed.
  int healPlayer(int amount, {required int cost}) {
    if (_player.currentHealth >= _player.effectiveMaxHealth) {
      _log('Sua vida já está cheia!');
      return 0; // Already full health
    }
    if (_gold >= cost) {
      _gold -= cost;
      int healedAmount = _player.heal(amount); // Use the player's heal method
      if (healedAmount > 0) {
        _log('Você se curou por $healedAmount HP. (Máx HP: ${_player.effectiveMaxHealth})');
        _pendingCombatEffects.add(_PendingCombatEffect(type: CombatEffectType.healPlayer, value: healedAmount));
      }
      notifyListeners();
      return healedAmount;
    } else {
      _log('Não há ouro suficiente para curar.');
      return 0; // Not enough gold
    }
  }

  /// Attempts to spend an attribute point on the player's chosen attribute.
  void spendAttributePoint(String attributeName) {
    if (_player.attributePoints > 0) {
      _player.addAttribute(attributeName);
      _log('Atributo "$attributeName" aumentado.');
      notifyListeners();
    } else {
      _log('Não há pontos de atributo disponíveis.');
    }
  }

  /// Attempts to spend a skill point on the player's chosen skill.
  /// For simplicity, uses attribute points for skills as well.
  void spendSkillPoint(String skillName) {
    if (_player.attributePoints > 0) {
      _player.addSkillLevel(skillName);
      _log('Habilidade "$skillName" aumentada.');
      notifyListeners();
    } else {
      _log('Não há pontos de habilidade disponíveis (use pontos de atributo).');
    }
  }

  /// Enters a specified dungeon, starting the combat sequence.
  void enterDungeon(Dungeon dungeon) {
    if (_player.level < dungeon.requiredPlayerLevel) {
      _log('Você precisa ser Nível ${dungeon.requiredPlayerLevel} para entrar na ${dungeon.name}.');
      return;
    }
    if (_activeDungeon != null) {
      _log('Você já está em uma masmorra (${_activeDungeon!.name}). Saia antes de entrar em outra.');
      return;
    }

    _activeDungeon = dungeon;
    _currentDungeonEnemyIndex = 0;
    _log('Entrou na ${dungeon.name}. Prepare-se para o combate!');
    _spawnNewEnemy();
    notifyListeners();
  }

  /// Exits the current active dungeon.
  void exitDungeon() {
    if (_activeDungeon == null) return;

    _log('Você saiu da ${_activeDungeon!.name}.');
    _activeDungeon = null;
    _currentEnemy = null;
    _autoCombatTimer?.cancel();
    _currentDungeonEnemyIndex = -1;
    notifyListeners();
  }
}

// --- UI Components ---

/// Data model for a floating text effect (damage, heal, etc.).
class _FloatingTextEffect {
  final UniqueKey key;
  final int value; // The number to display
  final Offset startPosition;
  final Color color;

  const _FloatingTextEffect({
    required this.key,
    required this.value,
    required this.startPosition,
    this.color = Colors.red,
  });
}

/// A widget that animates a floating number: fades out and moves upwards.
class _FloatingTextEffectWidget extends StatefulWidget {
  final int value;
  final Color color;
  final Duration animationDuration;
  final VoidCallback onAnimationComplete;

  const _FloatingTextEffectWidget({
    required super.key,
    required this.value,
    this.color = Colors.red,
    this.animationDuration = const Duration(milliseconds: 700),
    required this.onAnimationComplete,
  });

  @override
  State<_FloatingTextEffectWidget> createState() => _FloatingTextEffectWidgetState();
}

class _FloatingTextEffectWidgetState extends State<_FloatingTextEffectWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacityAnimation;
  late Animation<double> _offsetAnimation; // For vertical movement

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.animationDuration,
    );

    _opacityAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.5, 1.0, curve: Curves.easeOut),
      ),
    );

    _offsetAnimation = Tween<double>(begin: 0.0, end: -50.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
    );

    _controller.forward().then((_) {
      widget.onAnimationComplete();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) {
        // Calculate the effective alpha for the color.
        // The original code used `widget.color.withOpacity(_opacityAnimation.value)`.
        // To accurately replace the deprecated call and maintain its original visual intent (which
        // effectively multiplied the color's existing alpha by _opacityAnimation.value),
        // we explicitly construct an ARGB color.
        // Fix: Apply the suggested pattern from the error message using Color.opacity
        final int textAlpha = ((widget.color.opacity * _opacityAnimation.value) * 255.0).round() & 0xff;
        final Color animatedTextColor = Color.fromARGB(textAlpha, widget.color.red, widget.color.green, widget.color.blue);

        // Apply the same alpha logic to the shadow color (Colors.black).
        // Fix: Apply the suggested pattern from the error message using Color.opacity
        final int shadowAlpha = ((Colors.black.opacity * _opacityAnimation.value) * 255.0).round() & 0xff;
        final Color animatedShadowColor = Color.fromARGB(shadowAlpha, Colors.black.red, Colors.black.green, Colors.black.blue);

        return Opacity(
          opacity: _opacityAnimation.value,
          child: Transform.translate(
            offset: Offset(0, _offsetAnimation.value),
            child: Text(
              widget.value.toString(),
              style: Theme.of(context).textTheme.headlineSmall!.copyWith(
                    color: animatedTextColor, // Use the explicitly constructed color
                    fontWeight: FontWeight.bold,
                    shadows: <Shadow>[
                      Shadow(
                        blurRadius: 3.0,
                        color: animatedShadowColor, // Animate shadow color opacity as well
                        offset: const Offset(1.0, 1.0),
                      ),
                    ],
                  ),
            ),
          ),
        );
      },
    );
  }
}

// --- Main App & Screens ---

/// The main screen of the RPG game, hosting navigation to different sections.
class RpgGameScreen extends StatefulWidget {
  const RpgGameScreen({super.key});

  @override
  State<RpgGameScreen> createState() => _RpgGameScreenState();
}

class _RpgGameScreenState extends State<RpgGameScreen> with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> widgetOptions = <Widget>[
      CombatScreen(onNavigateToDungeons: () => _onItemTapped(4)),
      const InventoryScreen(),
      const TeamScreen(),
      const ShopScreen(),
      DungeonScreen(onDungeonEntered: () => _onItemTapped(0)),
      const AttributesAndSkillsScreen(), // New screen for attributes/skills
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Aventura RPG'),
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: widgetOptions,
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.gavel),
            label: 'Combate',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.backpack),
            label: 'Inventário',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Equipe',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.store),
            label: 'Loja',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.castle),
            label: 'Masmorras',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.accessibility_new), // Icon for attributes/skills
            label: 'Atributos',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Theme.of(context).colorScheme.onSurfaceVariant,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed, // Ensures all items are visible
      ),
    );
  }
}

/// The combat screen where the player fights enemies.
class CombatScreen extends StatefulWidget {
  final VoidCallback? onNavigateToDungeons;

  const CombatScreen({super.key, this.onNavigateToDungeons});

  @override
  State<CombatScreen> createState() => _CombatScreenState();
}

class _CombatScreenState extends State<CombatScreen> {
  final GlobalKey _enemyImageKey = GlobalKey(); // Key to get the RenderBox of the enemy image
  final GlobalKey _playerImageKey = GlobalKey(); // Key to get the RenderBox of the player image
  final List<_FloatingTextEffect> _floatingTextEffects = <_FloatingTextEffect>[];

  /// Displays a floating text effect at a given position.
  void _showFloatingTextEffect(int value, Offset position, {Color color = Colors.red}) {
    setState(() {
      _floatingTextEffects.add(_FloatingTextEffect(
        key: UniqueKey(),
        value: value,
        startPosition: position,
        color: color,
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    final RpgGameData gameData = Provider.of<RpgGameData>(context);
    final Player player = gameData.player;
    final Enemy? currentEnemy = gameData.currentEnemy;
    final Dungeon? activeDungeon = gameData.activeDungeon;

    final int totalCompanionAutoDamage = gameData.team.fold<int>(0, (int sum, Companion comp) => sum + comp.autoAttackDamage);
    final int totalCompanionAutoHealing = gameData.team.fold<int>(0, (int sum, Companion comp) => sum + comp.healAmount);

    final int playerDamageToEnemy = currentEnemy != null ? max(1, player.effectiveAttack - currentEnemy.defense) : 0;
    final int enemyDamageToPlayer = currentEnemy != null ? max(1, currentEnemy.attack - player.effectiveDefense) : 0;

    // Process pending combat effects after the current frame is built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        for (final _PendingCombatEffect effect in gameData.pendingCombatEffects) {
          if (effect.type == CombatEffectType.damageToEnemy) {
            final RenderBox? renderBox = _enemyImageKey.currentContext?.findRenderObject() as RenderBox?;
            if (renderBox != null) {
              final Offset center = Offset(renderBox.size.width / 2, renderBox.size.height / 2);
              final Offset globalPosition = renderBox.localToGlobal(center);
              _showFloatingTextEffect(effect.value, globalPosition, color: Colors.red);
            }
          } else if (effect.type == CombatEffectType.damageToPlayer) {
            final RenderBox? renderBox = _playerImageKey.currentContext?.findRenderObject() as RenderBox?;
            if (renderBox != null) {
              final Offset center = Offset(renderBox.size.width / 2, renderBox.size.height / 2);
              final Offset globalPosition = renderBox.localToGlobal(center);
              _showFloatingTextEffect(effect.value, globalPosition, color: Colors.red);
            }
          } else if (effect.type == CombatEffectType.healPlayer) {
            final RenderBox? renderBox = _playerImageKey.currentContext?.findRenderObject() as RenderBox?;
            if (renderBox != null) {
              final Offset center = Offset(renderBox.size.width / 2, renderBox.size.height / 2);
              final Offset globalPosition = renderBox.localToGlobal(center);
              _showFloatingTextEffect(effect.value, globalPosition, color: Colors.green);
            }
          }
        }
        gameData.clearPendingCombatEffects(); // Clear after processing
      }
    });

    return Stack(
      children: <Widget>[
        Column(
          children: <Widget>[
            // Player Status
            Card(
              margin: const EdgeInsets.all(8.0),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Image.network(_kPlayerImageUrl, key: _playerImageKey, width: 64, height: 64, fit: BoxFit.cover),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                '${player.name} (Lvl ${player.level})',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              LinearProgressIndicator(
                                value: player.currentHealth / player.effectiveMaxHealth, // Use effectiveMaxHealth
                                color: Colors.green,
                                backgroundColor: Colors.grey[300],
                              ),
                              Text('HP: ${player.currentHealth}/${player.effectiveMaxHealth}', // Use effectiveMaxHealth
                                  style: Theme.of(context).textTheme.bodyMedium),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: <Widget>[
                        Text('Ataque: ${player.effectiveAttack}', style: Theme.of(context).textTheme.bodyLarge),
                        Text('Defesa: ${player.effectiveDefense}', style: Theme.of(context).textTheme.bodyLarge),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: <Widget>[
                        Text('Força: ${player.strength}', style: Theme.of(context).textTheme.bodySmall),
                        Text('Destreza: ${player.dexterity}', style: Theme.of(context).textTheme.bodySmall),
                        Text('Constituição: ${player.constitution}', style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('Ouro: ${gameData.gold}', style: Theme.of(context).textTheme.titleMedium),
                    Text('XP: ${player.currentExperience}/${player.experienceToNextLevel} (Próximo Nível)',
                        style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: <Widget>[
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: player.currentHealth < player.effectiveMaxHealth // Use effectiveMaxHealth
                                ? () {
                                    const int healCost = 50;
                                    final int healAmount = player.effectiveMaxHealth ~/ 4; // Use effectiveMaxHealth
                                    gameData.healPlayer(healAmount, cost: healCost);
                                  }
                                : null,
                            icon: const Icon(Icons.local_hospital),
                            label: const Text('Curar (50G)'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.lightGreen,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: <Widget>[
                    // Enemy Status
                    if (activeDungeon != null)
                      if (currentEnemy != null)
                        Card(
                          margin: const EdgeInsets.all(8.0),
                          color: Theme.of(context).colorScheme.errorContainer,
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    Image.network(currentEnemy.imageUrl,
                                        key: _enemyImageKey, width: 64, height: 64, fit: BoxFit.cover),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            currentEnemy.name,
                                            style: Theme.of(context).textTheme.titleLarge,
                                          ),
                                          LinearProgressIndicator(
                                            value: currentEnemy.currentHealth / currentEnemy.maxHealth,
                                            color: Colors.red,
                                            backgroundColor: Colors.grey[300],
                                          ),
                                          Text('HP: ${currentEnemy.currentHealth}/${currentEnemy.maxHealth}',
                                              style: Theme.of(context).textTheme.bodyMedium),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                                  children: <Widget>[
                                    Text('Ataque: ${currentEnemy.attack}', style: Theme.of(context).textTheme.bodyLarge),
                                    Text('Defesa: ${currentEnemy.defense}', style: Theme.of(context).textTheme.bodyLarge),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text('Dano do Jogador: $playerDamageToEnemy', style: Theme.of(context).textTheme.bodySmall),
                                Text('Dano do Inimigo: $enemyDamageToPlayer', style: Theme.of(context).textTheme.bodySmall),
                                if (totalCompanionAutoDamage > 0)
                                  Text('Dano dos Companheiros: $totalCompanionAutoDamage',
                                      style: Theme.of(context).textTheme.bodySmall),
                                if (totalCompanionAutoHealing > 0)
                                  Text('Cura dos Companheiros: $totalCompanionAutoHealing',
                                      style: Theme.of(context).textTheme.bodySmall!.copyWith(color: Colors.green)),
                              ],
                            ),
                          ),
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Text(
                            'Carregando próximo inimigo na ${activeDungeon.name}...',
                            style: Theme.of(context).textTheme.headlineSmall,
                            textAlign: TextAlign.center,
                          ),
                        )
                    else
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          children: <Widget>[
                            Text(
                              'Explore masmorras para encontrar inimigos!',
                              style: Theme.of(context).textTheme.headlineSmall,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: widget.onNavigateToDungeons,
                              icon: const Icon(Icons.castle),
                              label: const Text('Ir para Masmorras'),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                    // Combat Button
                    if (currentEnemy != null && player.currentHealth > 0 && activeDungeon != null)
                      ElevatedButton.icon(
                        onPressed: () {
                          gameData.playerAttack();
                        },
                        icon: const Icon(Icons.gavel),
                        label: Text('Atacar ${currentEnemy.name}'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).colorScheme.primary,
                          foregroundColor: Theme.of(context).colorScheme.onPrimary,
                          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                          textStyle: Theme.of(context).textTheme.headlineSmall,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    const SizedBox(height: 16),
                    // Combat Log
                    Card(
                      margin: const EdgeInsets.all(8.0),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Registro de Combate:',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const Divider(),
                            ...gameData.combatLog
                                .map<Text>((String log) => Text(log, style: Theme.of(context).textTheme.bodySmall))
                                .toList(),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        // Damage/Heal number overlay
        ..._floatingTextEffects.map<Positioned>((_FloatingTextEffect effect) {
          // Adjust position to roughly center the text over the image
          return Positioned(
            left: effect.startPosition.dx - 20, // Arbitrary adjustment to center horizontally
            top: effect.startPosition.dy - 20, // Arbitrary adjustment to move slightly above
            child: _FloatingTextEffectWidget(
              key: effect.key,
              value: effect.value,
              color: effect.color,
              animationDuration: const Duration(milliseconds: 700), // Explicitly providing the default duration
              onAnimationComplete: () {
                setState(() {
                  _floatingTextEffects.removeWhere((_FloatingTextEffect e) => e.key == effect.key);
                });
              },
            ),
          );
        }).toList(),
      ],
    );
  }
}

/// The inventory screen where the player can view and equip items.
class InventoryScreen extends StatelessWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final RpgGameData gameData = Provider.of<RpgGameData>(context);
    final Player player = gameData.player;

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text('Inventário do ${player.name}', style: Theme.of(context).textTheme.headlineMedium),
        ),
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column( // Changed from Row to Column to accommodate attributes below
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        children: <Widget>[
                          Text('Arma Equipada:', style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 8),
                          player.equippedWeapon != null
                              ? Image.network(player.equippedWeapon!.imageUrl, width: 80, height: 80, fit: BoxFit.cover)
                              : const Icon(Icons.category, size: 80, color: Colors.grey),
                          Text(player.equippedWeapon?.name ?? 'Nenhuma', style: Theme.of(context).textTheme.titleSmall),
                          if (player.equippedWeapon != null)
                            Text('Ataque +${player.equippedWeapon!.attackBonus}', style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        children: <Widget>[
                          Text('Armadura Equipada:', style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 8),
                          player.equippedArmor != null
                              ? Image.network(player.equippedArmor!.imageUrl, width: 80, height: 80, fit: BoxFit.cover)
                              : const Icon(Icons.shield, size: 80, color: Colors.grey),
                          Text(player.equippedArmor?.name ?? 'Nenhuma', style: Theme.of(context).textTheme.titleSmall),
                          if (player.equippedArmor != null)
                            Text('Defesa +${player.equippedArmor!.defenseBonus}', style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Atributos:',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: <Widget>[
                    Text('Força: ${player.strength}', style: Theme.of(context).textTheme.bodySmall),
                    Text('Destreza: ${player.dexterity}', style: Theme.of(context).textTheme.bodySmall),
                    Text('Constituição: ${player.constitution}', style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: <Widget>[
                    Text('Inteligência: ${player.intelligence}', style: Theme.of(context).textTheme.bodySmall),
                    Text('Percepção: ${player.perception}', style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: gameData.inventory.isEmpty
              ? Center(
                  child: Text('Seu inventário está vazio!', style: Theme.of(context).textTheme.titleLarge),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(8.0),
                  itemCount: gameData.inventory.length,
                  itemBuilder: (BuildContext context, int index) {
                    final Equipment item = gameData.inventory[index];
                    final bool isEquipped = (item.type == EquipmentType.weapon && player.equippedWeapon?.id == item.id) ||
                        (item.type == EquipmentType.armor && player.equippedArmor?.id == item.id);

                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4.0),
                      child: ListTile(
                        leading: Image.network(item.imageUrl, width: 48, height: 48, fit: BoxFit.cover),
                        title: Text(item.name),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(item.description),
                            Text(
                                '${item.type == EquipmentType.weapon ? 'Ataque' : 'Defesa'} +${item.type == EquipmentType.weapon ? item.attackBonus : item.defenseBonus}'),
                          ],
                        ),
                        trailing: ElevatedButton(
                          onPressed: isEquipped ? null : () => gameData.equipItem(item),
                          child: Text(isEquipped ? 'Equipado' : 'Equipar'),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// The team screen where the player can view and manage their companions.
class TeamScreen extends StatelessWidget {
  const TeamScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final RpgGameData gameData = Provider.of<RpgGameData>(context);
    final Player player = gameData.player;

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text('Equipe de ${player.name}', style: Theme.of(context).textTheme.headlineMedium),
        ),
        Expanded(
          child: gameData.team.isEmpty
              ? Center(
                  child: Text('Sua equipe está vazia! Recrute companheiros na loja.',
                      style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(8.0),
                  itemCount: gameData.team.length,
                  itemBuilder: (BuildContext context, int index) {
                    final Companion companion = gameData.team[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4.0),
                      child: ListTile(
                        leading: Image.network(companion.imageUrl, width: 48, height: 48, fit: BoxFit.cover),
                        title: Text('${companion.name} (Lvl ${companion.level})'),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(companion.description),
                            Text('Dano Auto: ${companion.autoAttackDamage}'),
                            if (companion.healAmount > 0)
                              Text('Cura Auto: ${companion.healAmount}', style: const TextStyle(color: Colors.green)),
                          ],
                        ),
                        trailing: ElevatedButton(
                          onPressed: () => gameData.levelUpCompanion(companion),
                          child: Text('Upar (${RpgGameData.companionLevelUpCost}G)'),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// The shop screen where the player can buy equipment and recruit companions.
class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final RpgGameData gameData = Provider.of<RpgGameData>(context);

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Loja de Equipamentos', style: Theme.of(context).textTheme.headlineMedium),
            const Divider(),
            ...gameData.availableEquipment.map<Widget>((Equipment item) {
              final bool canAfford = gameData.gold >= item.cost;
              final bool alreadyOwned = gameData.inventory.any((Equipment e) => e.id == item.id);
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 8.0),
                child: ListTile(
                  leading: Image.network(item.imageUrl, width: 48, height: 48, fit: BoxFit.cover),
                  title: Text(item.name),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(item.description),
                      Text(
                          '${item.type == EquipmentType.weapon ? 'Ataque' : 'Defesa'} +${item.type == EquipmentType.weapon ? item.attackBonus : item.defenseBonus}'),
                    ],
                  ),
                  trailing: ElevatedButton(
                    onPressed: alreadyOwned
                        ? null
                        : (canAfford ? () => gameData.buyEquipment(item) : null),
                    child: Text(
                      alreadyOwned
                          ? 'Comprado'
                          : (canAfford ? 'Comprar (${item.cost} G)' : 'Sem Ouro (${item.cost} G)'),
                    ),
                  ),
                ),
              );
            }).toList(),
            const SizedBox(height: 24),
            Text('Recrutar Companheiros', style: Theme.of(context).textTheme.headlineMedium),
            const Divider(),
            ...gameData.availableCompanions.map<Widget>((Companion companion) {
              final bool canAfford = gameData.gold >= companion.cost;
              final bool alreadyOwned = gameData.team.any((Companion c) => c.id == companion.id);
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 8.0),
                child: ListTile(
                  leading: Image.network(companion.imageUrl, width: 48, height: 48, fit: BoxFit.cover),
                  title: Text(companion.name),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(companion.description),
                      Text('Dano Auto: ${companion.autoAttackDamage}'),
                      if (companion.healAmount > 0)
                        Text('Cura Auto: ${companion.healAmount}', style: const TextStyle(color: Colors.green)),
                    ],
                  ),
                  trailing: ElevatedButton(
                    onPressed: alreadyOwned
                        ? null
                        : (canAfford ? () => gameData.recruitCompanion(companion) : null),
                    child: Text(
                      alreadyOwned
                          ? 'Recrutado'
                          : (canAfford ? 'Recrutar (${companion.cost} G)' : 'Sem Ouro (${companion.cost} G)'),
                    ),
                  ),
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }
}

/// The dungeon screen where the player can choose and enter dungeons.
class DungeonScreen extends StatelessWidget {
  final VoidCallback onDungeonEntered;

  const DungeonScreen({super.key, required this.onDungeonEntered});

  @override
  Widget build(BuildContext context) {
    final RpgGameData gameData = Provider.of<RpgGameData>(context);
    final Player player = gameData.player;

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text('Masmorras Disponíveis', style: Theme.of(context).textTheme.headlineMedium),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(8.0),
            itemCount: gameData.availableDungeons.length,
            itemBuilder: (BuildContext context, int index) {
              final Dungeon dungeon = gameData.availableDungeons[index];
              final bool canEnter = player.level >= dungeon.requiredPlayerLevel && gameData.activeDungeon == null;
              final bool isActive = gameData.activeDungeon?.id == dungeon.id;

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 4.0),
                child: ListTile(
                  leading: Image.network(dungeon.imageUrl, width: 48, height: 48, fit: BoxFit.cover),
                  title: Text(dungeon.name),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(dungeon.description),
                      Text('Nível Requerido: ${dungeon.requiredPlayerLevel}', style: Theme.of(context).textTheme.bodySmall),
                      if (isActive)
                        Text('ATIVO',
                            style: Theme.of(context).textTheme.bodySmall!.copyWith(color: Colors.green, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (isActive)
                        ElevatedButton(
                          onPressed: () => gameData.exitDungeon(),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                          child: const Text('Sair'),
                        )
                      else
                        ElevatedButton(
                          onPressed: canEnter
                              ? () {
                                  gameData.enterDungeon(dungeon);
                                  onDungeonEntered(); // Switch to Combat tab
                                }
                              : null,
                          child: Text(canEnter ? 'Entrar' : 'Nível ${dungeon.requiredPlayerLevel}'),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// The screen where the player can view and spend attribute/skill points.
class AttributesAndSkillsScreen extends StatelessWidget {
  const AttributesAndSkillsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final RpgGameData gameData = Provider.of<RpgGameData>(context);
    final Player player = gameData.player;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Atributos de ${player.name}',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const Divider(),
          Text(
            'Pontos de Atributo Disponíveis: ${player.attributePoints}',
            style: Theme.of(context).textTheme.titleLarge!.copyWith(
                  color: player.attributePoints > 0 ? Colors.green : Colors.grey,
                ),
          ),
          const SizedBox(height: 16),
          _buildAttributeRow(
            context,
            'Força',
            player.strength,
            player.attributePoints > 0 ? () => gameData.spendAttributePoint('Força') : null,
          ),
          _buildAttributeRow(
            context,
            'Destreza',
            player.dexterity,
            player.attributePoints > 0 ? () => gameData.spendAttributePoint('Destreza') : null,
          ),
          _buildAttributeRow(
            context,
            'Inteligência',
            player.intelligence,
            player.attributePoints > 0 ? () => gameData.spendAttributePoint('Inteligência') : null,
          ),
          _buildAttributeRow(
            context,
            'Constituição',
            player.constitution,
            player.attributePoints > 0 ? () => gameData.spendAttributePoint('Constituição') : null,
          ),
          _buildAttributeRow(
            context,
            'Percepção',
            player.perception,
            player.attributePoints > 0 ? () => gameData.spendAttributePoint('Percepção') : null,
          ),
          const SizedBox(height: 24),
          Text(
            'Habilidades de ${player.name}',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const Divider(),
          ...player.skills.entries.map<Widget>((MapEntry<String, int> entry) {
            final String skillName = entry.key;
            final int skillLevel = entry.value;
            return _buildSkillRow(
              context,
              skillName,
              skillLevel,
              player.attributePoints > 0 ? () => gameData.spendSkillPoint(skillName) : null,
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildAttributeRow(BuildContext context, String name, int value, VoidCallback? onUpgrade) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              '$name: $value',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          ElevatedButton.icon(
            onPressed: onUpgrade,
            icon: const Icon(Icons.add),
            label: const Text('Upar'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.secondary,
              foregroundColor: Theme.of(context).colorScheme.onSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkillRow(BuildContext context, String name, int level, VoidCallback? onUpgrade) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              '$name (Lvl $level)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          ElevatedButton.icon(
            onPressed: onUpgrade,
            icon: const Icon(Icons.add),
            label: const Text('Upar'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.secondary,
              foregroundColor: Theme.of(context).colorScheme.onSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

void main() {
  runApp(
    ChangeNotifierProvider<RpgGameData>(
      create: (BuildContext context) => RpgGameData(),
      builder: (BuildContext context, Widget? child) {
        return MaterialApp(
          title: 'Aventura RPG',
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
            useMaterial3: true,
          ),
          home: const RpgGameScreen(),
        );
      },
    ),
  );
}
