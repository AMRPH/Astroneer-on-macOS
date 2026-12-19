# Astroneer on macOS

[English](#quick-start) · [Русский](#astroneer-для-macos) · [Download the builder](https://github.com/AMRPH/Astroneer-on-macOS/releases/latest/download/Astroneer-on-macOS.zip)

Build an unofficial macOS app for your Windows copy of [ASTRONEER](https://store.steampowered.com/app/361420/ASTRONEER/). You'll need an Apple Silicon Mac, macOS 15 or later, Rosetta 2 and a Steam account that owns the game. The download contains the builder and documentation. Steam installs the game and handles DLC licenses.

## Quick start

1. Download and unzip [Astroneer-on-macOS.zip](https://github.com/AMRPH/Astroneer-on-macOS/releases/latest/download/Astroneer-on-macOS.zip). Open Terminal in the extracted folder. The CLI is locally signed and has no Apple notarization. You can also build from source with Swift 6 using `swift build -c release` and run `.build/release/astroneer-macos steam`.
2. Run the following commands. The first checks your Mac. The second downloads the pinned runtime and builds the app and DMG locally.

   ```sh
   ./astroneer-macos doctor
   ./astroneer-macos steam
   ```

3. Open `~/Desktop/Astroneer macOS/`, move `Astroneer.app` to Applications and launch it. The two setup prompts are in Russian. Click **OK** to install Steam and then **OK** to open the game installation page. Sign in only inside the bundled Windows Steam client. Install ASTRONEER and check **Properties → DLC** in Steam.
4. Open `Astroneer.app` again to play the main game. The first launch may take a little longer while Steam installs DirectX. After quitting, let Steam Cloud finish. The wrapper will ask its own Steam client to exit.

**Back up before replacing the app.** The app contains your Steam session and saves. Never share a used copy. In Finder, choose **Show Package Contents** and copy this directory somewhere safe before upgrading.

```text
Contents/SharedSupport/prefix/drive_c/users/crossover/AppData/Local/Astro/Saved/
```

## Tested setup

On a MacBook Pro with an M3 Pro and 18 GB of memory, the player reported smooth gameplay at 60 FPS with no audible fan noise. Performance can vary with the size of your save and your settings. DLC was enabled in Steam. Individual expansions and cosmetic packs still need in-game testing.

The wrapper uses Wine 11.19 with MSync, DXMT for the game's Direct3D 11 rendering and DXVK for Steam. It defaults to a 60 FPS cap. With one display connected, the wrapper enables Wine's fullscreen display capture for the game to address the macOS arrow appearing at screen edges. Use the game's own fullscreen setting. To turn capture off for one launch, quit the game and its Steam client, then run

```sh
ASTRONEER_CAPTURE=0 /Applications/Astroneer.app/Contents/MacOS/launcher
```

Based on [Quasimorph for macOS](https://github.com/kvyb/Quasimorph-for-macOS). See [third-party notices](THIRD_PARTY_NOTICES.md) and [the dependency checksums](Dependencies.lock.json).

## Astroneer для macOS

Сборщик создаёт `Astroneer.app` и установочный образ DMG для Mac с Apple Silicon, macOS 15 или новее и Rosetta 2. Windows-версия [ASTRONEER](https://store.steampowered.com/app/361420/ASTRONEER/) работает через Wine и DXMT (Direct3D 11 → Metal). Для первой установки через Steam нужен интернет.

## Установка из готового DMG

1. Откройте `Astroneer-Steam-macOS.dmg` и перетащите `Astroneer.app` в «Программы».
2. Запустите приложение из «Программ». Оно скачает официальный Windows-клиент Steam, проверит SHA-256 и установит его внутри приложения. Пароль и Steam Guard вводите только в Steam.
3. Войдите в аккаунт с игрой, установите ASTRONEER и дождитесь завершения загрузки. Если окно установки не открылось автоматически, выберите игру в библиотеке этого клиента.
4. В **Библиотека → ASTRONEER → Свойства → DLC** проверьте, что включены все купленные дополнения. Если Steam предлагает варианты запуска, выберите основную ASTRONEER. [Early Access 2017](https://blog.astroneer.space/p/astroneer-anniversary-update-update-notes/) — отдельная историческая версия.
5. После установки снова откройте `Astroneer.app`. При сборке на Mac с основным русским языком приложение передаёт Steam параметр `-language russian`, а игре `-culture=ru`. При запуске кнопкой «Играть» в Steam клиент сам выбирает параметры.

После выхода из игры приложение ждёт, пока встроенный Steam перестанет отслеживать ASTRONEER, и запрашивает штатное завершение этого клиента. Обычно пауза занимает 6 секунд. Если Steam Cloud сообщил о выгрузке сохранений, оболочка ждёт её окончания до 90 секунд. Быстрый перезапуск или другая запущенная игра отменяют закрытие. Системный Steam и другие приложения Wine работают независимо.

## Как работает оболочка

Windows-версия игры запускается через Rosetta и Wine 11.19 с синхронизацией MSync. DXMT переводит Direct3D 11 в Metal. Встроенный Steam и его WebHelper используют DXVK и MoltenVK для отображения интерфейса. После установки игры оболочка копирует библиотеки DXMT в `Astro/Binaries/Win64` рядом с исполняемым файлом игры. Если там уже есть другие версии этих библиотек, оболочка оставит их без изменений. Разрешение, качество графики и частоту кадров можно выбрать в игре.

По умолчанию [DXMT ограничивает частоту до 60 FPS через Metal](https://github.com/3Shain/dxmt/blob/v0.80/dxmt.conf). Это верхняя граница, фактическая частота зависит от нагрузки. Чтобы открыть игру без ограничения со стороны оболочки, закройте игру и встроенный Steam, затем запустите приложение из Терминала.

```sh
DXMT_CONFIG='d3d11.preferredMaxFrameRate=0;' /Applications/Astroneer.app/Contents/MacOS/launcher
```

## Курсор на краях экрана

При запуске с одним дисплеем оболочка включает [полноэкранный режим захвата дисплея Wine](https://github.com/dappermint/winecx/blob/9f3f644/dlls/winemac.drv/cocoa_app.m#L818-L845) только для `Astro-Win64-Shipping.exe`. Это должно предотвратить появление системного курсора macOS поверх игры у краёв экрана. Выберите полноэкранный режим в самой игре. Зелёная кнопка окна macOS переводит окно в другой режим.

При нескольких дисплеях захват отключается, поскольку Wine может затемнить остальные экраны. При изменении числа мониторов перезапустите приложение. Если возникли проблемы с переключением окон или изображением, закройте игру и запустите её без захвата дисплея.

```sh
ASTRONEER_CAPTURE=0 /Applications/Astroneer.app/Contents/MacOS/launcher
```

## Дополнения

Игра и лицензии в образ не входят. Приложение запускает игру через Steam с App ID `361420`. [Установкой и проверкой DLC управляет Steam](https://help.steampowered.com/ru/faqs/view/6948-51E6-E624-8A84). Пересобирать приложение при покупке дополнений не требуется.

| Категория | [Каталог Steam](https://store.steampowered.com/dlc/361420/ASTRONEER/) |
|---|---|
| Игровые расширения | [Glitchwalkers](https://store.steampowered.com/app/3042220/), [Megatech](https://store.steampowered.com/app/3884830/) |
| Косметические наборы Deluxe | [Glitchwalkers](https://store.steampowered.com/app/3315070/), [Megatech](https://store.steampowered.com/app/4144820/) |
| Другие наборы | [Evolution](https://store.steampowered.com/app/2876620/), [Suit](https://store.steampowered.com/app/2567000/), [Athleisure](https://store.steampowered.com/app/2567010/), [Essential](https://store.steampowered.com/app/2566990/) |

Часть содержимого [Glitchwalkers](https://blog.astroneer.space/p/glitchwalkers-aeoluz-unlocked-update/) и [Megatech](https://blog.astroneer.space/p/unlocking-megatech/) открывается по мере прохождения. Купленный [саундтрек](https://store.steampowered.com/app/571010/) скачивается [отдельно в библиотеке Steam](https://help.steampowered.com/ru/faqs/view/4DBA-E6A9-1115-7852).

## Сборка приложения

Если у вас уже есть DMG, этот шаг можно пропустить. Распакуйте `Astroneer-on-macOS.zip` и в Терминале перейдите в каталог с утилитой.

```sh
cd ~/Downloads/Astroneer-on-macOS
./astroneer-macos doctor
./astroneer-macos steam
```

Для локальной Windows-копии выберите папку игры, `Astro.exe`, `Astro-Win64-Shipping.exe` или архив RAR, 7Z, ZIP.

```sh
./astroneer-macos build
# Или укажите путь сразу
./astroneer-macos build "/путь/к/ASTRONEER/Astro.exe"
```

Сборщик копирует всю папку игры, включая дополнительные пакеты. Нужны `Astro.exe`, `Astro/Binaries/Win64/Astro-Win64-Shipping.exe` и файлы `.pak` в `Astro/Content/Paks`. Если нужна проверка лицензий Steam, используйте режим `steam`. Установщики Windows и версия Microsoft Store не поддерживаются.

По умолчанию результат сохраняется в `~/Desktop/Astroneer macOS/`. В папке будут приложение, DMG и `BUILD-REPORT.txt`. Параметры сборки доступны через `./astroneer-macos --help`.

## Сохранения

Как и в исходном проекте, Wine записывает данные внутрь приложения. Локальная подпись (ad hoc) проверяется при сборке. После первого запуска файлы изменятся, поэтому повторная строгая проверка подписи покажет изменения.

Перед заменой приложения или запуском с `--force` закройте игру и Steam. Через «Показать содержимое пакета» скопируйте папку `Saved` в безопасное место.

```text
Astroneer.app/Contents/SharedSupport/prefix/drive_c/users/crossover/AppData/Local/Astro/Saved/
```

Миры хранятся в `SaveGames` внутри этой папки. При переносе восстановите резервную копию в том же месте в новом приложении. После входа в Steam в приложении могут храниться данные аккаунта. Не передавайте его другим людям.

## Из исходников

Требуется Swift 6. В корне проекта выполните

```sh
swift build -c release
.build/release/astroneer-macos steam
```

Для тестов с Xcode используйте `swift test`. Если установлены только Command Line Tools и Swift не находит Testing.framework, укажите путь к библиотекам.

```sh
dev="$(xcode-select -p)/Library/Developer"
swift test --disable-xctest -Xswiftc -F -Xswiftc "$dev/Frameworks" \
  -Xlinker -rpath -Xlinker "$dev/Frameworks" -Xlinker -rpath -Xlinker "$dev/usr/lib"
```

Проект основан на [Quasimorph for macOS](https://github.com/kvyb/Quasimorph-for-macOS). Это неофициальная оболочка. Иконка ASTRONEER загружается с сервера Steam при сборке. Лицензия на исходники приведена в [LICENSE](LICENSE), сведения о компонентах — в [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). Версии и SHA-256 закреплены в [Dependencies.lock.json](Dependencies.lock.json).
