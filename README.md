# Epochs of Arcana — Автообновление (packwiz)

Репозиторий обновлений для сборки **Epochs of Arcana** (Minecraft `1.20.1`, Forge `47.4.28`).

## Ссылка на манифест
```text
https://raw.githubusercontent.com/Fluorouacil/epochs-of-arcana-pack/main/pack.toml
```

## Быстрая настройка клиента (FreesmLauncher / Prism Launcher)
1. Скачай `setup-auto-update.ps1` и `setup-auto-update.bat`.
2. Закинь их в папку сборки в лаунчере (рядом с `instance.cfg` или внутрь `.minecraft` / `minecraft`).
3. Запусти `setup-auto-update.bat` (или ПКМ по `setup-auto-update.ps1` → *Выполнить с помощью PowerShell*).
4. **Полностью перезапусти лаунчер** (если он был открыт) и нажми **Играть**.

Скрипт:
- скачает `packwiz-installer-bootstrap.jar` в папку `.minecraft`,
- удалит устаревшие моды (`bettercombat`, `player-animation-lib`, `ThaumcraftUpdater`),
- пропишет `PreLaunchCommand` в `instance.cfg`.

Личные файлы (`options.txt`, точки на карте `xaero/`, скриншоты, собственные настройки) не затрагиваются.

## Обновление сервера (без вайпа)
Останови сервер, закинь `update-server.sh` (Linux) или `update-server.ps1` (Windows) в корень сервера (рядом с `mods/` и `world/`) и запусти:
- Linux: `chmod +x update-server.sh && ./update-server.sh`
- Windows: `powershell -ExecutionPolicy Bypass -File update-server.ps1`
