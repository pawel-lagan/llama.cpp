@echo off
setlocal

set "SOURCE_DIR=C:\workspace\llama\llama.cpp"
set "BUILD_DIR=%SOURCE_DIR%\build-cuda-ada"
set "CUDA_ROOT=C:\Program Files\NVIDIA GPU Computing Toolkit\CUDA\v13.4"
set "MSVC_BIN=C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Tools\MSVC\14.41.34120\bin\Hostx64\x64"
set "VSDEVCMD=C:\Program Files\Microsoft Visual Studio\2022\Community\Common7\Tools\VsDevCmd.bat"
set "CMAKE=C:\Program Files\Microsoft Visual Studio\2022\Community\Common7\IDE\CommonExtensions\Microsoft\CMake\bin\cmake.exe"
set "NINJA=C:\Program Files\Microsoft Visual Studio\2022\Community\Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja\ninja.exe"

if not exist "%SOURCE_DIR%\CMakeLists.txt" goto source_missing
if not exist "%CUDA_ROOT%\bin\nvcc.exe" goto cuda_missing
if not exist "%MSVC_BIN%\cl.exe" goto msvc_missing
if not exist "%VSDEVCMD%" goto vs_missing
if not exist "%CMAKE%" goto cmake_missing
if not exist "%NINJA%" goto ninja_missing

tasklist /FI "IMAGENAME eq llama-server.exe" /NH | find /I "llama-server.exe" >nul
if not errorlevel 1 goto server_running

call "%VSDEVCMD%" -arch=x64 -host_arch=x64
if errorlevel 1 goto build_failed
set "PATH=%CUDA_ROOT%\bin;%PATH%"

"%CMAKE%" -S "%SOURCE_DIR%" -B "%BUILD_DIR%" -G Ninja ^
  -DCMAKE_MAKE_PROGRAM="%NINJA%" ^
  -DCMAKE_C_COMPILER="%MSVC_BIN%/cl.exe" ^
  -DCMAKE_CXX_COMPILER="%MSVC_BIN%/cl.exe" ^
  -DCMAKE_CUDA_COMPILER="%CUDA_ROOT%/bin/nvcc.exe" ^
  -DCMAKE_CUDA_ARCHITECTURES=89 ^
  -DCMAKE_BUILD_TYPE=Release ^
  -DGGML_CUDA=ON ^
  -DGGML_NATIVE=OFF ^
  -DLLAMA_BUILD_SERVER=ON ^
  -DLLAMA_BUILD_BORINGSSL=ON ^
  -DLLAMA_OPENSSL=OFF
if errorlevel 1 goto build_failed

"%CMAKE%" --build "%BUILD_DIR%" --config Release --parallel 12
if errorlevel 1 goto build_failed

echo Build succeeded. CUDA sm_89 and HTTPS support are enabled.
exit /b 0

:source_missing
echo Source directory not found: %SOURCE_DIR%
exit /b 1

:cuda_missing
echo CUDA Toolkit not found: %CUDA_ROOT%
exit /b 1

:vs_missing
echo Visual Studio Developer Command Prompt not found: %VSDEVCMD%
exit /b 1

:msvc_missing
echo MSVC compiler not found: %MSVC_BIN%\cl.exe
exit /b 1

:cmake_missing
echo CMake not found: %CMAKE%
exit /b 1

:ninja_missing
echo Ninja not found: %NINJA%
exit /b 1

:server_running
echo Stop llama-server.exe before building.
exit /b 1

:build_failed
echo Build failed. Review the CMake or compiler errors above.
exit /b 1
