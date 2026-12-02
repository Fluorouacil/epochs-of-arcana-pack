// Эпоха 6: Эпоха Дракона и Хаоса
// 1. Виверновый нагрудник требует Пробуждённый Ихорный нагрудник и Катализатор Дракона.
// 2. Дракониевый нагрудник дополнительно требует трофеи Игниса и Маледиктуса (Cataclysm).
// 3. Финальный артефакт "Сердце Арканы" создаётся на слиянии тира CHAOTIC.

ServerEvents.recipes(event => {
  event.remove({ id: 'draconicevolution:tools/wyvern_chestpiece' })
  event.custom({
    type: 'draconicevolution:fusion_crafting',
    catalyst: {
      item: 'thaumic_tinkerer:awakened_ichorcloth_chest'
    },
    ingredients: [
      { item: 'kubejs:draconic_catalyst' },
      { item: 'draconicevolution:draconium_core' },
      { tag: 'forge:ingots/draconium' },
      { tag: 'forge:ingots/draconium' },
      { item: 'draconicevolution:basic_relay_crystal' },
      { item: 'draconicevolution:wyvern_energy_core' },
      { item: 'draconicevolution:basic_relay_crystal' },
      { item: 'powah:crystal_spirited' }
    ],
    result: {
      item: 'draconicevolution:wyvern_chestpiece'
    },
    tier: 'WYVERN',
    total_energy: 8000000
  }).id('epochs_of_arcana:epoch_6/wyvern_chestpiece')

  event.remove({ id: 'draconicevolution:tools/draconic_chestpiece' })
  event.custom({
    type: 'draconicevolution:fusion_crafting',
    catalyst: {
      item: 'draconicevolution:wyvern_chestpiece'
    },
    ingredients: [
      { item: 'cataclysm:ignitium_ingot' },
      { item: 'draconicevolution:wyvern_core' },
      { item: 'cataclysm:cursium_ingot' },
      { tag: 'forge:ingots/draconium_awakened' },
      { tag: 'forge:ingots/draconium_awakened' },
      { item: 'draconicevolution:awakened_core' },
      { item: 'draconicevolution:draconic_energy_core' },
      { item: 'powah:crystal_nitro' }
    ],
    result: {
      item: 'draconicevolution:draconic_chestpiece'
    },
    tier: 'DRACONIC',
    total_energy: 32000000
  }).id('epochs_of_arcana:epoch_6/draconic_chestpiece')

  event.custom({
    type: 'draconicevolution:fusion_crafting',
    catalyst: {
      item: 'kubejs:draconic_catalyst'
    },
    ingredients: [
      { item: 'draconicevolution:chaos_shard' },
      { item: 'draconicevolution:chaotic_core' },
      { tag: 'forge:ingots/draconium_awakened' },
      { item: 'thaumic_tinkerer:ichorium' },
      { item: 'botania:life_essence' },
      { item: 'powah:crystal_nitro' },
      { item: 'witchery:soul_of_the_world' },
      { item: 'cataclysm:ignitium_ingot' }
    ],
    result: {
      item: 'kubejs:arcana_heart'
    },
    tier: 'CHAOTIC',
    total_energy: 150000000
  }).id('epochs_of_arcana:epoch_6/arcana_heart')
})
