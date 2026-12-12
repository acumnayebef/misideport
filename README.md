# iOS 15+ Port Pipeline (Windows -> GitHub Actions -> lcsign)

Стартовый шаблон для сборки **неподписанных** `arm64` `.ipa` под **iOS 15.0+** (включая jailbreak-устройства) с компьютера на Windows через облачные раннеры `macos-15` и дальнейшей подписи личным сертификатом через **lcsign**.

## Что внутри

1. **Тестовый конвейер (`.github/workflows/build-smoke-ipa.yml`)**
   Собирает диагностическое приложение `PortSmokeTest` (Objective-C + Metal + проверка лимита RAM и `Documents`), упаковывает его скриптом `scripts/package-unsigned-ipa.sh` в неподписанный `.ipa` (`PortSmokeTest-iOS15-unsigned.ipa`) без `_CodeSignature` и `embedded.mobileprovision`.

2. **Конвейер для Unity-экспортов (`.github/workflows/build-unity-ios.yml`)**
   Запускается вручную (`workflow_dispatch`) для собранного на Windows Xcode-проекта Unity (по умолчанию в папке `unity-xcode-export`): восстанавливает права `+x` у `.sh`/`usymtool`, при наличии `Podfile` прогоняет `pod install --repo-update`, собирает `arm64` под iOS 15.0+ без подписи и отдаёт `.ipa` в Artifacts.

## Быстрый старт: проверка цепочки до iPhone

### 1. Создай репозиторий на GitHub и отправь туда код

Создай пустой репозиторий на GitHub (например, `ios-port-pipeline`) и выполни из этой папки:

```powershell
git remote add origin https://github.com/<ТВОЙ_ЛОГИН>/ios-port-pipeline.git
git push -u origin main
```

### 2. Скачай `.ipa` и проверь на устройстве

1. После пуша на GitHub автоматически запустится workflow **Build Smoke Test IPA (iOS 15+)** (вкладка **Actions**).
2. Дождись зелёного статуса и скачай артефакт **`PortSmokeTest-iOS15-unsigned`** (внутри лежит `PortSmokeTest-iOS15-unsigned.ipa`).
3. Подпиши `.ipa` своим сертификатом через **lcsign** и установи на iPhone (iOS 15+).
4. Открой приложение **Port Smoke Test** и нажми **Copy Diagnostics** — отчёт скопируется в буфер обмена (модель устройства, версия iOS, доступный бюджет памяти `os_proc_available_memory`, Metal GPU и результат теста записи в `Documents`).

## Примечание про лимиты GitHub Actions

- Для **публичного** репозитория с этим чистым шаблоном минуты на `macos-15` **бесплатные** — идеально для отладки самого пайплайна.
- Если позже будешь загружать в репозиторий закрытые ассеты или экспорты игр, обязательно используй **приватный** репозиторий: у приватных репозиториев 1 минута работы на macOS расходует **10 минут** из бесплатной месячной квоты (2000 минут на тарифе Free, т.е. ~200 минут macOS в месяц).
