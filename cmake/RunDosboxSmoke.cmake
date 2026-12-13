# =====================================================================
# ctest 辅助脚本：在 DOSBox 里运行 ci_smoke.exe，并校验它写出的
# CI_OK.TXT。由 CMakeLists.txt 的 dosbox-smoke 测试调用：
#
#   cmake -DDOSBOX=... -DTEST_EXE=... -DWORK_DIR=... -P RunDosboxSmoke.cmake
# =====================================================================
cmake_minimum_required(VERSION 3.20)

foreach(_arg DOSBOX TEST_EXE WORK_DIR)
  if(NOT DEFINED ${_arg})
    message(FATAL_ERROR "缺少参数 ${_arg}")
  endif()
endforeach()

if(NOT EXISTS "${TEST_EXE}")
  message(FATAL_ERROR "找不到待测程序 ${TEST_EXE}，请先执行 cmake --build build")
endif()

get_filename_component(_exe_dir  "${TEST_EXE}" DIRECTORY)
get_filename_component(_exe_name "${TEST_EXE}" NAME)
string(TOUPPER "${_exe_name}" _exe_name)             # DOS 下按 8.3 大写查找
string(REPLACE "\\" "/" _mount "${_exe_dir}")

file(MAKE_DIRECTORY "${WORK_DIR}")
set(_marker "${_exe_dir}/CI_OK.TXT")
file(REMOVE "${_marker}")

# 无头运行：Linux 上用 dummy 音视频驱动，避免没有 X11/声卡时报错。
if(NOT WIN32)
  set(ENV{SDL_VIDEODRIVER} dummy)
  set(ENV{SDL_AUDIODRIVER} dummy)
endif()

execute_process(
  COMMAND "${DOSBOX}"
          -c "mount c \"${_mount}\""
          -c "c:"
          -c "${_exe_name}"
          -c "exit"
  WORKING_DIRECTORY "${WORK_DIR}"
  RESULT_VARIABLE _rc
  OUTPUT_VARIABLE _stdout
  ERROR_VARIABLE  _stderr
  TIMEOUT 90)

if(NOT EXISTS "${_marker}")
  message(FATAL_ERROR
    "DOSBox 运行失败（退出码 ${_rc}），未生成 ${_marker}\n"
    "--- stdout ---\n${_stdout}\n--- stderr ---\n${_stderr}")
endif()

file(READ "${_marker}" _marker_text)
string(STRIP "${_marker_text}" _marker_text)
message(STATUS "DOSBox 运行通过：${_marker_text}")
