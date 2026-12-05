cmake_minimum_required(VERSION 3.16)

project(LearningBox VERSION 0.1 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 REQUIRED COMPONENTS Quick QuickControls2 Sql TextToSpeech Multimedia Concurrent Network)

qt_standard_project_setup(REQUIRES 6.10)

qt_add_executable(appLearningBox
    main.cpp
)

set_source_files_properties(qml/BoxNames.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)
set_source_files_properties(qml/KeyboardPrefs.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)
set_source_files_properties(qml/ThemePrefs.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(appLearningBox
    URI LearningBox
    SOURCES
        src/leitner.h
        src/card.h
        src/cardstore.h        src/cardstore.cpp
        src/backup.h           src/backup.cpp
        src/cardlistmodel.h    src/cardlistmodel.cpp
        src/reviewsession.h    src/reviewsession.cpp
        src/speaker.h          src/speaker.cpp
        src/wordpack.h         src/wordpack.cpp
        src/wordpacks.h        src/wordpacks.cpp
        src/starterdeck.h      src/starterdeck.cpp
        src/levelpack.h        src/levelpack.cpp
        src/levelpacks.h       src/levelpacks.cpp
        src/appmode.h          src/appmode.cpp
        src/cardimages.h       src/cardimages.cpp
        src/ocrengine.h        src/ocrengine.cpp
        src/ocr/ocrtypes.h
        src/ocr/ocr.h          src/ocr/ocr.cpp
        src/ocr/textselect.h   src/ocr/textselect.cpp
        src/translator.h       src/translator.cpp
        src/devicetilt.h       src/devicetilt.cpp
        src/paragraphalign.h   src/paragraphalign.cpp
        src/cloudocr.h         src/cloudocr.cpp
        src/ocr/azureread.h    src/ocr/azureread.cpp
        src/translation/googletranslate.h src/translation/googletranslate.cpp
        src/translation/mymemory.h        src/translation/mymemory.cpp
        src/translation/azuretranslate.h  src/translation/azuretranslate.cpp
        src/translation/tatoeba.h         src/translation/tatoeba.cpp
        src/translation/wiktionary.h      src/translation/wiktionary.cpp
        src/translation/enwiktionary.h    src/translation/enwiktionary.cpp
        src/deckexchange.h     src/deckexchange.cpp
        src/exchange/deckformats.h src/exchange/deckformats.cpp
    QML_FILES
        qml/Main.qml
        qml/HomePage.qml
        qml/ReviewPage.qml
        qml/CardEditPage.qml
        qml/CardListPage.qml
        qml/SpeakButton.qml
        qml/WordPacksPage.qml
        qml/WordPackChapterPage.qml
        qml/MeaningText.qml
        qml/LensPage.qml
        qml/LensTexts.qml
        qml/SettingsPage.qml
        qml/ExampleText.qml
        qml/ExampleList.qml
        qml/BoxPage.qml
        qml/BoxNames.qml
        qml/SortButton.qml
        qml/GearIcon.qml
        qml/SendCardsPage.qml
        qml/GetCardsPage.qml
        qml/SetupPage.qml
        qml/ModeComparison.qml
        qml/ResetDialog.qml
        qml/HintLabel.qml
        qml/WrapSwitch.qml
        qml/DirectionLabel.qml
        qml/DictionaryPage.qml
        qml/GermanKeys.qml
        qml/KeyboardPrefs.qml
        qml/ThemePrefs.qml
        qml/FavoritesPage.qml
        qml/StarIcon.qml
        qml/StarButton.qml
        qml/CardFace.qml
        qml/GenderMark.qml
        qml/PluralLine.qml
        qml/FormLines.qml
        qml/WordSuggestions.qml
        qml/WordLookup.qml
        qml/WordDetails.qml
        qml/CameraShotPage.qml
        qml/EditIcon.qml
        qml/HelpIcon.qml
        qml/HelpPage.qml
        qml/TailButton.qml
        qml/HelpLanguageBar.qml
        qml/HowToBar.qml
        qml/TrayArrowIcon.qml
        qml/LevelPacksPage.qml
        qml/LevelPage.qml
    RESOURCES
        assets/lens.png
        assets/favorites.png
        assets/back.png
        assets/dictionary.png
        assets/export.png
        assets/import.png
        assets/fonts/PlayfairDisplay.ttf
        assets/home_bg.png
        assets/maziar.jpg
)

# Built-in vocabulary packs (read at runtime from :/data/wordpacks/...)
qt_add_resources(appLearningBox "wordpacks"
    PREFIX "/"
    FILES data/wordpacks/netzwerk_neu_a1.tsv data/starter/starter_100.tsv data/levelpacks/starten_wir_levels.tsv
          data/levelpacks/svenska_levels.tsv data/levelpacks/deutsch_b1_c1.tsv data/levelpacks/deutsch_a1_complete.tsv data/levelpacks/deutsch_core.tsv data/levelpacks/deutsch_job.tsv data/levelpacks/english_levels.tsv
)

target_include_directories(appLearningBox PRIVATE src)

# ---- OCR (Tesseract + Leptonica, static) ----
# Prebuilt per platform into 3rdparty/install/<platform>; see 3rdparty/README.md.
# Without them the app still builds: the Lens page then shows what is missing and where to get it.
if (ANDROID)
    set(LB_OCR_PLATFORM "android-${ANDROID_ABI}")
else()
    set(LB_OCR_PLATFORM "${CMAKE_SYSTEM_NAME}")
endif()
set(LB_OCR_PREFIX "${CMAKE_CURRENT_SOURCE_DIR}/3rdparty/install/${LB_OCR_PLATFORM}" CACHE PATH
    "Install prefix containing Leptonica and Tesseract for this platform")
set(Leptonica_DIR "${LB_OCR_PREFIX}/lib/cmake/leptonica")
set(Tesseract_DIR "${LB_OCR_PREFIX}/lib/cmake/tesseract")
if (ANDROID)
    # Tesseract's Android build links Google cpu_features (NDK compat layer).
    set(CpuFeatures_DIR "${LB_OCR_PREFIX}/lib/cmake/CpuFeatures")
    set(CpuFeaturesNdkCompat_DIR "${LB_OCR_PREFIX}/lib/cmake/CpuFeaturesNdkCompat")
    find_package(CpuFeaturesNdkCompat CONFIG QUIET)
endif()
find_package(Tesseract CONFIG QUIET)
if (Tesseract_FOUND)
    message(STATUS "LearningBox: OCR enabled (Tesseract ${Tesseract_VERSION}, ${LB_OCR_PREFIX})")
    # The exported target carries no include path; add it explicitly.
    set_property(TARGET Tesseract::libtesseract APPEND PROPERTY
        INTERFACE_INCLUDE_DIRECTORIES "${Tesseract_INCLUDE_DIRS}")
    target_link_libraries(appLearningBox PRIVATE Tesseract::libtesseract)
    target_compile_definitions(appLearningBox PRIVATE LB_HAVE_OCR)
else()
    message(WARNING "LearningBox: Tesseract not found in ${LB_OCR_PREFIX} - building without OCR")
endif()

# OCR models (tessdata_fast, Apache-2.0): German, English and Swedish, as :/ocr/tessdata/<lang>.traineddata
set_source_files_properties(data/tessdata/deu.traineddata PROPERTIES QT_RESOURCE_ALIAS tessdata/deu.traineddata)
set_source_files_properties(data/tessdata/eng.traineddata PROPERTIES QT_RESOURCE_ALIAS tessdata/eng.traineddata)
set_source_files_properties(data/tessdata/swe.traineddata PROPERTIES QT_RESOURCE_ALIAS tessdata/swe.traineddata)
qt_add_resources(appLearningBox "ocrdata"
    PREFIX "/ocr"
    FILES data/tessdata/deu.traineddata data/tessdata/eng.traineddata data/tessdata/swe.traineddata
)

# Android versionCode: grows with every configure (minutes since 1970), so a newer build always counts as an
# update of an installed one. Install it over the old app and the cards stay; they are lost only when the app is
# uninstalled first (Android asks for that when the new APK is signed with a different key).
string(TIMESTAMP LB_NOW_SECONDS "%s" UTC)
math(EXPR LB_ANDROID_VERSION_CODE "${LB_NOW_SECONDS} / 60")

set_target_properties(appLearningBox PROPERTIES
    MACOSX_BUNDLE_GUI_IDENTIFIER se.morteza.learningbox
    MACOSX_BUNDLE_BUNDLE_VERSION ${PROJECT_VERSION}
    MACOSX_BUNDLE_SHORT_VERSION_STRING ${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR}
    MACOSX_BUNDLE TRUE
    WIN32_EXECUTABLE TRUE
    QT_ANDROID_PACKAGE_NAME se.morteza.learningbox
    QT_ANDROID_APP_NAME "Learning Box"
    QT_ANDROID_VERSION_NAME ${PROJECT_VERSION}
    QT_ANDROID_VERSION_CODE ${LB_ANDROID_VERSION_CODE}
)

# Custom AndroidManifest.xml (needed so TTS can see the system TTS engine on Android 11+).
if (ANDROID AND EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/android/AndroidManifest.xml")
    set_property(TARGET appLearningBox APPEND PROPERTY
        QT_ANDROID_PACKAGE_SOURCE_DIR ${CMAKE_CURRENT_SOURCE_DIR}/android)
endif()

target_link_libraries(appLearningBox
    PRIVATE Qt6::Quick Qt6::QuickControls2 Qt6::Sql Qt6::TextToSpeech Qt6::Multimedia Qt6::Concurrent Qt6::Network
)

# Import/export: Qt's zip reader/writer are private API (QtCore in new Qt, QtGui in older).
find_package(Qt6 REQUIRED COMPONENTS CorePrivate GuiPrivate)
target_link_libraries(appLearningBox PRIVATE Qt6::CorePrivate Qt6::GuiPrivate)

# Phone tilt for Lens (Qt Sensors: Maintenance Tool -> Additional Libraries -> Qt Sensors).
# Optional: without it Lens detects the orientation from the picture instead.
find_package(Qt6 COMPONENTS Sensors QUIET)
if (Qt6Sensors_FOUND)
    target_link_libraries(appLearningBox PRIVATE Qt6::Sensors)
    target_compile_definitions(appLearningBox PRIVATE LB_HAVE_SENSORS)
else()
    message(STATUS "LearningBox: Qt Sensors not found - Lens uses picture-based orientation only")
endif()

# HTTPS on Android: Qt loads OpenSSL at runtime, Android ships none -> bundle KDAB's prebuilt
# libssl_3/libcrypto_3 (3rdparty/android_openssl, Apache-2.0). Without them online translation
# fails with a TLS error and Lens falls back to offline translations.
if (ANDROID)
    set(LB_OPENSSL_DIR "${CMAKE_CURRENT_SOURCE_DIR}/3rdparty/android_openssl/ssl_3/${ANDROID_ABI}")
    if (EXISTS "${LB_OPENSSL_DIR}/libssl_3.so")
        set_property(TARGET appLearningBox APPEND PROPERTY QT_ANDROID_EXTRA_LIBS
            "${LB_OPENSSL_DIR}/libcrypto_3.so" "${LB_OPENSSL_DIR}/libssl_3.so")
    else()
        message(WARNING "LearningBox: no OpenSSL for ${ANDROID_ABI} in 3rdparty/android_openssl - online translation will fail")
    endif()
endif()

# ---- Unit tests (desktop only) ----
option(LEARNINGBOX_BUILD_TESTS "Build unit tests" ON)
if (LEARNINGBOX_BUILD_TESTS AND NOT ANDROID AND NOT IOS)
    find_package(Qt6 COMPONENTS Test)
    if (Qt6Test_FOUND)
        enable_testing()
        qt_add_executable(tst_leitner tests/tst_leitner.cpp)
        target_include_directories(tst_leitner PRIVATE src)
        target_link_libraries(tst_leitner PRIVATE Qt6::Test)
        set_target_properties(tst_leitner PROPERTIES WIN32_EXECUTABLE FALSE)
        add_test(NAME tst_leitner COMMAND tst_leitner)

        qt_add_executable(tst_wordpack tests/tst_wordpack.cpp src/wordpack.cpp)
        target_include_directories(tst_wordpack PRIVATE src)
        target_link_libraries(tst_wordpack PRIVATE Qt6::Test)
        target_compile_definitions(tst_wordpack PRIVATE
            LB_WORDPACK_FILE="${CMAKE_CURRENT_SOURCE_DIR}/data/wordpacks/netzwerk_neu_a1.tsv")
        set_target_properties(tst_wordpack PROPERTIES WIN32_EXECUTABLE FALSE)
        add_test(NAME tst_wordpack COMMAND tst_wordpack)

        qt_add_executable(tst_levelpack tests/tst_levelpack.cpp src/levelpack.cpp)
        target_include_directories(tst_levelpack PRIVATE src)
        target_link_libraries(tst_levelpack PRIVATE Qt6::Test)
        target_compile_definitions(tst_levelpack PRIVATE
            LB_LEVELPACK_FILE="${CMAKE_CURRENT_SOURCE_DIR}/data/levelpacks/starten_wir_levels.tsv"
            LB_LEVELPACK_SV_FILE="${CMAKE_CURRENT_SOURCE_DIR}/data/levelpacks/svenska_levels.tsv"
            LB_LEVELPACK_ADV_FILE="${CMAKE_CURRENT_SOURCE_DIR}/data/levelpacks/deutsch_b1_c1.tsv"
            LB_LEVELPACK_A1C_FILE="${CMAKE_CURRENT_SOURCE_DIR}/data/levelpacks/deutsch_a1_complete.tsv"
            LB_LEVELPACK_EN_FILE="${CMAKE_CURRENT_SOURCE_DIR}/data/levelpacks/english_levels.tsv"
            LB_LEVELPACK_CORE_FILE="${CMAKE_CURRENT_SOURCE_DIR}/data/levelpacks/deutsch_core.tsv"
            LB_LEVELPACK_JOB_FILE="${CMAKE_CURRENT_SOURCE_DIR}/data/levelpacks/deutsch_job.tsv")
        set_target_properties(tst_levelpack PROPERTIES WIN32_EXECUTABLE FALSE)
        add_test(NAME tst_levelpack COMMAND tst_levelpack)

        qt_add_executable(tst_cardimages tests/tst_cardimages.cpp src/cardimages.cpp)
        target_include_directories(tst_cardimages PRIVATE src)
        target_link_libraries(tst_cardimages PRIVATE Qt6::Test Qt6::Gui)
        set_target_properties(tst_cardimages PROPERTIES WIN32_EXECUTABLE FALSE)
        add_test(NAME tst_cardimages COMMAND tst_cardimages)

        qt_add_executable(tst_textselect tests/tst_textselect.cpp src/ocr/textselect.cpp)
        target_include_directories(tst_textselect PRIVATE src)
        target_link_libraries(tst_textselect PRIVATE Qt6::Test)
        set_target_properties(tst_textselect PROPERTIES WIN32_EXECUTABLE FALSE)
        add_test(NAME tst_textselect COMMAND tst_textselect)

        qt_add_executable(tst_paragraphalign tests/tst_paragraphalign.cpp src/paragraphalign.cpp)
        target_include_directories(tst_paragraphalign PRIVATE src)
        target_link_libraries(tst_paragraphalign PRIVATE Qt6::Test Qt6::Gui Qt6::Qml Qt6::Quick)
        set_target_properties(tst_paragraphalign PROPERTIES WIN32_EXECUTABLE FALSE)
        add_test(NAME tst_paragraphalign COMMAND tst_paragraphalign)

        qt_add_executable(tst_deckformats tests/tst_deckformats.cpp src/exchange/deckformats.cpp)
        target_include_directories(tst_deckformats PRIVATE src)
        target_link_libraries(tst_deckformats PRIVATE Qt6::Test Qt6::Gui Qt6::Sql Qt6::CorePrivate Qt6::GuiPrivate)
        set_target_properties(tst_deckformats PROPERTIES WIN32_EXECUTABLE FALSE)
        add_test(NAME tst_deckformats COMMAND tst_deckformats)

        # Hostile / malformed import files (make them first: python tests/security/make_hostile_files.py)
        qt_add_executable(tst_hostile tests/tst_hostile.cpp src/exchange/deckformats.cpp)
        target_include_directories(tst_hostile PRIVATE src)
        target_compile_definitions(tst_hostile PRIVATE LB_HOSTILE_DIR="${CMAKE_CURRENT_SOURCE_DIR}/tests/security/hostile")
        target_link_libraries(tst_hostile PRIVATE Qt6::Test Qt6::Gui Qt6::Sql Qt6::CorePrivate Qt6::GuiPrivate)
        set_target_properties(tst_hostile PROPERTIES WIN32_EXECUTABLE FALSE)
        add_test(NAME tst_hostile COMMAND tst_hostile)

        qt_add_executable(tst_deckexchange tests/tst_deckexchange.cpp src/deckexchange.cpp src/deckexchange.h
            src/exchange/deckformats.cpp src/cardstore.cpp src/cardstore.h src/cardimages.cpp)
        target_include_directories(tst_deckexchange PRIVATE src)
        target_link_libraries(tst_deckexchange PRIVATE Qt6::Test Qt6::Gui Qt6::Sql Qt6::Qml Qt6::Network
            Qt6::CorePrivate Qt6::GuiPrivate)
        set_target_properties(tst_deckexchange PROPERTIES WIN32_EXECUTABLE FALSE)
        add_test(NAME tst_deckexchange COMMAND tst_deckexchange)

        qt_add_executable(tst_tatoeba tests/tst_tatoeba.cpp src/translation/tatoeba.cpp)
        target_include_directories(tst_tatoeba PRIVATE src)
        target_link_libraries(tst_tatoeba PRIVATE Qt6::Test)
        set_target_properties(tst_tatoeba PROPERTIES WIN32_EXECUTABLE FALSE)
        add_test(NAME tst_tatoeba COMMAND tst_tatoeba)

        qt_add_executable(tst_wiktionary tests/tst_wiktionary.cpp src/translation/wiktionary.cpp)
        target_include_directories(tst_wiktionary PRIVATE src)
        target_link_libraries(tst_wiktionary PRIVATE Qt6::Test)
        set_target_properties(tst_wiktionary PROPERTIES WIN32_EXECUTABLE FALSE)
        add_test(NAME tst_wiktionary COMMAND tst_wiktionary)

        qt_add_executable(tst_azureread tests/tst_azureread.cpp src/ocr/azureread.cpp)
        target_include_directories(tst_azureread PRIVATE src)
        target_link_libraries(tst_azureread PRIVATE Qt6::Test Qt6::Gui)
        set_target_properties(tst_azureread PROPERTIES WIN32_EXECUTABLE FALSE)
        add_test(NAME tst_azureread COMMAND tst_azureread)

        qt_add_executable(tst_devicetilt tests/tst_devicetilt.cpp src/devicetilt.cpp src/devicetilt.h)
        target_include_directories(tst_devicetilt PRIVATE src)
        target_link_libraries(tst_devicetilt PRIVATE Qt6::Test Qt6::Gui Qt6::Qml)
        set_target_properties(tst_devicetilt PROPERTIES WIN32_EXECUTABLE FALSE)
        add_test(NAME tst_devicetilt COMMAND tst_devicetilt)

        # Pure merge/row helpers of src/ocr/ocr.cpp (builds without Tesseract)
        qt_add_executable(tst_ocrmerge tests/tst_ocrmerge.cpp src/ocr/ocr.cpp)
        target_include_directories(tst_ocrmerge PRIVATE src)
        target_link_libraries(tst_ocrmerge PRIVATE Qt6::Test Qt6::Gui)
        set_target_properties(tst_ocrmerge PROPERTIES WIN32_EXECUTABLE FALSE)
        add_test(NAME tst_ocrmerge COMMAND tst_ocrmerge)

        if (Tesseract_FOUND)
            qt_add_executable(tst_ocr tests/tst_ocr.cpp src/ocr/ocr.cpp)
            target_include_directories(tst_ocr PRIVATE src)
            target_link_libraries(tst_ocr PRIVATE Qt6::Test Qt6::Gui Tesseract::libtesseract)
            target_compile_definitions(tst_ocr PRIVATE LB_HAVE_OCR
                LB_TESSDATA_DIR="${CMAKE_CURRENT_SOURCE_DIR}/data/tessdata")
            set_target_properties(tst_ocr PROPERTIES WIN32_EXECUTABLE FALSE)
            add_test(NAME tst_ocr COMMAND tst_ocr)
        endif()

        qt_add_executable(tst_googletranslate tests/tst_googletranslate.cpp
            src/translation/googletranslate.cpp)
        target_include_directories(tst_googletranslate PRIVATE src)
        target_link_libraries(tst_googletranslate PRIVATE Qt6::Test)
        set_target_properties(tst_googletranslate PROPERTIES WIN32_EXECUTABLE FALSE)
        add_test(NAME tst_googletranslate COMMAND tst_googletranslate)

        qt_add_executable(tst_enwiktionary tests/tst_enwiktionary.cpp src/translation/enwiktionary.cpp)
        target_include_directories(tst_enwiktionary PRIVATE src)
        target_link_libraries(tst_enwiktionary PRIVATE Qt6::Test)
        target_compile_definitions(tst_enwiktionary PRIVATE LB_ENWIKT_DIR="${CMAKE_CURRENT_SOURCE_DIR}/tests/data/enwiktionary")
        set_target_properties(tst_enwiktionary PROPERTIES WIN32_EXECUTABLE FALSE)
        add_test(NAME tst_enwiktionary COMMAND tst_enwiktionary)

        qt_add_executable(tst_mymemory tests/tst_mymemory.cpp
            src/translation/mymemory.cpp)
        target_include_directories(tst_mymemory PRIVATE src)
        target_link_libraries(tst_mymemory PRIVATE Qt6::Test)
        set_target_properties(tst_mymemory PROPERTIES WIN32_EXECUTABLE FALSE)
        add_test(NAME tst_mymemory COMMAND tst_mymemory)

        qt_add_executable(tst_azuretranslate tests/tst_azuretranslate.cpp
            src/translation/azuretranslate.cpp)
        target_include_directories(tst_azuretranslate PRIVATE src)
        target_link_libraries(tst_azuretranslate PRIVATE Qt6::Test)
        set_target_properties(tst_azuretranslate PROPERTIES WIN32_EXECUTABLE FALSE)
        add_test(NAME tst_azuretranslate COMMAND tst_azuretranslate)

        qt_add_executable(tst_cardstore tests/tst_cardstore.cpp
            src/cardstore.cpp src/cardstore.h src/cardimages.cpp src/reviewsession.cpp src/reviewsession.h)
        target_include_directories(tst_cardstore PRIVATE src)
        target_link_libraries(tst_cardstore PRIVATE Qt6::Test Qt6::Gui Qt6::Sql Qt6::Qml)
        set_target_properties(tst_cardstore PROPERTIES WIN32_EXECUTABLE FALSE)
        add_test(NAME tst_cardstore COMMAND tst_cardstore)

        # Restore from the shared backup folder only accepts an intact database of this app (SECURITY.md F-1)
        qt_add_executable(tst_backup tests/tst_backup.cpp src/backup.cpp src/backup.h
            src/cardstore.cpp src/cardstore.h src/cardimages.cpp)
        target_include_directories(tst_backup PRIVATE src)
        target_link_libraries(tst_backup PRIVATE Qt6::Test Qt6::Gui Qt6::Sql Qt6::Qml)
        set_target_properties(tst_backup PROPERTIES WIN32_EXECUTABLE FALSE)
        add_test(NAME tst_backup COMMAND tst_backup)

        qt_add_executable(tst_starterdeck tests/tst_starterdeck.cpp src/starterdeck.cpp)
        target_include_directories(tst_starterdeck PRIVATE src)
        target_compile_definitions(tst_starterdeck PRIVATE
            LB_STARTER_FILE="${CMAKE_CURRENT_SOURCE_DIR}/data/starter/starter_100.tsv")
        target_link_libraries(tst_starterdeck PRIVATE Qt6::Test)
        set_target_properties(tst_starterdeck PROPERTIES WIN32_EXECUTABLE FALSE)
        add_test(NAME tst_starterdeck COMMAND tst_starterdeck)

        qt_add_executable(tst_cardstore_migrate tests/tst_cardstore_migrate.cpp
            src/cardstore.cpp src/cardstore.h src/cardimages.cpp)
        target_include_directories(tst_cardstore_migrate PRIVATE src)
        target_link_libraries(tst_cardstore_migrate PRIVATE Qt6::Test Qt6::Gui Qt6::Sql Qt6::Qml)
        set_target_properties(tst_cardstore_migrate PROPERTIES WIN32_EXECUTABLE FALSE)
        add_test(NAME tst_cardstore_migrate COMMAND tst_cardstore_migrate)
    endif()
endif()

include(GNUInstallDirs)
install(TARGETS appLearningBox
    BUNDLE DESTINATION .
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)
