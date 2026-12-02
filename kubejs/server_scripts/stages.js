// Система стадий AStages для 7 эпох "Хроник Забытой Арканы"
// Все заблокированные предметы и рецепты автоматически скрываются в JEI до открытия соответствующей эпохи
// и защищены от выпадения в луте сундуков/мобов через associateLootRestriction().

const ServerQuestFile = Java.loadClass('dev.ftb.mods.ftbquests.quest.ServerQuestFile')

// Квесты открытия эпох (ID из config/ftbquests/quests/chapters/epoch_*.snbt)
// Автосинхронизация гарантирует, что все участники FTB-команды (в том числе на уже
// существующем сервере, где квест был закрыт раньше) получат нужные стадии AStages.
const EPOCH_UNLOCK_QUESTS = [
  ['epoch_1', '46CCBC42E4916176'],
  ['epoch_2', '7AD6C1CF2782BD00'],
  ['epoch_3', '754F6EED8636E300'],
  ['epoch_4', '1E511ACFD8410007'],
  ['epoch_5', '3EA85341055225B5'],
  ['epoch_6', '5F7D63B3BF51635C']
]

function syncEpochStagesFromQuests(player, showAlert) {
  if (!player || player.level.isClientSide()) return
  try {
    const file = ServerQuestFile.INSTANCE
    if (!file) return
    const teamData = file.getOrCreateTeamData(player)
    if (!teamData) return

    for (const [stage, questHex] of EPOCH_UNLOCK_QUESTS) {
      if (AStages.playerHasStage(player, stage)) continue
      const quest = file.getQuest(file.getID(questHex))
      if (quest && teamData.isCompleted(quest)) {
        AStages.addStageToPlayer(player, stage, showAlert, false, false)
      }
    }
  } catch (e) {
    console.warn('[Epochs Stage Sync] ' + e)
  }
}

PlayerEvents.loggedIn(event => {
  const player = event.player
  if (!AStages.playerHasStage(player, 'epoch_0')) {
    AStages.addStageToPlayer(player, 'epoch_0')
  }
  syncEpochStagesFromQuests(player, false)
  event.server.scheduleInTicks(20, () => syncEpochStagesFromQuests(player, false))
})

PlayerEvents.tick(event => {
  const player = event.player
  if (player.level.isClientSide() || player.age % 40 !== 0) return
  syncEpochStagesFromQuests(player, true)
})

// --- Измерения по эпохам ---
AStages.addRestrictionForDimension('epochs/dim_twilight', 'epoch_2', 'twilightforest:twilight_forest')
AStages.addRestrictionForDimension('epochs/dim_witchery_spirit', 'epoch_3', 'witchery:spirit_world')
AStages.addRestrictionForDimension('epochs/dim_witchery_torment', 'epoch_3', 'witchery:torment')
AStages.addRestrictionForDimension('epochs/dim_witchery_mirror', 'epoch_3', 'witchery:mirror_world')
AStages.addRestrictionForDimension('epochs/dim_outer_lands', 'epoch_4', 'thaumcraft:outer_lands')
AStages.addRestrictionForDimension('epochs/dim_pocket_plane', 'epoch_4', 'thaumichorizons:pocket_plane')
AStages.addRestrictionForDimension('epochs/dim_the_end', 'epoch_5', 'minecraft:the_end')
AStages.addRestrictionForDimension('epochs/dim_tt_bedrock', 'epoch_5', 'thaumic_tinkerer:bedrock')

// --- Моды и рецепты по эпохам ---
const STAGE_MODS = [
  // Эпоха 1: Тауматургия, ранние боссы, простое хранение и аддоны Таумкрафта
  ['epoch_1', 'automagy'],
  ['epoch_1', 'thaumicbases'],
  ['epoch_1', 'meetyourfight'],
  ['epoch_1', 'mowziesmobs'],
  ['epoch_1', 'toms_storage'],
  // Эпоха 2: Сумеречный лес и электрика Create
  ['epoch_2', 'twilightforest'],
  ['epoch_2', 'createaddition'],
  // Эпоха 3: Магия Ведьмовства (Witchery)
  ['epoch_3', 'witchery'],
  // Эпоха 4: Забытые тайны, Запретная магия и Боссы Массового Разрушения
  ['epoch_4', 'forbidden_magic'],
  ['epoch_4', 'thaumichorizons'],
  ['epoch_4', 'thaumicfutures'],
  ['epoch_4', 'bosses_of_mass_destruction'],
  // Эпоха 5: Ихор, МЭ-эссенция и Катаклизм
  ['epoch_5', 'thaumic_tinkerer'],
  ['epoch_5', 'ae2'],
  ['epoch_5', 'thaumicenergistics'],
  ['epoch_5', 'cataclysm'],
  // Эпоха 6: Драконик, Powah и Flux Networks
  ['epoch_6', 'draconicevolution'],
  ['epoch_6', 'powah'],
  ['epoch_6', 'fluxnetworks']
]

for (const [stage, modId] of STAGE_MODS) {
  AStages.addRestrictionForMod(`epochs/mod_${modId}`, stage, modId).associateLootRestriction()
  AStages.addRestrictionForModRecipe(`epochs/rec_${modId}`, stage, modId)
}

// --- Thaumcraft 4C: поэтапное открытие внутри мода ---
// В Эпохе 0 доступны только wand_cap_iron, salis_mundus, thaumonomicon и casting_wand (ключ к Эпохе 1).
AStages.addRestrictionForMod('epochs/mod_thaumcraft', 'epoch_1', 'thaumcraft')
  .ignoreItems(
    'thaumcraft:thaumonomicon',
    'thaumcraft:casting_wand',
    'thaumcraft:wand_cap_iron',
    'thaumcraft:salis_mundus'
  )
  .associateLootRestriction()

AStages.addRestrictionForModRecipe('epochs/rec_thaumcraft', 'epoch_1', 'thaumcraft')
  .ignoreItems(
    'thaumcraft:thaumonomicon',
    'thaumcraft:casting_wand',
    'thaumcraft:wand_cap_iron',
    'thaumcraft:salis_mundus_smelting'
  )

const ITEM_GROUPS = [
  // Thaumcraft: Эпоха 2 (Эссенция)
  ['epochs/tc_essentia_tier', 'epoch_2', [
    'thaumcraft:alchemy_furnace',
    'thaumcraft:alembic',
    'thaumcraft:essentia_jar',
    'thaumcraft:essentia_tube',
    'thaumcraft:essentia_valve',
    'thaumcraft:essentia_filter',
    'thaumcraft:essentia_buffer',
    'thaumcraft:essentia_reservoir',
    'thaumcraft:alchemy_centrifuge'
  ]],
  // Thaumcraft: Эпоха 4 (Инфузия, Пустота, Древние земли)
  ['epochs/tc_infusion_tier', 'epoch_4', [
    'thaumcraft:infusion_matrix',
    'thaumcraft:arcane_pedestal',
    'thaumcraft:void_ingot',
    'thaumcraft:void_nugget',
    'thaumcraft:void_seed',
    'thaumcraft:void_robe_helmet',
    'thaumcraft:void_robe_chestplate',
    'thaumcraft:void_robe_leggings',
    'thaumcraft:void_helmet',
    'thaumcraft:void_chestplate',
    'thaumcraft:void_leggings',
    'thaumcraft:void_boots',
    'thaumcraft:void_sword',
    'thaumcraft:void_pickaxe',
    'thaumcraft:void_axe',
    'thaumcraft:void_shovel',
    'thaumcraft:void_hoe',
    'thaumcraft:eldritch_eye',
    'thaumcraft:primordial_pearl',
    'thaumcraft:hover_harness',
    'thaumcraft:focus_primal'
  ]],
  // Botania: Эпоха 2 (Рунический алтарь и руны)
  ['epochs/botania_runes_tier', 'epoch_2', [
    'botania:runic_altar',
    'botania:rune_water',
    'botania:rune_fire',
    'botania:rune_earth',
    'botania:rune_air',
    'botania:rune_spring',
    'botania:rune_summer',
    'botania:rune_autumn',
    'botania:rune_winter',
    'botania:rune_mana',
    'botania:rune_lust',
    'botania:rune_gluttony',
    'botania:rune_greed',
    'botania:rune_sloth',
    'botania:rune_wrath',
    'botania:rune_envy',
    'botania:rune_pride',
    'botania:thermalily',
    'botania:gourmaryllis',
    'botania:rosa_arcana',
    'botania:orechid',
    'botania:orechid_ignem'
  ]],
  // Botania: Эпоха 4 (Террасталь, Альфхейм, Гайя, Корпорея и Реликвии)
  ['epochs/botania_elven_gaia', 'epoch_4', [
    'botania:terra_plate',
    'botania:terrasteel_ingot',
    'botania:terrasteel_nugget',
    'botania:terrasteel_block',
    'botania:terra_sword',
    'botania:terra_pick',
    'botania:terra_axe',
    'botania:terrasteel_helmet',
    'botania:terrasteel_chestplate',
    'botania:terrasteel_leggings',
    'botania:terrasteel_boots',
    'botania:alfheim_portal',
    'botania:natura_pylon',
    'botania:gaia_pylon',
    'botania:elementium_ingot',
    'botania:elementium_nugget',
    'botania:elementium_block',
    'botania:pixie_dust',
    'botania:dragonstone',
    'botania:dragonstone_block',
    'botania:dreamwood_log',
    'botania:dreamwood',
    'botania:dreamwood_planks',
    'botania:dreamwood_twig',
    'botania:elven_spreader',
    'botania:gaia_spreader',
    'botania:gaia_ingot',
    'botania:life_essence',
    'botania:dice',
    'botania:spark',
    'botania:corporea_spark',
    'botania:corporea_index',
    'botania:flight_tiara',
    'botania:odin_ring',
    'botania:thor_ring',
    'botania:loki_ring',
    'botania:infinite_fruit',
    'botania:king_key',
    'botania:flugel_eye',
    'botania:kekimurus',
    'botania:entropinnyum',
    'botania:mana_mirror'
  ]],
  // Create (Латунь / Пар): Эпоха 2
  ['epochs/create_brass_e2', 'epoch_2', [
    'create:empty_blaze_burner',
    'create:blaze_burner',
    'create:brass_ingot',
    'create:brass_nugget',
    'create:brass_sheet',
    'create:brass_block',
    'create:brass_casing',
    'create:brass_funnel',
    'create:brass_tunnel',
    'create:precision_mechanism',
    'create:deployer',
    'create:mechanical_crafter',
    'create:crushing_wheel',
    'create:mechanical_drill',
    'create:steam_engine',
    'create:rotation_speed_controller',
    'create:mechanical_arm',
    'create:track'
  ]],
  // Боссы и трофеи высоких эпох
  ['epochs/boss_tier2', 'epoch_2', [
    'meetyourfight:devils_ante',
    'meetyourfight:fortunes_favor'
  ]],
  ['epochs/boss_tier5', 'epoch_5', [
    'meetyourfight:dusk_key',
    'meetyourfight:violet_bloom',
    'bosses_of_mass_destruction:obsidian_heart'
  ]],
  // Кастомные катализаторы переходов между эпохами (появляются в JEI в нужную эпоху)
  ['epochs/cat_e1', 'epoch_1', ['kubejs:twilight_catalyst']],
  ['epochs/cat_e2', 'epoch_2', ['kubejs:coven_sigil']],
  ['epochs/cat_e3', 'epoch_3', ['kubejs:eldritch_sigil']],
  ['epochs/cat_e4', 'epoch_4', ['kubejs:primordial_core']],
  ['epochs/cat_e5', 'epoch_5', ['kubejs:draconic_catalyst']],
  ['epochs/cat_e6', 'epoch_6', ['kubejs:arcana_heart']]
]

for (const [id, stage, items] of ITEM_GROUPS) {
  AStages.addRestrictionForItem(id, stage, items).associateLootRestriction()
}
