cmake_minimum_required(VERSION 3.24)
project(kwin_closegenie LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(ECM 6.0 REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})

find_package(Qt6 REQUIRED COMPONENTS Core Gui Widgets Quick)
find_package(KF6 REQUIRED COMPONENTS Config CoreAddons WindowSystem)
find_package(Wayland REQUIRED COMPONENTS Server)

add_library(KWin::kwin SHARED IMPORTED)
set_target_properties(KWin::kwin PROPERTIES
    IMPORTED_LOCATION "/usr/lib64/libkwin.so"
    INTERFACE_INCLUDE_DIRECTORIES "/usr/include/kwin;/usr/include"
    INTERFACE_COMPILE_FEATURES "cxx_std_23"
    INTERFACE_LINK_LIBRARIES "Qt6::Quick;Qt6::Widgets;Wayland::Server;KF6::ConfigCore;KF6::CoreAddons;KF6::WindowSystem"
)

add_library(kwin4_effect_closegenie MODULE
    closegenie.h
    closegenie.cpp
)
set_target_properties(kwin4_effect_closegenie PROPERTIES PREFIX "")

target_include_directories(kwin4_effect_closegenie
    PRIVATE
        ${CMAKE_CURRENT_SOURCE_DIR}/shim_inc
)

target_link_libraries(kwin4_effect_closegenie
    PRIVATE
        KWin::kwin
        Qt6::Core
        Qt6::Gui
        KF6::ConfigCore
        KF6::CoreAddons
)

install(TARGETS kwin4_effect_closegenie
    LIBRARY DESTINATION /usr/lib64/qt6/plugins/kwin/effects/plugins
)
