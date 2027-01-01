cmake_minimum_required(VERSION 3.24)
project(MASTER)
set(CMAKE_CXX_STANDARD 20)

file(MAKE_DIRECTORY ${CMAKE_BINARY_DIR}/logs/test)

include(FetchContent)

if (DEFINED ENV{SENSOR_NODE_OPTION})
  set(SENSOR_NODE_OPTION "$ENV{SENSOR_NODE_OPTION}")
else()
  set(SENSOR_NODE_OPTION "rf24")
endif()

FetchContent_Declare(
  sdbus-cpp
  GIT_REPOSITORY https://github.com/Kistler-Group/sdbus-cpp
  GIT_TAG v2.3.1
)
FetchContent_MakeAvailable(sdbus-cpp)

FetchContent_Declare(
  googletest
  URL https://github.com/google/googletest/archive/5376968f6948923e2411081fd9372e71a59d8e77.zip
)

set(gtest_force_shared_crt ON CACHE BOOL "" FORCE)
FetchContent_MakeAvailable(googletest)

file(GLOB_RECURSE SCADA_SRC CONFIGURE_DEPENDS "src/master/scada/*.cpp")
list(FILTER SCADA_SRC EXCLUDE REGEX ".*/tests/.*")

add_executable(scada_process ${SCADA_SRC})
if ($SENSOR_NODE_OPTION STREQUAL "rf24")
  target_compile_definitions(scada_process PRIVATE 
    RADIO_OPTION_RF24
  )
elseif ($SENSOR_NODE_OPTION STREQUAL "ble")
  target_compile_definitions(scada_process PRIVATE 
    RADIO_OPTION_BLE
  )
else()
  message(SEND_ERROR "the sensor node option was not set; CMake")
endif()

target_compile_options(scada_process PRIVATE -fcoroutines)
target_link_libraries(scada_process rf24 pthread gpiod SDBusCpp::sdbus-c++)

file(GLOB_RECURSE SCADA_TEST_SRC CONFIGURE_DEPENDS "src/master/scada/*.cpp")
list(FILTER SCADA_TEST_SRC EXCLUDE REGEX ".*/scada.cpp*")

enable_testing()
add_executable(scada_tests ${SCADA_TEST_SRC})
target_compile_definitions(scada_tests PRIVATE 
  LOGS_BASE_DIR="logs/test/"
)

if ($SENSOR_NODE_OPTION STREQUAL "rf24")
  target_compile_definitions(scada_tests PRIVATE 
    RADIO_OPTION_RF24
  )
elseif ($SENSOR_NODE_OPTION STREQUAL "ble")
  target_compile_definitions(scada_tests PRIVATE 
    RADIO_OPTION_BLE
  )
else()
  message(SEND_ERROR "the sensor node option was not set; CMake")
endif()

target_compile_options(scada_tests PRIVATE -fcoroutines)
target_link_libraries(scada_tests gtest rf24 pthread gpiod SDBusCpp::sdbus-c++)
add_test(NAME ScadaTests COMMAND scada_tests)
