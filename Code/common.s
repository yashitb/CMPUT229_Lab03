#
# CMPUT 229 Public Materials License
# Version 1.0
#
# Copyright 2025 University of Alberta
# Copyright 2025 Max Leontiev
#
# This software is distributed to students in the course
# CMPUT 229 - Computer Organization and Architecture I at the University of
# Alberta, Canada.
#
# Redistribution and use in source and binary forms, with or without
# modification, are permitted provided that the following conditions are met:
#
# 1. Redistributions of source code must retain the above copyright notice,
#    this list of conditions and the disclaimer below in the documentation
#    and/or other materials provided with the distribution.
#
# 2. Neither the name of the copyright holder nor the names of its
#    contributors may be used to endorse or promote products derived from this
#    software without specific prior written permission.
#
# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
# AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
# IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
# ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
# LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
# CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
# SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
# INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
# CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
# ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
# POSSIBILITY OF SUCH DAMAGE.
#
# -----------------------------------------------------------------------------
# Lab - Cache Simulator
#
# Author: Max Leontiev
# Date: May 22, 2025
#
# This file provides functions to read and parse input files for the
# cacheSimulator lab. It also provides helper functions that your solution must
# call for printing the required output, as well as helper functions for getting
# the tag, index, and offset of an address.
# -----------------------------------------------------------------------------
#

.data

# File data
_input_stream: .space 8192 # Space for the input file
_file_error_msg: .asciz "ERROR: Couldn't open specified file.\n"
_read_error_msg: .asciz "ERROR: Failed to read input from specified file.\n"

# requests array needs 4*(500*2) bytes of space
.align 2
REQUESTS: .space 4000

# tags array needs 4*(512*2) bytes of space
.align 2
TAGS: .space 4096

# meta_bytes array needs 512 bytes of space
META_BYTES: .space 512

# Number of tag, index, offset bits
NUM_TAG_BITS: .word 0
NUM_INDEX_BITS: .word 0
NUM_OFFSET_BITS: .word 0

# Hit logging
_logHit_msg1: .asciz "Hit, valid block "
_logHit_msg2: .asciz " with tag "
_logHit_msg3: .asciz " (offset: "
_logHit_msg4: .asciz ") found in set "
_logHit_msg5: .asciz ".\n"

# Miss logging
_logMiss_msg1: .asciz "Miss, no valid block with tag "
_logMiss_msg2: .asciz " (offset: "
_logMiss_msg3: .asciz ") found in set "
_logMiss_msg4: .asciz ". Replacing block "
_logMiss_msg5: .asciz " (had tag "
_logMiss_msg6: .asciz ")"
_logMiss_msg7: .asciz ". Writing back block "
_logMiss_msg8: .asciz ".\n" # this is printed after msg6 if no write-back

# Hit rate logging
_logHitRate_msg1: .asciz "Number of hits: "
_logHitRate_msg2: .asciz "\nNumber of misses: "
_logHitRate_msg3: .asciz "\nHit rate: "
_logHitRate_msg4: .asciz "%\n"

.text

_main:
  # read the input file
  # a1 is the first command line argument (the input file path)
  mv a0, a1 # a0 <- input file path
  jal readInput
  # a0 is now N, the number of requests to memory in the input

  # call the student solution
  # a0 is already set correctly
  jal simulateCache
  # a0 now contains the total number of hits
  # a1 now contains the total number of misses

  # call logHitRate (a0 and a1 are already set correctly)
  jal logHitRate

  # exit with no errors
  li a7, 10 # Exit syscall
  ecall

# -----------------------------------------------------------------------------
# readInput:
#
# Reads the input file and initializes the requests array.
# Sets the NUM_TAG_BITS, NUM_INDEX_BITS, and NUM_OFFSET_BITS global variables
# based on the input. Zero-initializes the appropriate amount of space in the
# tags and meta_bytes arrays.
#
# Args:
#   a0: the input file path
#
# Returns:
#   a0: N, the number of requests to memory in the input
#
# Register Usage:
#   t0: used for setting global variables and indexing TAGS when zero-initializing
#   t1: pointer to current element of tags array
#   t2: pointer to current element of meta_bytes array
#   s0: N, the number of requests to memory in the input
#   s1: S, the number of sets in the cache
#   s2: pointer to current element of requests array
#   s3: address of (N + 1)th element of requests array for terminating condition
# -----------------------------------------------------------------------------
readInput:
  # save registers
  addi sp, sp, -20
  sw ra, 16(sp)
  sw s0, 12(sp)
  sw s1, 8(sp)
  sw s2, 4(sp)
  sw s3, 0(sp)

  # get the file descriptor
  lw a0, 0(a0)
  li a1, 0 # read only file
  li a7, 1024 # ecall for file IO
  ecall
  # a0 < 0 if there is an error
  bltz a0, _file_error # OK to branch instead of jal because _file_error will kill program

  # read the file
  la a1, _input_stream # Buffer to write to
  li a2, 8192 # Max character to write
  li a7, 63 # Read characters syscall
  ecall

  # get rid of DOS line terminators
  la a0, _input_stream
  jal _kill_cr

  # read N
  la a0, _input_stream
  jal readInt
  # a0 now contains the address of the next character after the int
  # a1 now contains N
  mv s0, a1 # s0 <- N

  # read S
  # a0 is already set correctly
  jal readInt
  # a0 now contains the address of the next character after the int
  # a1 now contains S
  mv s1, a1 # s1 <- S

  # read number of tag bits
  # a0 is already set correctly
  jal readInt
  # a0 now contains the address of the next character after the int
  # a1 now contains the number of tag bits
  la t0, NUM_TAG_BITS
  sw a1, 0(t0)

  # read number of index bits
  # a0 is already set correctly
  jal readInt
  # a0 now contains the address of the next character after the int
  # a1 now contains the number of index bits
  la t0, NUM_INDEX_BITS
  sw a1, 0(t0)

  # read number of offset bits
  # a0 is already set correctly
  jal readInt
  # a0 now contains the address of the next character after the int
  # a1 now contains the number of offset bits
  la t0, NUM_OFFSET_BITS
  sw a1, 0(t0)

  # initialize pointer to base of requests array
  la s2, REQUESTS

  # stop when pointer is at REQUESTS + 8*N
  slli s3, s0, 3 # s3 <- 8*N
  add s3, s2, s3 # s3 <- address(REQUESTS) + 8*N

  # loop to read each request
  readInput_readMemRequestsLoop:
    # a0 is already set correctly
    jal readMemRequest
    # a0 is now the address of the next character after the request
    # a1 is now 0 if request is a load, 1 if it is a store
    # a2 is address of the request

    # store whether request is load or store
    sw a1, 0(s2)
    # store the address of the request
    sw a2, 4(s2)

    # increment pointer
    addi s2, s2, 8

    # keep looping as long as pointer < REQUESTS + 8*N
    blt s2, s3, readInput_readMemRequestsLoop

  # initialize index to 0
  mv t0, zero

  # initialize tags array pointer to base of tags array
  la t1, TAGS

  # initialize meta_bytes array pointer to base of meta_bytes array
  la t2, META_BYTES

  # initialize the first S elements of the tags array to 0
  # and initialize the first S elements of the meta_bytes array to 0
  # S >= 1 so we can begin looping right away
  readInput_zeroInitCacheLoop:
    # set block 0 tag and block 1 tag to zero
    sw zero, 0(t1)
    sw zero, 4(t1)

    # set meta byte to zero
    sb zero, 0(t2)

    # increment index
    addi t0, t0, 1

    # increment tags array pointer
    addi t1, t1, 8

    # increment meta_bytes array pointer
    addi t2, t2, 1

    # keep looping if index < S
    blt t0, s1, readInput_zeroInitCacheLoop

  # set return value
  mv a0, s0 # a0 <- N

  # restore registers
  lw ra, 16(sp)
  lw s0, 12(sp)
  lw s1, 8(sp)
  lw s2, 4(sp)
  lw s3, 0(sp)
  addi sp, sp, 20
  ret

# -----------------------------------------------------------------------------
# readMemRequest:
#
# Reads in a single line of input (either 'l address' or 's address').
# For example, 'l 0x4C269D66' or 's 0x49E526BF'.
#
# Args:
#   a0: pointer to the input string
#
# Returns:
#   a0: pointer to the character immediately after the end of the
#       line of input
#   a1: 0 if request is a load, 1 if request is a store
#   a2: address of the request
#
# Register Usage:
#   t0: l char
#   t1: s char
#   t2: char being read
#   s0: stores a1 return value (0 if request is a load, 1 if request is a store)
# -----------------------------------------------------------------------------
readMemRequest:
  # save registers
  addi sp, sp, -8
  sw ra, 4(sp)
  sw s0, 0(sp)

  # call skipWhitespace (a0 is already set correctly)
  jal skipWhitespace
  # a0 now points to the next non-whitespace character

  # read the 'l' or 's' character
  lbu t2, 0(a0)
  addi a0, a0, 1

  # if char is not 'l' or 's', exit with read error
  li t0, 0x6C # l char
  li t1, 0x73 # s char
  beq t2, t0, readMemRequest_load
  beq t2, t1, readMemRequest_store
  j _read_error # OK to jump instead of jal because _read_error will kill program

  readMemRequest_load:
    li s0, 0
    j readMemRequest_join
  readMemRequest_store:
    li s0, 1

  readMemRequest_join:
  # call skipWhitespace (a0 is already set correctly)
  jal skipWhitespace
  # a0 now points to the next non-whitespace character

  # call readHexAddress (a0 is already set correctly)
  jal readHexAddress
  # a0 now points to the next character
  # a1 contains the address value

  # a0 is already set correctly
  mv a2, a1 # set a2 to address value
  mv a1, s0 # set a1 to s0 value (0 if request is a load, 1 if request is a store)

  # restore registers
  lw ra, 4(sp)
  lw s0, 0(sp)
  addi sp, sp, 8
  ret

# -----------------------------------------------------------------------------
# readHexAddress:
#
# Reads in a single unsigned hexadecimal integer from a string.
# Expects a 32-bit (8 hex digit) integer beginning with '0x'.
# For example, 0x1B2E3E4F.
#
# Args:
#   a0: pointer to a string
#
# Returns:
#   a0: pointer to the character immediately after the end of the
#       hexadecimal that was read
#   a1: the integer that was read
#
# Register Usage:
#   t0: the char being read
#   t1: used for char comparisons
#   t2: maximum pointer value for looping over chars
# -----------------------------------------------------------------------------
readHexAddress:
  # read the '0' char
  lbu t0, 0(a0)
  addi a0, a0, 1

  # if char is not '0', exit with read error
  li t1, 0x30 # 0 char
  bne t0, t1, _read_error # OK to branch instead of jal because _read_error will kill program

  # read the 'x' char
  lbu t0, 0(a0)
  addi a0, a0, 1

  # if char is not 'x', exit with read error
  li t1, 0x78 # x char
  bne t0, t1, _read_error # OK to branch instead of jal because _read_error will kill program

  # initialize result to 0
  mv a1, zero

  # stop when pointer is at a0 + 8
  addi t2, a0, 8

  readHexAddressLoop:
    # load digit
    lbu t0, 0(a0)

    # shift integer 4 bits left
    slli a1, a1, 4

    # if char code is not in range [0x30, 0x39], it is not 0-9
    li t1, 0x30 # '0' char
    bltu t0, t1, _read_error # char code too small
    # OK to branch instead of jal because _read_error will kill program

    # if char code is too big to be a number, it may still be a letter
    li t1, 0x39 # '9' char
    bgtu t0, t1, readHexAddressLoop_digitIsNotNumber

    readHexAddressLoop_digitIsNumber:
      # digit is 0-9, so convert to numeric value and add to the result
      addi t0, t0, -48
      add a1, a1, t0
      j readHexAddressLoop_continue

    readHexAddressLoop_digitIsNotNumber:
      # if char code is not in range [0x41, 0x46], it is not A-F
      li t1, 0x41 # 'A' char
      bltu t0, t1, _read_error # char code too small
      # OK to branch instead of jal because _read_error will kill program

      li t1, 0x46 # 'F' char
      bgtu t0, t1, _read_error # char code too big
      # OK to branch instead of jal because _read_error will kill program

      # digit is A-F, so convert to numeric value and add to the result
      addi t0, t0, -55
      add a1, a1, t0

    readHexAddressLoop_continue:
    # increment character pointer
    addi a0, a0, 1

    # keep looping as long as pointer < a0 + 8
    blt a0, t2, readHexAddressLoop

  ret

# -----------------------------------------------------------------------------
# readInt:
#
# Reads in a single integer from a string, skipping any leading whitespace
# Will continue reading until whitespace (newline or space).
#
# Args:
#   a0: pointer to a string
#
# Returns:
#   a0: pointer to the character immediately after the end of the
#       int that was read
#   a1: the integer that was read
#
# Register Usage:
#   t0: current char
#   t1: constant 10
#   t2: space char
# -----------------------------------------------------------------------------
readInt:
  li a1, 0
  li t1, 10 # both the base to multiply by and the newline char, nice!
  li t2, 0x20 # space
  addi a0, a0, -1
  readIntFirstDigit:
    # loop until you find a non-whitespace char
    addi a0, a0, 1
    lbu t0, 0(a0)
    beq t0, t2, readIntFirstDigit
    beq t0, t1, readIntFirstDigit
    beq t0, zero, readIntDone
  readIntLoop:
    lbu t0, 0(a0)
    beq t0, t2, readIntDone
    beq t0, t1, readIntDone
    beq t0, zero, readIntDone # null terminated
    mul a1, a1, t1
    addi t0, t0, -48
    add a1, a1, t0
    addi a0, a0, 1
    j readIntLoop
  readIntDone:
  ret

# -----------------------------------------------------------------------------
# skipWhitespace:
#
# Increments a pointer to a null-terminated string until a non-whitespace (space or newline)
# character is seen. Returns a pointer to the first non-whitespace character found.
#
# Args:
#   a0: Pointer to a string
#
# Returns:
#   a0: Pointer to the first non-whitespace character found
#
# Register Usage:
#   t0: current char
#   t1: newline char
#   t2: space char
# -----------------------------------------------------------------------------
skipWhitespace:
  li t1, 0x0a # newline char
  li t2, 0x20 # space char
  addi a0, a0, -1
  # loop until you find a non-whitespace char
  skipWhitespace_loop:
    addi a0, a0, 1
    lbu t0, 0(a0)
    beq t0, t1, skipWhitespace_loop
    beq t0, t2, skipWhitespace_loop
    beq t0, zero, skipWhitespace_done
  skipWhitespace_done:
  ret

# -----------------------------------------------------------------------------
# printTag:
#
# Prints a tag in binary format. RARS implements a PrintIntBinary syscall
# (call number 35), but it pads with 0s in order to print 32 bits.
# printTag prints exactly NUM_TAG_BITS bits, without any padding.
#
# Args:
#   a0: the lowest NUM_TAG_BITS bits of this argument contain the tag to be printed.
#       the remaining bits must be 0.
#
# Register Usage:
#   t0: holds a0
#   t1: value of NUM_TAG_BITS - 1
#   t2: tag bit mask
#   t3: current bit number (used to shift masked bit down to bit 0)
#   t4: used to get current tag bit and convert it to a char
# -----------------------------------------------------------------------------
printTag:
  mv t0, a0 # t0 <- tag
  lw t1, NUM_TAG_BITS # t1 <- NUM_TAG_BITS
  addi t1, t1, -1 # t1 <- NUM_TAG_BITS - 1

  # initialize bit mask
  li t2, 1 # t2 <- 1
  sll t2, t2, t1 # t2 <- 1 << (NUM_TAG_BITS - 1)

  # initialize bit number to NUM_TAG_BITS - 1
  mv t3, t1 # t3 <- NUM_TAG_BITS - 1

  li a7, 11 # PrintChar syscall

  # can begin looping immediately because NUM_TAG_BITS >= 1
  printTag_loop:
    # get next bit
    and t4, t0, t2 # t4 <- tag and (current bit mask)
    srl t4, t4, t3 # t4 <- (tag and (current bit mask)) >> (current bit number)

    # convert to char and print
    addi a0, t4, 48 # a0 <- 0x30 if bit is 0, 0x31 if bit is 1
    # a7 is already set correctly
    ecall

    # shift bit mask right
    srli t2, t2, 1 # t2 <- t2 >> 1

    # decrement bit number
    addi t3, t3, -1 # t3 <- t3 - 1

    # keep looping while bit number is >= 0
    bgez t3, printTag_loop
  ret

# -----------------------------------------------------------------------------
# logHitRate:
#
# Prints a line of information about the number of hits, the number of misses,
# and the hit rate as a percentage.
#
# Args:
#   a0: the number of hits
#   a1: the number of misses
#
# Register Usage:
#   t0-1: hold a0-1
#   t2:   total number of requests (num_hits + num_misses)
#   t3:   constant 100 for computing percentage
#   ft0:  num_hits as float
#   ft1:  num_misses as float
#   ft2:  total number of requests (num_hits + num_misses) as float
#   ft3:  constant 100 as float for computing percentage
# -----------------------------------------------------------------------------
logHitRate:
  # put arguments in temp registers
  # (no need to use s registers because ecalls preserve all registers,
  # including t registers)
  mv t0, a0 # t0 <- number of hits
  mv t1, a1 # t1 <- number of misses

  # print "Number of hits: "
  la a0, _logHitRate_msg1 # a0 <- pointer to _logHitRate_msg1 string
  li a7, 4 # PrintString syscall
  ecall

  # print number of hits (as an unsigned decimal integer)
  mv a0, t0 # a0 <- number of hits
  li a7, 36 # PrintIntUnsigned syscall
  ecall

  # print "\nNumber of misses: "
  la a0, _logHitRate_msg2 # a0 <- pointer to _logHitRate_msg2 string
  li a7, 4 # PrintString syscall
  ecall

  # print number of misses (as an unsigned decimal integer)
  mv a0, t1 # a0 <- number of misses
  li a7, 36 # PrintIntUnsigned syscall
  ecall

  # print "\nHit rate: "
  la a0, _logHitRate_msg3 # a0 <- pointer to _logHitRate_msg3 string
  li a7, 4 # PrintString syscall
  ecall

  # compute total number of requests (hits + misses)
  add t2, t0, t1 # t2 <- num_hits + num_misses

  # convert number of hits to float
  fcvt.s.w ft0, t0 # ft0 <- num_hits

  # convert total number of requests to float
  fcvt.s.w ft1, t2 # ft1 <- num_requests

  # divide number of hits by number of requests
  fdiv.s ft2, ft0, ft1 # ft2 <- num_hits / num_requests

  # multiply by 100 to get percentage and print the result (as a float)
  li t3, 100 # t3 <- 100
  fcvt.s.w ft3, t3 # ft3 <- 100
  fmul.s fa0, ft2, ft3 # fa0 <- (num_hits / num_requests) * 100
  li a7, 2 # PrintFloat syscall
  ecall

  # print "%\n"
  la a0, _logHitRate_msg4 # a0 <- pointer to _logHitRate_msg4 string
  li a7, 4 # PrintString syscall
  ecall

  ret

# -----------------------------------------------------------------------------
# logHit (helper):
#
# Prints a line of information about a request that resulted in a cache hit.
#
# The format of the logged line is:
#   Hit, valid block a3 with tag a0 (offset: a2) found in set a1.
#
# Args:
#   a0: the tag of the request
#   a1: the index of the request
#   a2: the offset of the request
#   a3: 0 if the hit is on block 0, 1 if the hit is on block 1
#
# Register Usage:
#   s0-3: store a0-3
# -----------------------------------------------------------------------------
logHit:
  # save registers
  addi sp, sp, -20
  sw ra, 16(sp)
  sw s0, 12(sp)
  sw s1, 8(sp)
  sw s2, 4(sp)
  sw s3, 0(sp)

  # save arguments (to preserve them across printTag function call)
  mv s0, a0 # s0 <- tag
  mv s1, a1 # s1 <- index
  mv s2, a2 # s2 <- offset
  mv s3, a3 # s3 <- 0 if the hit is on block 0, 1 if the hit is on block 1

  # print "Hit, valid block "
  la a0, _logHit_msg1 # a0 <- pointer to _logHit_msg1 string
  li a7, 4 # PrintString syscall
  ecall

  # print block number (as an unsigned decimal integer, 0 or 1)
  mv a0, s3 # a0 <- block number
  li a7, 36 # PrintIntUnsigned syscall
  ecall

  # print " with tag "
  la a0, _logHit_msg2 # a0 <- pointer to _logHit_msg2 string
  li a7, 4 # PrintString syscall
  ecall

  # print tag (in binary) by calling printTag
  mv a0, s0 # a0 <- tag
  jal printTag

  # print " (offset: "
  la a0, _logHit_msg3 # a0 <- pointer to _logHit_msg3 string
  li a7, 4 # PrintString syscall
  ecall

  # print offset (as an unsigned decimal integer)
  mv a0, s2 # a0 <- offset
  li a7, 36 # PrintIntUnsigned syscall
  ecall

  # print ") found in set "
  la a0, _logHit_msg4 # a0 <- pointer to _logHit_msg4 string
  li a7, 4 # PrintString syscall
  ecall

  # print index (as an unsigned decimal integer)
  mv a0, s1 # a0 <- index
  li a7, 36 # PrintIntUnsigned syscall
  ecall

  # print ")\n"
  la a0, _logHit_msg5 # a0 <- pointer to _logHit_msg5 string
  li a7, 4 # PrintString syscall
  ecall

  # restore registers
  lw ra, 16(sp)
  lw s0, 12(sp)
  lw s1, 8(sp)
  lw s2, 4(sp)
  lw s3, 0(sp)
  addi sp, sp, 20
  ret

# -----------------------------------------------------------------------------
# logMiss (helper):
#
# Prints a line of information about a request that resulted in a miss.
#
# If a write-back occurred, the format of the logged line is:
#   Miss, no valid block with tag a0 (offset: a2) found in set a1.
#   Replacing block a3 (had tag a4). Writing back block a3.
# If a write-back did not occur, the format of the logged line is:
#   Miss, no valid block with tag a0 (offset: a2) found in set a1.
#   Replacing block a3 (had tag a4).
#
# Args:
#   a0: the tag of the request
#   a1: the index of the request
#   a2: the offset of the request
#   a3: 0 if block 0 is being replaced, 1 if block 1 is being replaced
#   a4: the tag of the replaced block
#   a5: 0 if the request did not result in a write-back, 1 if the request
#       resulted in a write-back
#
# Register Usage:
#   s0-5: store a0-5
# -----------------------------------------------------------------------------
logMiss:
  # save registers
  addi sp, sp, -28
  sw ra, 24(sp)
  sw s0, 20(sp)
  sw s1, 16(sp)
  sw s2, 12(sp)
  sw s3, 8(sp)
  sw s4, 4(sp)
  sw s5, 0(sp)

  # save arguments (to preserve them across printTag function calls)
  mv s0, a0 # s0 <- tag
  mv s1, a1 # s1 <- index
  mv s2, a2 # s2 <- offset
  mv s3, a3 # s3 <- 0 if block 0 is being replaced, 1 if block 1 is being replaced
  mv s4, a4 # s4 <- the tag of the replaced block
  mv s5, a5 # s5 <- 0 if the request did not result in a write-back, 1 if the request
            #       resulted in a write-back

  # print "Miss, no valid block with tag "
  la a0, _logMiss_msg1 # a0 <- pointer to _logMiss_msg1 string
  li a7, 4 # PrintString syscall
  ecall

  # print tag (in binary) by calling printTag
  mv a0, s0 # a0 <- tag
  jal printTag

  # print " (offset: "
  la a0, _logMiss_msg2 # a0 <- pointer to _logMiss_msg2 string
  li a7, 4 # PrintString syscall
  ecall

  # print offset (as an unsigned decimal integer)
  mv a0, s2 # a0 <- offset
  li a7, 36 # PrintIntUnsigned syscall
  ecall

  # print ") found in set "
  la a0, _logMiss_msg3 # a0 <- pointer to _logMiss_msg3 string
  li a7, 4 # PrintString syscall
  ecall

  # print index (as an unsigned decimal integer)
  mv a0, s1 # a0 <- index
  li a7, 36 # PrintIntUnsigned syscall
  ecall

  # print ". Replacing block "
  la a0, _logMiss_msg4 # a0 <- pointer to _logMiss_msg1 string
  li a7, 4 # PrintString syscall
  ecall

  # print replaced block number (as an unsigned decimal integer, 0 or 1)
  mv a0, s3 # a0 <- replaced block number
  li a7, 36 # PrintIntUnsigned syscall
  ecall

  # print " (had tag "
  la a0, _logMiss_msg5 # a0 <- pointer to _logMiss_msg5 string
  li a7, 4 # PrintString syscall
  ecall

  # print the tag of the replaced block (in binary) by calling printTag
  mv a0, s4 # a0 <- the tag of the replaced block
  jal printTag

  # print ")"
  la a0, _logMiss_msg6 # a0 <- pointer to _logMiss_msg6 string
  li a7, 4 # PrintString syscall
  ecall

  # skip write-back logging if request did not result in a write-back
  beqz s5, logMiss_no_writeback
  # otherwise, log the write-back

  # print ". Writing back block "
  la a0, _logMiss_msg7 # a0 <- pointer to _logMiss_msg7 string
  li a7, 4 # PrintString syscall
  ecall

  # print replaced block number (as an unsigned decimal integer, 0 or 1)
  mv a0, s3 # a0 <- replaced block number
  li a7, 36 # PrintIntUnsigned syscall
  ecall

  logMiss_no_writeback:
  # print ".\n"
  la a0, _logMiss_msg8 # a0 <- pointer to _logMiss_msg8 string
  li a7, 4 # PrintString syscall
  ecall

  # restore registers
  lw ra, 24(sp)
  lw s0, 20(sp)
  lw s1, 16(sp)
  lw s2, 12(sp)
  lw s3, 8(sp)
  lw s4, 4(sp)
  lw s5, 0(sp)
  addi sp, sp, 28
  ret

# -----------------------------------------------------------------------------
# getTag (helper):
#
# Get the tag of an address.
#
# Args:
#   a0: address word
#
# Returns:
#   a0: a word containing the tag of the address. The least significant
#       NUM_TAG_BITS bits of this word are the value of the tag,
#       and the remaining bits in the word are 0.
#
# Register Usage:
#   t0: NUM_TAG_BITS value
#   t1: constant 32
#   t2: value of (32 - NUM_TAG_BITS)
# -----------------------------------------------------------------------------
getTag:
   lw t0, NUM_TAG_BITS # t0 <- NUM_TAG_BITS
   li t1, 32 # t1 <- 32
   sub t2, t1, t0 # t2 <- 32 - NUM_TAG_BITS
   srl a0, a0, t2 # a0 <- address >> (32 - NUM_TAG_BITS)
   ret

# -----------------------------------------------------------------------------
# getIndex (helper):
#
# Get the index of an address.
#
# Args:
#   a0: address word
#
# Returns:
#   a0: a word containing the index of the address. The least significant
#       NUM_INDEX_BITS bits of this word are the value of the index,
#       and the remaining bits in the word are 0.
#
# Register Usage:
#   t0: NUM_TAG_BITS value
#   t1: NUM_OFFSET_BITS value
#   t2: value of (32 - NUM_INDEX_BITS)
# -----------------------------------------------------------------------------
getIndex:
   lw t0, NUM_TAG_BITS # t0 <- NUM_TAG_BITS
   lw t1, NUM_OFFSET_BITS # t1 <- NUM_OFFSET_BITS
   add t2, t0, t1 # t2 <- NUM_TAG_BITS + NUM_OFFSET_BITS = (32 - NUM_INDEX_BITS)
   sll a0, a0, t0 # a0 <- address << NUM_TAG_BITS
   srl a0, a0, t2 # a0 <- (address << NUM_TAG_BITS) >> (32 - NUM_INDEX_BITS)
   ret

# -----------------------------------------------------------------------------
# getOffset (helper):
#
# Get the offset of an address.
#
# Args:
#   a0: address word
#
# Returns:
#   a0: a word containing the offset of the address. The least significant
#       NUM_OFFSET_BITS bits of this word are the value of the offset,
#       and the remaining bits in the word are 0.
#
# Register Usage:
#   t0: NUM_OFFSET_BITS value
#   t1: constant 32
#   t2: value of (32 - NUM_OFFSET_BITS)
# -----------------------------------------------------------------------------
getOffset:
   lw t0, NUM_OFFSET_BITS # t0 <- NUM_OFFSET_BITS
   li t1, 32 # t1 <- 32
   sub t2, t1, t0 # t2 <- 32 - NUM_OFFSET_BITS
   sll a0, a0, t2 # a0 <- address << (32 - NUM_OFFSET_BITS)
   srl a0, a0, t2 # a0 <- (address << (32 - NUM_OFFSET_BITS)) >> (32 - NUM_OFFSET_BITS)
   ret

# -----------------------------------------------------------------------------
# _kill_cr:
#
# Convert DOS-style line terminators to UNIX-style ones. The conversion is
# performed in place.
#
# Args:
#   a0: Pointer to a string
#
# Register Usage:
#   t0: Copy-to pointer
#   t1: Loader char
#   t6: 0x0d (for comparison)
# -----------------------------------------------------------------------------
_kill_cr:
  mv t0, a0
  addi t6, zero, 0x0d # t6 <- '\r'
  _kill_cr_loop:
    lbu t1, 0(a0) # read the next character
    sb t1, 0(t0) # copy the charcater
    beqz t1, _kill_cr_exit # exit if 0x00
    addi a0, a0, 1 # move to the next character
    beq t1, t6, _kill_cr_loop
    addi t0, t0, 1 # skip the '\r'
    j _kill_cr_loop
  _kill_cr_exit:
  ret

# -----------------------------------------------------------------------------
# _file_error:
#
# Prints a file error message and exit with error code 1.
# -----------------------------------------------------------------------------
_file_error:
  # print the error message
  la a0, _file_error_msg # file error message
  li a7, 4 # PrintString syscall
  ecall
  # exit with an error code
  li a0, 1 # error code 1
  li a7, 93 # Exit syscall
  ecall

# -----------------------------------------------------------------------------
# _read_error:
#
# Prints a read error message and exit with error code 1.
# -----------------------------------------------------------------------------
_read_error:
  # print the error message
  la a0, _read_error_msg # read error message
  li a7, 4 # PrintString syscall
  ecall
  # exit with an error code
  li a0, 1 # error code 1
  li a7, 93 # Exit syscall
  ecall
