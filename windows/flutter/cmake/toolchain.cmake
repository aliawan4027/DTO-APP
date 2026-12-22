# Toolchain file for handling CMake policy compatibility
# This file ensures compatibility with older CMakeLists files like Firebase SDK

# Set minimum CMake version that understands range syntax
cmake_minimum_required(VERSION 3.5)

# Allow CMake to process cmake_minimum_required with range syntax (e.g., 3.5...3.28)
# This enables compatibility with Firebase's CMakeLists.txt
if(CMAKE_VERSION VERSION_GREATER_EQUAL 3.9)
  if(POLICY CMP0067)
    cmake_policy(SET CMP0067 NEW)
  endif()
endif()
