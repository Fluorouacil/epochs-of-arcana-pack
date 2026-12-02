// Эпоха 0 -> 1: Эпоха Корней -> Эпоха Аспектов и Крови
// Таумономикон и стартовый жезл требуют ресурсы Botania (манасталь, жизнедерево, лепестки).

ServerEvents.recipes(event => {
  // Кастомный крафт Таумономикона как ключ к 1-й эпохе
  event.shaped('thaumcraft:thaumonomicon', [
    'PMP',
    'LBM',
    'PLP'
  ], {
    B: 'minecraft:book',
    M: 'botania:manasteel_ingot',
    L: 'botania:livingwood_log',
    P: '#botania:petals'
  }).id('epochs_of_arcana:epoch_0/thaumonomicon')

  // Переписываем стартовый жезл Thaumcraft через пруток жизнедерева и манасталь
  event.remove({ id: 'thaumcraft:casting_wand' })
  event.shaped('thaumcraft:casting_wand', [
    ' CM',
    ' L ',
    'C  '
  ], {
    C: 'thaumcraft:wand_cap_iron',
    L: 'botania:livingwood_twig',
    M: 'botania:manasteel_ingot'
  }).id('epochs_of_arcana:epoch_0/casting_wand')
})
