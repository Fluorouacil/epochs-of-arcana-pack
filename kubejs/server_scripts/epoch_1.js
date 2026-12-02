// Эпоха 1 -> 2: Эпоха Аспектов и Тауматургии -> Эпоха Сумерек
// Катализатор Сумерек объединяет Thaumcraft, Botania и ранних боссов (Meet Your Fight),
// заменяя ванильный алмаз для активации портала Twilight Forest.

ServerEvents.tags('item', event => {
  event.removeAll('twilightforest:portal/activator')
  event.add('twilightforest:portal/activator', 'kubejs:twilight_catalyst')
})

ServerEvents.recipes(event => {
  event.shaped('kubejs:twilight_catalyst', [
    'TMT',
    'SRS',
    'TBT'
  ], {
    T: 'thaumcraft:thaumium_ingot',
    M: 'botania:manasteel_ingot',
    R: 'meetyourfight:phantoplasm',
    S: 'thaumcraft:salis_mundus',
    B: 'meetyourfight:mossy_tooth'
  }).id('epochs_of_arcana:epoch_1/twilight_catalyst')
})
