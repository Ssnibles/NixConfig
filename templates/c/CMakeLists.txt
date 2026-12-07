cmake_minimum_required(VERSION 3.20)
project(app C)

set(CMAKE_C_STANDARD 17)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

add_executable(app src/main.c)
