# Glintwake 0.2.0 (7) для App Store

Один таргет для iOS и iPadOS 17+ и нативного macOS 14+. Оба пакета
собраны из исходников `c1d3da0` с Xcode 27.2.

- [Проверка кода и Release-сборок](https://github.com/panandafog/Glintwake/actions/runs/52935537900)
  охватывает 20 тестов игрового ядра, iOS и macOS.
- [Загрузка сборки 7](https://github.com/panandafog/Glintwake/actions/runs/52935819000)
  завершилась для обеих платформ. App Store Connect подтвердил `VALID`
  и проверку экспортного комплаенса без изменения декларации.
- [Данные для магазина](app-store-metadata.md) и [описание обновления](release-notes/0.2.0)
  подготовлены на английском и русском языках.
- [Комплект скриншотов](screenshots/README.md) содержит пять сцен на двух языках
  для iPhone, iPad, Mac и обоих экранов iPhone Duo.
- [Политика конфиденциальности](privacy-policy.md) и [поддержка](support.md)
  опубликованы в репозитории. Контакт для пользователей — panandafog@icloud.com.

## Порядок отправки

1. Сверить номер и версию в отчёте загрузки. При повторном запуске указывать
   номер уже загруженной сборки. Изменения текстов и PNG не требуют новой сборки.
2. Запустить `Prepare App Store Review` с параметрами `both`, `prepare`, `7`.
   Сверить в отчёте выбранную сборку, локализации, порядок и контрольные суммы
   PNG и статус черновиков `READY_FOR_REVIEW` на обеих платформах.
3. Для отправки проверенных черновиков запустить `Submit App Store Review`
   с ветки `master`. Подтверждение для этой версии — `SUBMIT 0.2.0 (7) both`.
   Дождаться ответа Apple по каждому черновику и версии. При частичном успехе
   повторять только для оставшейся платформы после сверки в App Store Connect.
4. После одобрения Apple выпускать версии вручную в [App Store Connect](https://appstoreconnect.apple.com/apps/6809706545/appreview).

[Описание автоматизации](../Docs/APP_STORE_RELEASE_AUTOMATION.md) содержит
инструкции по ключам, подписи, выбору сборки и восстановлению после ошибок.
Результаты будущих запусков доступны в [GitHub Actions](https://github.com/panandafog/Glintwake/actions).

## Проверки перед выпуском

- Интерфейс на iPhone Duo проверяется в симуляторе в положениях Closed и Open.
  При наличии физического устройства повторить сворачивание и раскрытие в игре,
  на победе и при исчерпании ходов. Состояние попытки должно сохраниться.
- На iPhone и iPad проверить свайпы и стрелки, смену оформления и иконки,
  звук, сохранение прогресса и поворот. На Mac проверить клавиатуру и маленькое окно.
- Сцены для съёмки доступны только в Debug. Проверка Release контролирует
  отсутствие аргументов съёмки и UI-тестов в итоговом приложении.
- В `Resources/PrivacyInfo.xcprivacy` указано использование UserDefaults по
  причине `CA92.1` для локального прогресса и настроек. Сбора данных и трекинга нет.
  Для Mac включён sandbox. В приложении задано `ITSAppUsesNonExemptEncryption = NO`.
- При изменении функций пересмотреть возрастную анкету, App Privacy, права
  на контент и экспортную декларацию. Соглашения и цена управляются в Apple.

## Справка Apple

- [Размеры скриншотов](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications)
- [Причины использования API](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api)
- [Проверка Privacy Manifest](https://developer.apple.com/documentation/technotes/tn3183-adding-required-reason-api-entries-to-your-privacy-manifest)
- [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
