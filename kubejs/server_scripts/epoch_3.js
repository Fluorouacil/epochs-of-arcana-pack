// Эпоха 3 -> 4: Эпоха Магии Ведьмовства -> Эпоха Забытых Тайн и Погибели
// Печать Забытых Тайн объединяет Печать Шабаша, ритуалы Witchery, Сердце демона и таум-алхимию.

ServerEvents.recipes(event => {
  event.shaped('kubejs:eldritch_sigil', [
    'ADA',
    'ITI',
    'MVM'
  ], {
    A: 'witchery:attuned_stone_charged',
    D: 'witchery:demon_heart',
    I: 'witchery:drop_of_luck',
    T: 'kubejs:coven_sigil',
    M: 'witchery:mutandis_extremis',
    V: 'witchery:tormented_twine'
  }).id('epochs_of_arcana:epoch_3/eldritch_sigil')
})
