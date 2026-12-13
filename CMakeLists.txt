# =====================================================================
# Assembly-Language — 统一构建脚本（CMake）
#
# 把 源代码/ 目录下的每一个 .asm 逐文件汇编成 16 位 DOS 可执行文件，
# 产物放在 build/bin/ 下并保持原有目录结构；同时提供 CTest 冒烟测试：
# 用 DOSBox 真正运行 _ci/ci_smoke.asm，校验它是否写出 CI_OK.TXT。
#
# 依赖：一个 MASM 兼容且支持 -mz（直接产出 .EXE）的汇编器，
#       即 JWasm 2.x。它位于 PATH 中，或通过 -DJWASM_EXECUTABLE= 指定。
#
#   cmake -S . -B build -DJWASM_EXECUTABLE=/path/to/jwasm
#   cmake --build build -j
#   ctest --test-dir build --output-on-failure
#
# 单独汇编某一章：cmake --build build --target asm_ch5_compare
# =====================================================================
cmake_minimum_required(VERSION 3.20)
project(AssemblyLanguage LANGUAGES NONE)

option(ASM_ENABLE_RUN_TEST "启用 DOSBox 运行时冒烟测试（需要 dosbox）" ON)
option(ASM_STAGE_WINDOWS_SOURCES "Windows 下先把源码复制到纯 ASCII 路径再汇编" ON)

# ---------------------------------------------------------------------
# 1) 定位汇编器
# ---------------------------------------------------------------------
find_program(JWASM_EXECUTABLE NAMES jwasm jwasm.exe)
if(NOT JWASM_EXECUTABLE)
  message(FATAL_ERROR
    "未找到 JWasm。请把它放进 PATH，或在配置时指定：\n"
    "  cmake -S . -B build -DJWASM_EXECUTABLE=/path/to/jwasm\n"
    "JWasm 源码：https://github.com/Baron-von-Riedesel/JWasm （v2.20）")
endif()

execute_process(
  COMMAND "${JWASM_EXECUTABLE}" -h
  OUTPUT_VARIABLE _jwasm_help
  ERROR_VARIABLE  _jwasm_help
  RESULT_VARIABLE _jwasm_rc)
string(REGEX MATCH "v[0-9]+\\.[0-9]+" _jwasm_ver "${_jwasm_help}")
if(NOT _jwasm_ver)
  set(_jwasm_ver "unknown")
endif()
message(STATUS "汇编器: ${JWASM_EXECUTABLE} (JWasm ${_jwasm_ver})")

# ---------------------------------------------------------------------
# 2) 确定源码根目录
#    Windows 上 jwasm.exe 是 ANSI 程序，遇到 "源代码" 这类非 ASCII
#    路径在英文 locale 的机器上会打不开文件，因此先复制到 build/src。
# ---------------------------------------------------------------------
set(ASM_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/源代码")
if(NOT IS_DIRECTORY "${ASM_SOURCE_DIR}")
  message(FATAL_ERROR "找不到源码目录: ${ASM_SOURCE_DIR}")
endif()

set(ASM_ROOT "${ASM_SOURCE_DIR}")
if(WIN32 AND ASM_STAGE_WINDOWS_SOURCES)
  set(ASM_ROOT "${CMAKE_BINARY_DIR}/src")
  file(REMOVE_RECURSE "${ASM_ROOT}")
  file(COPY "${ASM_SOURCE_DIR}/" DESTINATION "${ASM_ROOT}")
  message(STATUS "源码已暂存到 ASCII 路径: ${ASM_ROOT}")
endif()

# ---------------------------------------------------------------------
# 3) 收集全部 .asm 并生成汇编规则
# ---------------------------------------------------------------------
file(GLOB_RECURSE ASM_FILES CONFIGURE_DEPENDS "${ASM_ROOT}/*.asm" "${ASM_ROOT}/*.ASM")
list(LENGTH ASM_FILES _asm_count)
if(_asm_count EQUAL 0)
  message(FATAL_ERROR "${ASM_ROOT} 下没有找到任何 .asm 文件")
endif()
list(SORT ASM_FILES)

set(ASM_BIN_DIR "${CMAKE_BINARY_DIR}/bin")
set(_asm_outputs "")

foreach(_src IN LISTS ASM_FILES)
  file(RELATIVE_PATH _rel "${ASM_ROOT}" "${_src}")
  string(REGEX REPLACE "\\.[aA][sS][mM]$" "" _base "${_rel}")
  set(_out "${ASM_BIN_DIR}/${_base}.exe")
  get_filename_component(_out_dir "${_out}" DIRECTORY)

  add_custom_command(
    OUTPUT  "${_out}"
    COMMAND "${CMAKE_COMMAND}" -E make_directory "${_out_dir}"
    COMMAND "${JWASM_EXECUTABLE}" -mz -Zm -Fo "${_out}" "${_src}"
    DEPENDS "${_src}"
    COMMENT "汇编 ${_rel}"
    VERBATIM)

  # 每个源文件一个独立目标，便于只重建某一章
  string(REPLACE "/" "_" _target "${_base}")
  add_custom_target("asm_${_target}" DEPENDS "${_out}")

  list(APPEND _asm_outputs "${_out}")
endforeach()

add_custom_target(asm_all ALL DEPENDS ${_asm_outputs})
message(STATUS "待汇编源文件: ${_asm_count} 个 -> ${ASM_BIN_DIR}")

# ---------------------------------------------------------------------
# 4) 运行时冒烟测试：在 DOSBox 里跑 ci_smoke.exe
# ---------------------------------------------------------------------
if(ASM_ENABLE_RUN_TEST)
  find_program(DOSBOX_EXECUTABLE NAMES dosbox DOSBox dosbox-staging dosbox-x)
  # Windows 上 `choco install dosbox` 不会生成 PATH 里的 shim，
  # 真正的可执行文件在 "C:\Program Files (x86)\DOSBox-0.74-3\DOSBox.exe"，
  # 这里按安装目录再兜底找一次。
  if(NOT DOSBOX_EXECUTABLE AND WIN32)
    file(GLOB _dosbox_candidates
      "$ENV{ProgramFiles\(x86\)}/DOSBox*/DOSBox.exe"
      "$ENV{ProgramW6432}/DOSBox*/DOSBox.exe"
      "$ENV{ProgramFiles}/DOSBox*/DOSBox.exe")
    if(_dosbox_candidates)
      list(GET _dosbox_candidates 0 DOSBOX_EXECUTABLE)
    endif()
  endif()
  if(NOT DOSBOX_EXECUTABLE)
    message(WARNING "未找到 DOSBox，运行时测试已跳过（可用 -DASM_ENABLE_RUN_TEST=OFF 关掉本提示）")
  else()
    enable_testing()
    add_test(
      NAME dosbox-smoke
      COMMAND "${CMAKE_COMMAND}"
              "-DDOSBOX=${DOSBOX_EXECUTABLE}"
              "-DTEST_EXE=${ASM_BIN_DIR}/_ci/ci_smoke.exe"
              "-DWORK_DIR=${CMAKE_BINARY_DIR}/run"
              -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/RunDosboxSmoke.cmake")
    set_tests_properties(dosbox-smoke PROPERTIES TIMEOUT 120 LABELS run)
    message(STATUS "运行时测试: ${DOSBOX_EXECUTABLE} -> dosbox-smoke")
  endif()
endif()
