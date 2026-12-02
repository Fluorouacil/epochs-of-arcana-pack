// Синхронизация JEI с AStages 2.5.3 при входе игрока, перезагрузке ресурсов (F3 + T) и смене стадий
// В AStages 2.5.3 JeiItemStagesPlugin.onRuntimeAvailable() не вызывает tryPostponedBuild(),
// из-за чего кэш скрытия предметов/рецептов в JEI остаётся пустым при старте игры или F3 + T,
// а отложенные пакеты стадий после входа могут не обновить скрытые рецепты модов в JEI.

const JeiInternal = Java.loadClass('mezz.jei.common.Internal')
const JeiItemStagesPlugin = Java.loadClass('com.alessandro.astages.infrastructure.integration.jei.JeiItemStagesPlugin')
const JeiRecipeStagesPlugin = Java.loadClass('com.alessandro.astages.infrastructure.integration.jei.JeiRecipeStagesPlugin')
const ClientPlayerStage = Java.loadClass('com.alessandro.astages.infrastructure.capability.ClientPlayerStage')
const ClientServerStage = Java.loadClass('com.alessandro.astages.infrastructure.capability.ClientServerStage')
const AOperation = Java.loadClass('com.alessandro.astages.api.constant.AOperation')
const HashSet = Java.loadClass('java.util.HashSet')

let loggedIn = false
let synced = false
let runtimeReadyTicks = 0
let tickCounter = 0
let lastRuntime = null
let lastStageList = []
let lastStagesKey = ''

function getCurrentStageList() {
  const seen = {}
  const list = []
  const sets = [ClientPlayerStage.getClientStages(), ClientServerStage.getServerStages()]
  for (let i = 0; i < sets.length; i++) {
    const s = sets[i]
    if (!s) continue
    const arr = s.toArray()
    for (let j = 0; j < arr.length; j++) {
      const name = String(arr[j])
      if (!seen[name]) {
        seen[name] = true
        list.push(name)
      }
    }
  }
  list.sort()
  return list
}

function resetSyncState() {
  synced = false
  runtimeReadyTicks = 0
  tickCounter = 0
  lastRuntime = null
  lastStageList = []
  lastStagesKey = ''
}

ClientEvents.loggedIn(event => {
  loggedIn = true
  resetSyncState()
})

ClientEvents.loggedOut(event => {
  loggedIn = false
  resetSyncState()
})

ClientEvents.tick(event => {
  if (!loggedIn) return

  const optRuntime = JeiInternal.getOptionalJeiRuntime()
  if (!optRuntime.isPresent()) {
    lastRuntime = null
    synced = false
    runtimeReadyTicks = 0
    return
  }

  const runtime = optRuntime.get()
  if (runtime !== lastRuntime) {
    lastRuntime = runtime
    synced = false
    runtimeReadyTicks = 0
    lastStageList = []
    lastStagesKey = ''
  }

  if (!synced) {
    runtimeReadyTicks++
    if (runtimeReadyTicks >= 40) {
      try {
        JeiItemStagesPlugin.onReloadFinished()
        JeiRecipeStagesPlugin.onReloadFinished()
        lastStageList = getCurrentStageList()
        lastStagesKey = lastStageList.join(',')
      } catch (e) {
        console.warn('[Epochs JEI Sync] ' + e)
      }
      synced = true
    }
    return
  }

  tickCounter++
  if (tickCounter % 20 !== 0) return

  try {
    const curList = getCurrentStageList()
    const curKey = curList.join(',')
    if (curKey !== lastStagesKey) {
      const changedSet = new HashSet()
      for (let i = 0; i < lastStageList.length; i++) changedSet.add(lastStageList[i])
      for (let i = 0; i < curList.length; i++) changedSet.add(curList[i])
      JeiItemStagesPlugin.onStagesChanged(AOperation.ADD, changedSet)
      JeiRecipeStagesPlugin.onReloadFinished()
      lastStageList = curList
      lastStagesKey = curKey
    }
  } catch (e) {
    console.warn('[Epochs JEI Sync] ' + e)
  }
})
