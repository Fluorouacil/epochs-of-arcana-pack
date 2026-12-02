// Эпоха 4 -> 5: Эпоха Забытых Тайн и Погибели -> Эпоха Ихора
// Первородное Ядро создаётся на Матрице инфузии Thaumcraft 4C из духа Гайи, элементия,
// пустотного металла, Печати Забытых Тайн, Очищенного зла и трофеев Bosses of Mass Destruction.

ServerEvents.recipes(event => {
  event.custom({
    type: 'thaumcraft:infusion',
    research: 'INFUSION',
    instability: 9,
    aspects: {
      auram: 32,
      praecantatio: 48,
      alienis: 32,
      victus: 24,
      ordo: 24
    },
    center: {
      ingredient: {
        item: 'kubejs:eldritch_sigil'
      }
    },
    components: [
      { ingredient: { item: 'botania:life_essence' } },
      { ingredient: { item: 'botania:elementium_ingot' } },
      { ingredient: { item: 'thaumcraft:void_ingot' } },
      { ingredient: { item: 'bosses_of_mass_destruction:void_thorn' } },
      { ingredient: { item: 'bosses_of_mass_destruction:ancient_anima' } },
      { ingredient: { item: 'bosses_of_mass_destruction:blazing_eye' } },
      { ingredient: { item: 'botania:terrasteel_ingot' } },
      { ingredient: { item: 'witchery:refined_evil' } }
    ],
    result: {
      item: 'kubejs:primordial_core',
      count: 1
    }
  }).id('epochs_of_arcana:epoch_4/primordial_core')
})
