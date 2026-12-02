// Эпоха 5 -> 6: Эпоха Ихора -> Эпоха Дракона и Хаоса
// 1. Ихор требует Первородное Ядро, дух Гайи, пустотный металл и огненный слиток Сумеречного леса.
// 2. Пробуждённый Ихорный нагрудник усилен компонентами Botania (слиток духа Гайи) и Обсидиановым сердцем.
// 3. Катализатор Дракона объединяет трофеи боссов Cataclysm, дыхание дракона и ихорий.

ServerEvents.recipes(event => {
  event.remove({ id: 'thaumic_tinkerer:ichor' })
  event.custom({
    type: 'thaumcraft:infusion',
    research: 'thaumic_tinkerer:ICHOR',
    instability: 8,
    aspects: {
      humanus: 32,
      lux: 32,
      spiritus: 64,
      alienis: 24
    },
    center: {
      ingredient: {
        item: 'kubejs:primordial_core'
      }
    },
    components: [
      { ingredient: { item: 'minecraft:nether_star' } },
      { ingredient: { item: 'botania:life_essence' } },
      { ingredient: { item: 'thaumcraft:void_ingot' } },
      { ingredient: { item: 'twilightforest:fiery_ingot' } },
      { ingredient: { item: 'thaumic_tinkerer:ender_shard' } },
      { ingredient: { item: 'thaumic_tinkerer:nether_shard' } }
    ],
    result: {
      item: 'thaumic_tinkerer:ichor',
      count: 8
    }
  }).id('epochs_of_arcana:epoch_5/ichor')

  event.remove({ id: 'thaumic_tinkerer:awakened_ichorcloth_chest' })
  event.custom({
    type: 'thaumcraft:infusion',
    research: 'thaumic_tinkerer:ICHORCLOTH_CHEST_GEM',
    instability: 13,
    aspects: {
      aer: 50,
      tutamen: 32,
      volatus: 32,
      ordo: 32,
      lux: 64,
      alienis: 16,
      sensus: 16
    },
    center: {
      ingredient: {
        item: 'thaumic_tinkerer:ichorcloth_chest'
      }
    },
    components: [
      { ingredient: { item: 'kubejs:primordial_core' } },
      { ingredient: { item: 'thaumic_tinkerer:ichor' } },
      { ingredient: { item: 'thaumic_tinkerer:ichor' } },
      { ingredient: { item: 'thaumcraft:focus_primal' } },
      { ingredient: { item: 'thaumcraft:thaumonomicon' } },
      { ingredient: { item: 'botania:terrasteel_ingot' } },
      { ingredient: { item: 'thaumic_tinkerer:focus_flight' } },
      { ingredient: { item: 'thaumcraft:hover_harness' } },
      { ingredient: { item: 'thaumic_tinkerer:focus_deflection' } },
      { ingredient: { item: 'botania:gaia_ingot' } },
      { ingredient: { item: 'bosses_of_mass_destruction:obsidian_heart' } },
      { ingredient: { item: 'minecraft:ghast_tear' } }
    ],
    result: {
      item: 'thaumic_tinkerer:awakened_ichorcloth_chest'
    }
  }).id('epochs_of_arcana:epoch_5/awakened_ichorcloth_chest')

  event.shaped('kubejs:draconic_catalyst', [
    'IBI',
    'CPC',
    'MVM'
  ], {
    I: 'cataclysm:ignitium_ingot',
    C: 'cataclysm:cursium_ingot',
    M: 'cataclysm:monstrous_horn',
    V: 'cataclysm:void_core',
    B: 'minecraft:dragon_breath',
    P: 'thaumic_tinkerer:ichorium'
  }).id('epochs_of_arcana:epoch_5/draconic_catalyst')
})
