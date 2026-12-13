# =====================================================================
# 在 DOSBox 里"跑一次并抓结果"的辅助脚本（用于 CI 里没有图形界面时调试）
#
#   cmake -DDOSBOX=... -DEXE=... -DWORK_DIR=... -P RunDosboxProgram.cmake
#
# 做的事：
#   1) 把 EXE 所在目录挂成 DOS 的 C 盘；
#   2) 用 DOS 重定向把程序的屏幕输出写进 OUT.TXT；
#   3) 退出后从宿主机把 OUT.TXT 和本次运行新生成的文件全部打印出来。
#
# 说明：DOSBox 的字符输出走显存，不进宿主机 stdout，所以不能直接看
# 控制台，必须靠 DOS 层的 "> OUT.TXT" 把内容落盘再读。
# =====================================================================
cmake_minimum_required(VERSION 3.20)

foreach(_arg DOSBOX EXE WORK_DIR)
  if(NOT DEFINED ${_arg})
    message(FATAL_ERROR "缺少参数 ${_arg}")
  endif()
endforeach()

if(NOT EXISTS "${EXE}")
  message(FATAL_ERROR "找不到可执行文件 ${EXE}，请先构建对应目标")
endif()

get_filename_component(_exe_dir  "${EXE}" DIRECTORY)
get_filename_component(_exe_name "${EXE}" NAME)
string(TOUPPER "${_exe_name}" _exe_name)
string(REGEX REPLACE "\\.[Ee][Xx][Ee]$" "" _stem "${_exe_name}")
string(REPLACE "\\" "/" _mount "${_exe_dir}")

file(MAKE_DIRECTORY "${WORK_DIR}")
set(_out "${_exe_dir}/OUT.TXT")
set(_rc  "${_exe_dir}/RC.TXT")
foreach(_f "${_out}" "${_rc}")
  if(EXISTS "${_f}")
    file(REMOVE "${_f}")
  endif()
endforeach()

# 记录运行前的时间戳，用来判定哪些文件是本次新生成的
set(_before "")
file(GLOB _before RELATIVE "${_exe_dir}" "${_exe_dir}/*")

if(NOT WIN32)
  # 无头运行：没有 X11 / 声卡时用 dummy 驱动
  set(ENV{SDL_VIDEODRIVER} dummy)
  set(ENV{SDL_AUDIODRIVER} dummy)
endif()

# DOSBox 的 shell 不展开 %ERRORLEVEL%，借一个批处理来取退出码
set(_bat "${_exe_dir}/__RUN.BAT")
file(WRITE "${_bat}"
"@echo off\r\n${_stem}.EXE > OUT.TXT\r\necho RC=%ERRORLEVEL% > RC.TXT\r\n")

# DOS 侧命令：执行批处理（内含程序调用与退出码落盘）-> 退出
execute_process(
  COMMAND "${DOSBOX}"
          -c "mount c \"${_mount}\""
          -c "c:"
          -c "__RUN.BAT"
          -c "exit"
  WORKING_DIRECTORY "${WORK_DIR}"
  RESULT_VARIABLE _dosbox_rc
  OUTPUT_VARIABLE _stdout
  ERROR_VARIABLE  _stderr
  TIMEOUT 90)

message(STATUS "DOSBox 退出码: ${_dosbox_rc}")

file(REMOVE "${_bat}")

if(EXISTS "${_out}")
  file(READ "${_out}" _text)
  message(STATUS "===== OUT.TXT（${_stem}.EXE 的 DOS 输出）=====\n${_text}\n===== 结束 =====")
else()
  message(WARNING "${_stem}.EXE 没有产生任何 DOS 输出（很多练习程序只写显存，属于正常）")
endif()

if(EXISTS "${_rc}")
  file(READ "${_rc}" _rc_text)
  string(STRIP "${_rc_text}" _rc_text)
  message(STATUS "DOS errorlevel: ${_rc_text}")
endif()

# 本次新出现的文件（程序写盘的结果，比如 CI_OK.TXT）
file(GLOB _after RELATIVE "${_exe_dir}" "${_exe_dir}/*")
foreach(_f IN LISTS _after)
  if(NOT _f IN_LIST _before AND NOT _f STREQUAL "OUT.TXT" AND NOT _f STREQUAL "RC.TXT")
    message(STATUS "新生成文件: ${_f}")
  endif()
endforeach()
