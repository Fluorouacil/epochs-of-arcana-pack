// Однократное применение сбалансированной раскладки клавиш сборки Epochs of Arcana.
// Применяется 1 раз на клиент (пока нет маркера local/epochs_keybinds_preset.json с текущей версией),
// чтобы не перезаписывать последующие ручные настройки игрока.

const InputConstants = Java.loadClass('com.mojang.blaze3d.platform.InputConstants')
const KeyMapping = Java.loadClass('net.minecraft.client.KeyMapping')
const KeyModifier = Java.loadClass('net.minecraftforge.client.settings.KeyModifier')
const FMLPaths = Java.loadClass('net.minecraftforge.fml.loading.FMLPaths')
const Files = Java.loadClass('java.nio.file.Files')

const PRESET_VERSION = 1

const KEYBIND_PRESET = {
  // Отключение бесполезных / мешающих клавиш
  'key.saveToolbarActivator': 'key.keyboard.unknown',
  'key.loadToolbarActivator': 'key.keyboard.unknown',
  'key.socialInteractions': 'key.keyboard.unknown',
  'iris.keybind.reload': 'key.keyboard.unknown',
  'gui.xaero_open_settings': 'key.keyboard.unknown',
  'gui.xaero_minimap_settings': 'key.keyboard.unknown',
  'key.ftbchunks.minimap.zoomIn': 'key.keyboard.unknown',
  'key.ftbchunks.minimap.zoomOut': 'key.keyboard.unknown',
  'key.jade.narrate': 'key.keyboard.unknown',

  // Квесты, Ultimine, Карты и Вейпоинты
  'key.ftbquests.quests': 'key.keyboard.grave.accent',
  'key.ftbultimine': 'key.mouse.5',
  'key.ftbchunks.map': 'key.keyboard.keypad.7',
  'gui.xaero_open_map': 'key.keyboard.m',
  'gui.xaero_enlarge_map': 'key.keyboard.z',
  'gui.xaero_waypoints_key': 'key.keyboard.j',
  'gui.xaero_zoom_in': 'key.keyboard.equal',
  'gui.xaero_zoom_out': 'key.keyboard.minus',
  'gui.xaero_new_waypoint': 'key.keyboard.keypad.8',
  'gui.xaero_instant_waypoint': 'key.keyboard.keypad.add',

  // Рюкзаки и хранилища
  'key.sophisticatedbackpacks.open_backpack': 'key.keyboard.b',
  'key.sophisticatedbackpacks.inventory_interaction': 'key.keyboard.semicolon',
  'key.sophisticatedbackpacks.toggle_upgrade_1': 'key.keyboard.z:ALT',
  'key.sophisticatedbackpacks.toggle_upgrade_2': 'key.keyboard.x:ALT',
  'key.sophisticatedcore.transfer_to_storage': 'key.keyboard.left.bracket',
  'key.sophisticatedcore.transfer_to_inventory': 'key.keyboard.right.bracket',
  'key.toms_storage.open_terminal': 'key.keyboard.n',

  // Curios и справочники
  'key.curios.open.desc': 'key.keyboard.i',
  'key.guideme.guide': 'key.keyboard.g',

  // Магия (Thaumcraft, Automagy, Botania)
  'key.thaumcraft.change_focus': 'key.keyboard.v',
  'key.thaumcraft.change_area': 'key.keyboard.y',
  'key.thaumcraft.hover': 'key.keyboard.h',
  'key.automagy.craft': 'key.keyboard.period',
  'key.botania_corporea_request': 'key.keyboard.k',

  // Экипировка и способности (Draconic Evolution, Cataclysm, Supplementaries)
  'key.draconicevolution.tool_config': 'key.keyboard.c',
  'key.draconicevolution.tool_modules': 'key.keyboard.c:SHIFT',
  'key.draconicevolution.place_item': 'key.keyboard.p',
  'key.cataclysm.ability': 'key.keyboard.x',
  'key.cataclysm.helmet_ability': 'key.keyboard.f6',
  'key.cataclysm.chestplate_ability': 'key.keyboard.f7',
  'key.cataclysm.boots_ability': 'key.keyboard.f8',
  'supplementaries.keybind.quiver': 'key.keyboard.comma',

  // Прочее (Corpse, Shaders)
  'key.corpse.death_history': 'key.keyboard.o',
  'iris.keybind.shaderPackSelection': 'key.keyboard.f9',
  'iris.keybind.toggleShaders': 'key.keyboard.f10'
}

let appliedInSession = false

function parseKeySpec(spec) {
  let idx = spec.indexOf(':')
  if (idx === -1) {
    return {
      key: InputConstants.getKey(spec),
      modifier: KeyModifier.NONE
    }
  }
  let keyName = spec.substring(0, idx)
  let modName = spec.substring(idx + 1)
  return {
    key: InputConstants.getKey(keyName),
    modifier: KeyModifier.valueFromString(modName)
  }
}

function applyKeybindPresetOnce() {
  if (appliedInSession) return
  try {
    let markerPath = FMLPaths.GAMEDIR.get().resolve('local').resolve('epochs_keybinds_preset.json')
    if (Files.exists(markerPath)) {
      let existing = JsonIO.read(markerPath)
      if (existing && Number(existing.version) >= PRESET_VERSION) {
        appliedInSession = true
        return
      }
    }

    if (!Client || !Client.options || !Client.options.keyMappings) {
      return
    }

    let mappings = Client.options.keyMappings
    let updated = 0
    for (let i = 0; i < mappings.length; i++) {
      let km = mappings[i]
      let spec = KEYBIND_PRESET[km.getName()]
      if (!spec) continue
      let parsed = parseKeySpec(spec)
      km.setKeyModifierAndCode(parsed.modifier, parsed.key)
      updated++
    }

    KeyMapping.resetMapping()
    Client.options.save()

    Files.createDirectories(markerPath.getParent())
    JsonIO.write(markerPath, JsonIO.of({ version: PRESET_VERSION }))
    appliedInSession = true
    console.info('[Epochs Keybinds] Applied preset v' + PRESET_VERSION + ' (' + updated + ' keys updated)')
  } catch (e) {
    console.warn('[Epochs Keybinds] ' + e)
  }
}

applyKeybindPresetOnce()

ClientEvents.loggedIn(event => {
  applyKeybindPresetOnce()
})
