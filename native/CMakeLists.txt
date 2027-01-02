cmake_minimum_required(VERSION 3.24)
project(BioLabStudioNative VERSION 0.2.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

if(APPLE)
    set(CMAKE_OSX_DEPLOYMENT_TARGET "12.7" CACHE STRING "Minimum supported macOS version")
endif()

find_package(Qt6 6.8 REQUIRED COMPONENTS
    Core
    Gui
    Qml
    Quick
    QuickControls2
    QuickDialogs2
    Network
    Sql
    Test
)

# Windows has no system zlib, so the copy inside Qt is used there.
if(WIN32)
    find_package(Qt6 6.8 REQUIRED COMPONENTS ZlibPrivate)
    set(BIOLAB_ZLIB Qt6::ZlibPrivate)
else()
    find_package(ZLIB REQUIRED)
    set(BIOLAB_ZLIB ZLIB::ZLIB)
endif()

qt_standard_project_setup(REQUIRES 6.8)

# App icon (macOS bundle)
set(MACOSX_BUNDLE_ICON_FILE AppIcon.icns)
set_source_files_properties(resources/AppIcon.icns PROPERTIES
    MACOSX_PACKAGE_LOCATION "Resources"
)

# Core C++ source files
qt_add_executable(biolab-studio
    WIN32
    MACOSX_BUNDLE
    resources/AppIcon.icns
    src/main.cpp
    src/AppController.cpp
    src/AppController.h
    src/LegacyProjectReader.cpp
    src/LegacyProjectReader.h
    src/ProjectWriter.cpp
    src/ProjectWriter.h
    src/NcbiClient.cpp
    src/NcbiClient.h
    src/NetworkManager.cpp
    src/NetworkManager.h
    src/DatabaseExplorer.cpp
    src/DatabaseExplorer.h
    src/LiteratureSearch.cpp
    src/LiteratureSearch.h
    src/EnaClient.cpp
    src/EnaClient.h
    src/DdbjClient.cpp
    src/DdbjClient.h
    src/UniProtClient.cpp
    src/UniProtClient.h
    src/NetworkStatusMonitor.cpp
    src/NetworkStatusMonitor.h
    src/ThemeController.cpp
    src/ThemeController.h
    src/SequenceTypes.h
    src/SequenceFormats.cpp
    src/SequenceFormats.h
    src/SequenceOps.cpp
    src/SequenceOps.h
    src/SequenceAlignment.cpp
    src/SequenceAlignment.h
    src/SequenceAnalyzer.cpp
    src/SequenceAnalyzer.h
    src/AccessionValidator.cpp
    src/AccessionValidator.h
    src/ProjectLibrary.cpp
    src/ProjectLibrary.h
)

set_target_properties(biolab-studio PROPERTIES
    MACOSX_BUNDLE_ICON_FILE AppIcon.icns
    MACOSX_BUNDLE_GUI_IDENTIFIER org.biolabstudio.desktop
    MACOSX_BUNDLE_BUNDLE_NAME "BioLab Studio"
    MACOSX_BUNDLE_BUNDLE_VERSION ${PROJECT_VERSION}
    MACOSX_BUNDLE_SHORT_VERSION_STRING ${PROJECT_VERSION}
)

# App icon and file details (Windows executable)
if(WIN32)
    enable_language(RC)
    target_sources(biolab-studio PRIVATE resources/biolab-studio.rc)
endif()

# QML module
set_source_files_properties(qml/Theme.qml qml/Workspace.qml PROPERTIES
    QT_QML_SINGLETON_TYPE TRUE
)

qt_add_qml_module(biolab-studio
    URI BioLabStudio
    VERSION 0.2
    QML_FILES
        qml/Main.qml
        qml/ActionButton.qml
        qml/AlignmentView.qml
        qml/AppCheckBox.qml
        qml/AppScrollBar.qml
        qml/AppSwitch.qml
        qml/AppTextField.qml
        qml/ArticleBlock.qml
        qml/BusySpinner.qml
        qml/CardHeader.qml
        qml/CitationDialog.qml
        qml/CodeArea.qml
        qml/ConfirmDialog.qml
        qml/ContentCard.qml
        qml/DataTable.qml
        qml/EmptyState.qml
        qml/FieldBackground.qml
        qml/FloatingInspector.qml
        qml/FormField.qml
        qml/GlassButton.qml
        qml/GlassDropdown.qml
        qml/GlassPanel.qml
        qml/GlassMenu.qml
        qml/GlassPopover.qml
        qml/GlassSidebar.qml
        qml/GlassSurface.qml
        qml/GlassToolbar.qml
        qml/GlobalSearch.qml
        qml/HoverTip.qml
        qml/Icon.qml
        qml/IconButton.qml
        qml/InlineMessage.qml
        qml/MenuRow.qml
        qml/MetadataPanel.qml
        qml/ModalDialog.qml
        qml/NavigationItem.qml
        qml/NewProjectDialog.qml
        qml/NotificationToast.qml
        qml/NumberField.qml
        qml/PageScroll.qml
        qml/PaperRow.qml
        qml/PasteSequenceDialog.qml
        qml/PrimaryActionButton.qml
        qml/RecordDialog.qml
        qml/Request.qml
        qml/SearchField.qml
        qml/SecondaryActionButton.qml
        qml/SectionHeader.qml
        qml/SegmentedTabs.qml
        qml/SequenceView.qml
        qml/SettingRow.qml
        qml/SoftShadow.qml
        qml/StatusIndicator.qml
        qml/Theme.qml
        qml/WorkPage.qml
        qml/Workspace.qml
        qml/sections/DatabaseExplorerPanel.qml
        qml/sections/LiteratureResearchPanel.qml
        qml/sections/OverviewPanel.qml
        qml/sections/PaperReaderPanel.qml
        qml/sections/ProjectLibraryView.qml
        qml/sections/ResearchProjectsPanel.qml
        qml/sections/SequenceAnalysisPanel.qml
        qml/sections/SequenceExplorerPanel.qml
        qml/sections/SettingsPanel.qml
        qml/js/Bio.js
        qml/js/IconPaths.js
        qml/js/Papers.js
        qml/js/Records.js
    RESOURCES
        resources/brand-mark.png
        resources/shadow-panel.png
        resources/shadow-popover.png
)

target_link_libraries(biolab-studio PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::QuickDialogs2
    Qt6::Network
    Qt6::Sql
    ${BIOLAB_ZLIB}
)

install(TARGETS biolab-studio
    BUNDLE DESTINATION .
    RUNTIME DESTINATION bin
)

# On Windows, `cmake --install` also gathers the Qt libraries and QML modules.
if(CMAKE_HOST_WIN32)
    qt_generate_deploy_qml_app_script(
        TARGET biolab-studio
        OUTPUT_SCRIPT BIOLAB_DEPLOY_SCRIPT
    )
    install(SCRIPT ${BIOLAB_DEPLOY_SCRIPT})
endif()

# Tests
include(CTest)
if(BUILD_TESTING)
    qt_add_executable(biolab-project-reader-tests
        tests/tst_LegacyProjectReader.cpp
        src/LegacyProjectReader.cpp
        src/LegacyProjectReader.h
        src/ProjectWriter.cpp
        src/ProjectWriter.h
    )
    target_link_libraries(biolab-project-reader-tests PRIVATE
        Qt6::Core
        Qt6::Sql
        Qt6::Test
    )
    add_test(NAME native-project-reader COMMAND biolab-project-reader-tests)

    qt_add_executable(biolab-sequence-tests
        tests/tst_SequenceEngine.cpp
        src/SequenceFormats.cpp
        src/SequenceFormats.h
        src/SequenceOps.cpp
        src/SequenceOps.h
        src/SequenceAlignment.cpp
        src/SequenceAlignment.h
        src/SequenceTypes.h
    )
    target_link_libraries(biolab-sequence-tests PRIVATE
        Qt6::Core
        Qt6::Test
        ${BIOLAB_ZLIB}
    )
    add_test(NAME native-sequence-engine COMMAND biolab-sequence-tests)

    qt_add_executable(biolab-project-library-tests
        tests/tst_ProjectLibrary.cpp
        src/ProjectLibrary.cpp
        src/ProjectLibrary.h
        src/AccessionValidator.cpp
        src/AccessionValidator.h
    )
    target_link_libraries(biolab-project-library-tests PRIVATE
        Qt6::Core
        Qt6::Gui
        Qt6::Sql
        Qt6::Test
    )
    add_test(NAME native-project-library COMMAND biolab-project-library-tests)
endif()