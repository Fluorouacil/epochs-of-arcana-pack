// Эпоха 2 -> 3: Эпоха Сумерек -> Эпоха Магии Ведьмовства
// Печать Шабаша создаётся из трофеев боссов Twilight Forest, таум-слитков и руны маны Botania.

ServerEvents.recipes(event => {
  event.shaped('kubejs:coven_sigil', [
    'NFN',
    'ITI',
    'ACA'
  ], {
    N: 'twilightforest:naga_scale',
    F: 'twilightforest:fiery_ingot',
    I: 'botania:rune_mana',
    T: 'thaumcraft:thaumium_ingot',
    A: 'twilightforest:arctic_fur',
    C: 'twilightforest:carminite'
  }).id('epochs_of_arcana:epoch_2/coven_sigil')
})
