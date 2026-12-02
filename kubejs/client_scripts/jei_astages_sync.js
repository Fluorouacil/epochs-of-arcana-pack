// Синхронизация JEI с AStages 2.5.3 при входе игрока на клиент
// В AStages 2.5.3 JeiItemStagesPlugin.onRuntimeAvailable() не вызывает tryPostponedBuild(),
// из-за чего кэш скрытия предметов/рецептов в JEI остаётся пустым при старте игры.
// Этот скрипт вызывает onReloadFinished() один раз после полной инициализации JEI и синхронизации стадий.

const JeiInternal = Java.loadClass('mezz.jei.common.Internal')
const JeiItemStagesPlugin = Java.loadClass('com.alessandro.astages.infrastructure.integration.jei.JeiItemStagesPlugin')
const JeiRecipeStagesPlugin = Java.loadClass('com.alessandro.astages.infrastructure.integration.jei.JeiRecipeStagesPlugin')

let loggedIn = false
let synced = false
let runtimeReadyTicks = 0

ClientEvents.loggedIn(event => {
  loggedIn = true
  synced = false
  runtimeReadyTicks = 0
})

ClientEvents.loggedOut(event => {
  loggedIn = false
  synced = false
  runtimeReadyTicks = 0
})

ClientEvents.tick(event => {
  if (!loggedIn || synced) return

  if (JeiInternal.getOptionalJeiRuntime().isPresent()) {
    runtimeReadyTicks++
    if (runtimeReadyTicks >= 40) {
      try {
        JeiItemStagesPlugin.onReloadFinished()
        JeiRecipeStagesPlugin.onReloadFinished()
        synced = true
      } catch (e) {
        console.warn('[Epochs JEI Sync] ' + e)
        synced = true
      }
    }
  }
})
