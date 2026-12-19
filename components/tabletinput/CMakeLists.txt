# SulbOS tablet-mode input (K-19): turns the built-in keyboard and touchpad off while
# KWin reports tablet mode, and back on when it ends.
cmake_minimum_required(VERSION 3.24)
project(sulbos-tablet-input VERSION 0.1.0)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)
find_package(Qt6 6.8.0 CONFIG REQUIRED Core DBus)

add_executable(sulbos-tablet-input main.cpp)
target_link_libraries(sulbos-tablet-input PRIVATE Qt6::Core Qt6::DBus)
install(TARGETS sulbos-tablet-input DESTINATION ${CMAKE_INSTALL_PREFIX}/libexec)
