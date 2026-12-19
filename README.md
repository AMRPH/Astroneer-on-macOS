# Astroneer on macOS

Play your Steam copy of ASTRONEER on an Apple Silicon Mac with macOS 15+ and Rosetta 2. This unofficial wrapper uses Wine and DXMT.

On my M3 Pro MacBook Pro with 18 GB of RAM, the game ran smoothly at 60 FPS. I couldn't hear the fans. I had DLC enabled but didn't test it.

## Install

1. Unzip the [builder](https://github.com/AMRPH/Astroneer-on-macOS/releases/latest/download/Astroneer-on-macOS.zip) and open Terminal in the extracted folder.
2. Run `./astroneer-macos steam`. The app and DMG appear in `~/Desktop/Astroneer macOS/`.
3. Move `Astroneer.app` to Applications and open it. Click OK on the Russian setup prompts. Sign in through Steam, install ASTRONEER and reopen the app.

To build from source, run `swift build -c release` with Swift 6, then `.build/release/astroneer-macos steam`. For an existing Windows copy, use `./astroneer-macos build`.

**Back up the folder below before upgrading.** Keep the installed app private. It contains your Steam session and saves.

## Установка

Нужны Mac с Apple Silicon, macOS 15 или новее, Rosetta 2 и игра в Steam.

1. Распакуйте [сборщик](https://github.com/AMRPH/Astroneer-on-macOS/releases/latest/download/Astroneer-on-macOS.zip). Откройте Терминал в папке с утилитой.
2. Выполните `./astroneer-macos steam`. Приложение и DMG появятся в папке `Astroneer macOS` на рабочем столе.
3. Перенесите `Astroneer.app` в «Программы» и откройте его. Войдите в Steam, установите ASTRONEER и снова откройте приложение.

Для готовой Windows-копии используйте `./astroneer-macos build`. Перед обновлением сохраните копию папки ниже. Не передавайте установленное приложение другим людям, оно содержит данные входа в Steam.

```text
Astroneer.app/Contents/SharedSupport/prefix/drive_c/users/crossover/AppData/Local/Astro/Saved/
```

Based on [Quasimorph for macOS](https://github.com/kvyb/Quasimorph-for-macOS) · [License](LICENSE) · [Third-party notices](THIRD_PARTY_NOTICES.md)
