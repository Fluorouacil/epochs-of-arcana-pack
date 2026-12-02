// Исправления совместимости и баланса для "Хроник Забытой Арканы"
// 1. Очистка предметов от метки Witchery WITCPriIncUsr (вызывающей несовместимость стаков после Corpse)
//    и удаление пустых NBT-тегов {}.
// 2. Блокировка заражения ликантропией (и раннего вампиризма) Witchery до открытия Эпохи 3 (epoch_3),
//    плюс автоисцеление игроков, уже заражённых до патча.

const WitcheryExtendedPlayer = Java.loadClass('com.emoniph.witchery.common.ExtendedPlayer')
const WitcheryWolfman = Java.loadClass('com.emoniph.witchery.entity.WolfmanEntity')

function cleanStackTag(stack) {
  if (!stack || stack.isEmpty() || !stack.hasTag()) return
  const tag = stack.getTag()
  if (!tag) return

  if (tag.contains('WITCPriIncUsr')) {
    tag.remove('WITCPriIncUsr')
  }
  if (tag.isEmpty()) {
    stack.setTag(null)
  }
}

function cleanPlayerInventory(player) {
  if (!player) return
  const inv = player.inventory
  const size = inv.getContainerSize()
  for (let i = 0; i < size; i++) {
    cleanStackTag(inv.getItem(i))
  }
}

function cureEarlyWitchery(player) {
  if (!player || AStages.playerHasStage(player, 'epoch_3')) return
  if (WitcheryExtendedPlayer.getWerewolfLevel(player) > 0) {
    WitcheryExtendedPlayer.setWerewolfLevel(player, 0)
  }
  if (WitcheryExtendedPlayer.getVampireLevel(player) > 0) {
    WitcheryExtendedPlayer.setVampireLevel(player, 0)
  }
}

function revertWolfman(entity) {
  if (!entity || !entity.isAlive()) return
  if (entity instanceof WitcheryWolfman) {
    if (entity.hasFormerVillager()) {
      WitcheryWolfman.convertToCuredVillager(
        entity,
        entity.getFormerData(),
        entity.getFormerXp(),
        entity.getFormerOffers()
      )
    } else {
      entity.discard()
    }
  }
}

PlayerEvents.loggedIn(event => {
  const player = event.player
  if (player.level.isClientSide()) return
  cleanPlayerInventory(player)
  cureEarlyWitchery(player)
})

PlayerEvents.inventoryChanged(event => {
  if (event.player.level.isClientSide()) return
  cleanStackTag(event.item)
})

PlayerEvents.inventoryOpened(event => {
  if (event.player.level.isClientSide()) return
  const menu = event.inventoryContainer
  if (!menu) return
  for (const slot of menu.slots) {
    cleanStackTag(slot.getItem())
  }
})

PlayerEvents.tick(event => {
  const player = event.player
  if (player.level.isClientSide() || player.age % 20 !== 0) return
  cureEarlyWitchery(player)
})

EntityEvents.spawned('witchery:wolfman', event => {
  const level = event.level
  if (level.isClientSide()) return
  const wolfman = event.entity
  const nearby = []
  for (const p of level.players) {
    const dx = p.x - wolfman.x
    const dy = p.y - wolfman.y
    const dz = p.z - wolfman.z
    if (dx * dx + dy * dy + dz * dz <= 160 * 160) {
      nearby.push(p)
    }
  }
  if (nearby.length > 0 && nearby.every(p => !AStages.playerHasStage(p, 'epoch_3'))) {
    event.server.scheduleInTicks(1, () => revertWolfman(wolfman))
  }
})

EntityEvents.hurt('minecraft:player', event => {
  if (event.level.isClientSide()) return
  const player = event.entity
  if (AStages.playerHasStage(player, 'epoch_3')) return

  const direct = event.source.getDirectEntity()
  const actual = event.source.getEntity()
  const attacker = (direct instanceof WitcheryWolfman) ? direct : ((actual instanceof WitcheryWolfman) ? actual : null)
  if (!attacker) return

  event.server.scheduleInTicks(1, () => {
    cureEarlyWitchery(player)
    revertWolfman(attacker)
  })
})
