cmake_minimum_required(VERSION 3.20)
project(ancient_architect LANGUAGES CXX)

# This extension uses Godot's C ABI directly. No godot-cpp checkout is required.
set(GODOT_EXECUTABLE "" CACHE FILEPATH "Godot 4.7 editor executable used to export the ABI header")
set(GODOT_GDEXTENSION_DIR "" CACHE PATH "Directory containing gdextension_interface.h")

if(NOT CMAKE_SIZEOF_VOID_P EQUAL 8)
    message(FATAL_ERROR "Ancient Architect currently supports 64-bit targets only.")
endif()

if(GODOT_EXECUTABLE)
    execute_process(
        COMMAND "${GODOT_EXECUTABLE}" --version
        RESULT_VARIABLE GODOT_VERSION_RESULT
        OUTPUT_VARIABLE GODOT_VERSION
        OUTPUT_STRIP_TRAILING_WHITESPACE
    )
    if(NOT GODOT_VERSION_RESULT EQUAL 0 OR NOT GODOT_VERSION MATCHES "^4\\.7\\.")
        message(FATAL_ERROR "This source has only been validated against Godot 4.7.x. Received ${GODOT_VERSION}")
    endif()
endif()

if(NOT GODOT_GDEXTENSION_DIR)
    if(NOT EXISTS "${GODOT_EXECUTABLE}")
        message(FATAL_ERROR "Set GODOT_EXECUTABLE or GODOT_GDEXTENSION_DIR.")
    endif()
    set(GODOT_GDEXTENSION_DIR "${CMAKE_CURRENT_BINARY_DIR}/generated")
    file(MAKE_DIRECTORY "${GODOT_GDEXTENSION_DIR}")
    set(HEADER_COMMAND "${GODOT_EXECUTABLE}" --headless --dump-gdextension-interface)
    if(WIN32)
        set(GODOT_APPDATA "${CMAKE_CURRENT_BINARY_DIR}/godot-settings/roaming")
        set(GODOT_LOCALAPPDATA "${CMAKE_CURRENT_BINARY_DIR}/godot-settings/local")
        file(MAKE_DIRECTORY "${GODOT_APPDATA}" "${GODOT_LOCALAPPDATA}")
        set(HEADER_COMMAND "${CMAKE_COMMAND}" -E env
            "APPDATA=${GODOT_APPDATA}" "LOCALAPPDATA=${GODOT_LOCALAPPDATA}"
            "${GODOT_EXECUTABLE}" --headless --dump-gdextension-interface)
    endif()
    execute_process(
        COMMAND ${HEADER_COMMAND}
        WORKING_DIRECTORY "${GODOT_GDEXTENSION_DIR}"
        RESULT_VARIABLE HEADER_RESULT
    )
    if(NOT HEADER_RESULT EQUAL 0)
        message(FATAL_ERROR "Godot failed to export gdextension_interface.h.")
    endif()
endif()

if(NOT EXISTS "${GODOT_GDEXTENSION_DIR}/gdextension_interface.h")
    message(FATAL_ERROR "gdextension_interface.h was not found in GODOT_GDEXTENSION_DIR.")
endif()

add_library(ancient_architect SHARED src/register_types.cpp src/ancient_native_generator.cpp)
target_compile_features(ancient_architect PRIVATE cxx_std_17)
target_include_directories(ancient_architect PRIVATE include "${GODOT_GDEXTENSION_DIR}")
set_target_properties(ancient_architect PROPERTIES
    CXX_EXTENSIONS OFF
    PREFIX ""
    OUTPUT_NAME ancient_architect
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/bin"
    LIBRARY_OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/bin"
)
foreach(CONFIG Debug Release RelWithDebInfo MinSizeRel)
    string(TOUPPER "${CONFIG}" CONFIG_UPPER)
    set_target_properties(ancient_architect PROPERTIES
        RUNTIME_OUTPUT_DIRECTORY_${CONFIG_UPPER} "${CMAKE_CURRENT_BINARY_DIR}/bin"
        LIBRARY_OUTPUT_DIRECTORY_${CONFIG_UPPER} "${CMAKE_CURRENT_BINARY_DIR}/bin"
    )
endforeach()

configure_file(ancient_architect.gdextension.in ancient_architect.gdextension COPYONLY)
file(WRITE "${CMAKE_CURRENT_BINARY_DIR}/.gdignore" "")
install(TARGETS ancient_architect RUNTIME DESTINATION bin LIBRARY DESTINATION bin)
install(FILES "${CMAKE_CURRENT_BINARY_DIR}/ancient_architect.gdextension" DESTINATION .)
