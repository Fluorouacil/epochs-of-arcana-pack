# Epochs of Arcana — Автообновление

Репозиторий обновлений для сборки **Epochs of Arcana** (Minecraft `1.20.1`, Forge `47.4.28`).

## Ссылка на манифесты
- `pack-manifest.json` (основной быстрый синхронизатор `sync-pack.ps1`, не требует Java):
```text
https://raw.githubusercontent.com/Fluorouacil/epochs-of-arcana-pack/main/pack-manifest.json
```
- `pack.toml` (совместимость с packwiz):
```text
https://raw.githubusercontent.com/Fluorouacil/epochs-of-arcana-pack/main/pack.toml
```

## Быстрая настройка клиента (FreesmLauncher / Prism Launcher)
1. Скачай `setup-auto-update.ps1` и `setup-auto-update.bat`.
2. Закинь их в папку сборки в лаунчере (рядом с `instance.cfg` или внутрь `.minecraft` / `minecraft`).
3. **Закрой лаунчер** и запусти `setup-auto-update.bat` (или ПКМ по `setup-auto-update.ps1` → *Выполнить с помощью PowerShell*).
4. Запусти лаунчер и жми **Играть** — теперь при каждом запуске игры `sync-pack.ps1` автоматически подтягивает актуальные `mods/`, `config/`, `defaultconfigs/`, `kubejs/` (включая русский перевод Таумономикона) и `shaderpacks/`.
5. В любой момент можно также повторно запустить `setup-auto-update.bat`, чтобы принудительно обновить все файлы вручную.

Личные файлы (`options.txt`, точки на карте `xaero/`, скриншоты, сохранения `saves/`, собственные настройки) не затрагиваются.

## Обновление сервера (без вайпа)
Останови сервер, закинь `update-server.sh` (Linux) или `update-server.ps1` (Windows) в корень сервера (рядом с `mods/` и `world/`) и запусти:
- Linux: `chmod +x update-server.sh && ./update-server.sh`
- Windows: `powershell -ExecutionPolicy Bypass -File update-server.ps1`
