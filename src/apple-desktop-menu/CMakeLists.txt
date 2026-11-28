cmake_minimum_required(VERSION 3.16)
project(apple_desktop_menu VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)

find_package(ECM 6.0.0 REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})

find_package(Qt6 REQUIRED COMPONENTS Core Gui Widgets Qml Quick DBus)
find_package(KF6 REQUIRED COMPONENTS CoreAddons Config WindowSystem)
find_package(Plasma REQUIRED)

add_library(org_applemenu MODULE
    applemenuactions.cpp
    applemenuactions.h
    resources.qrc
)

set_target_properties(org_applemenu PROPERTIES
    OUTPUT_NAME "org.applemenu"
    PREFIX ""
)

target_link_libraries(org_applemenu PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Widgets
    Qt6::Qml
    Qt6::Quick
    Qt6::DBus
    KF6::CoreAddons
    KF6::ConfigCore
    KF6::WindowSystem
    Plasma::Plasma
)

install(TARGETS org_applemenu
    DESTINATION "$ENV{HOME}/.local/lib64/qt6/plugins/plasma/containmentactions"
)
