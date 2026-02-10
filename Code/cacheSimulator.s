#
# CMPUT 229 Student Submission License
# Version 1.0
#
# Copyright 2025 <student name>
#
# Redistribution is forbidden in all circumstances. Use of this
# software without explicit authorization from the author or CMPUT 229
# Teaching Staff is prohibited.
#
# This software was produced as a solution for an assignment in the course
# CMPUT 229 - Computer Organization and Architecture I at the University of
# Alberta, Canada. This solution is confidential and remains confidential
# after it is submitted for grading.
#
# Copying any part of this solution without including this copyright notice
# is illegal.
#
# If any portion of this software is included in a solution submitted for
# grading at an educational institution, the submitter will be subject to
# the sanctions for plagiarism at that institution.
#
# If this software is found in any public website or public repository, the
# person finding it is kindly requested to immediately report, including
# the URL or other repository locating information, to the following email
# address:
#
#          cmput229@ualberta.ca
#
#------------------------------------------------------------------------------
# CCID: yashit	
# Lecture Section: B1
# Instructor: J. Nelson Amaral
# Lab Section: Thursday
# Teaching Assistant: 
#-----------------------------------------------------------------------------
#

.include "common.s"

.text

# -----------------------------------------------------------------------------
# simulateCache:
#
# Simulates a two-way set associative cache.
#
# simulateCache must loop over the requests array, calling simulateRequest
# for each request and counting the number of hits and misses that occur.
# simulateCache must return the total number of hits and the total number of
# misses.
#
# Args:
#   a0: N, the number of requests to memory in the input
#
# Returns:
#   a0: the total number of hits that occurred
#   a1: the total number of misses that occurred
#
# Register usage:
#   s0: loop counter (i)
#   s1: total hits
#   s2: total misses
#   s3: N (number of requests)
# -----------------------------------------------------------------------------
simulateCache:
    # so first of all we are storing the following into the stack memory
    # creating space for 4 that's why it's -20.
    addi sp, sp, -20
    sw s0, 0(sp)    
    sw s1, 4(sp)     # total hits
    sw s2, 8(sp)     	# total misses
    sw s3, 12(sp)    
    sw ra, 16(sp)    
    
    # Initialize the counters from zero
    li s0, 0         	
    li s1, 0         
    li s2, 0         
    mv s3, a0        
    
cache_reiter_req:  
    bge s0, s3, end_loop    # if i >= N, exit loop
    

    # so each request is of 8 bytes 
    la t0, REQUESTS         # load base address of an array
    slli t1, s0, 3          # t1 = i * 8 
    add a0, t0, t1          
    
    # Call simulateRequest with pointer to request
    jal simulateRequest
    
    # Check if it's hit then 1 otherwise it's miss (0)
    beq a0, zero, if_miss
    addi s1, s1, 1          # increment the hits
    j continue
    
if_miss:
    addi s2, s2, 1          # increment the misses
    
continue:
    addi s0, s0, 1       
    j cache_reiter_req      # jumping back to loop
    
end_loop:
    # Returning the values
    mv a0, s1               
    mv a1, s2               
    
    # now loading back the registers.
    lw s0, 0(sp)
    lw s1, 4(sp)
    lw s2, 8(sp)
    lw s3, 12(sp)
    lw ra, 16(sp)
    addi sp, sp, 20
    
    ret
# -----------------------------------------------------------------------------
# simulateRequest:
#
# Simulates a single request, given a pointer to a request in the REQUESTS
# array. First, simulateRequest must call getTag, getIndex, and getOffset to
# get the tag, index, and offset of the requested address.
#
# Then, simulateRequest must determine if the request is a hit or a miss by
# comparing the tag of the requested address with the tags of the valid blocks
# in the set at the index of the requested address. If block 0 is valid (the
# valid0 bit is 1) and the tag of block 0 matches the tag of the requested
# address, then there is a hit on block 0. Similarly, if block 1 is valid
# (the valid1 bit is 1) and the tag of block 1 matches the tag of the
# requested address, then there is a hit on block 1. Otherwise, the request
# results in a miss.
#
# If the request results in a hit, simulateRequest must call simulateHit and
# return 1. If the request results in a miss, simulateRequest must call
# simulateMiss and return 0.
#
# Args:
#   a0: pointer to a request in the requests array
#
# Returns:
#   a0: 1 if the request resulted in a hit, 0 if the request resulted in a miss
#
# Register usage:
#   s0: saved request pointer
#   s1: saved tag value
#   s2: saved index value
#   s3: saved offset value
#   s4: saved isStore flag (0=load, 1=store)
#   s5: saved address value
#   t0: temporary - pointer calculations for TAGS and META_BYTES
#   t1: temporary - offset calculations
#   t2: tag0 value from cache
#   t3: tag1 value from cache
#   t4: temporary - pointer to meta_bytes[index]
#   t5: meta_byte value
#   t6: temporary - extracted valid bits
# -----------------------------------------------------------------------------
simulateRequest:
    # again we are doing the same storing them in stack memory.
    addi sp, sp, -28
    sw s0, 0(sp)     # for request pointer
    sw s1, 4(sp)         # for tag
    sw s2, 8(sp)     # index
    sw s3, 12(sp) 	   # offset
    sw s4, 16(sp)  	  # isStore flag
    sw s5, 20(sp)    # address
    sw ra, 24(sp)    
    
    mv s0, a0        
    
    # Load request data
    lw s4, 0(s0)     # 0=load, 1=store
    lw s5, 4(s0)     # address
    
    # Get tag
    mv a0, s5
    jal getTag
    mv s1, a0        # saving tag
    
    # Get index
    mv a0, s5
    jal getIndex
    mv s2, a0      	  # saving index
    
    # Get offset
    mv a0, s5
    jal getOffset
    mv s3, a0        # saving offset
    
    # Accessing the cache arrays at index s2
    # Load tags[index]
    la t0, TAGS
    slli t1, s2, 3          
    add t0, t0, t1          
    lw t2, 0(t0)            # tag0
    lw t3, 4(t0)            	# tag1
    
    # Load meta_bytes[index]
    la t4, META_BYTES
    add t4, t4, s2          # t4 = address of meta_bytes[index]
    lbu t5, 0(t4) 
    

    andi t6, t5, 0x08       
    beqz t6, check_block1  	 # if not valid, check block 1
    beq t2, s1, hit_block0  #otherwise 0
    
check_block1:
    andi t6, t5, 0x02       
    beqz t6, miss          	 # if not valid, then it's a miss
    beq t3, s1, hit_block1  # otherwise 1
    
miss:
    # Calling the simulateMiss
    mv a0, s4               # isStore
    mv a1, s1           # tag
    mv a2, s2               # index
    mv a3, s3               # offset
    la a4, TAGS
    slli t1, s2, 3
    add a4, a4, t1        # pointer to tags[index]
    la a5, META_BYTES
    add a5, a5, s2          # pointer to meta_bytes[index]
    jal simulateMiss
    
    li a0, 0                		# return 0 (miss)
    j cleanup
    
hit_block0:
    # Call simulateHit for block 0
    mv a0, s4               
    mv a1, s1               
    mv a2, s2               
    mv a3, s3               
    la a4, META_BYTES
    add a4, a4, s2          
    li a5, 0                
    jal simulateHit
    
    li a0, 1                # return 1 (hit)
    j cleanup
    
hit_block1:
    # Call simulateHit for block 1
    mv a0, s4               # isStore
    mv a1, s1             # tag
    mv a2, s2                  # index
    mv a3, s3               # offset
    la a4, META_BYTES
    add a4, a4, s2          # pointer to meta_bytes[index]
    li a5, 1                # block 1
    jal simulateHit
    
    li a0, 1                # return 1 (hit)
    
cleanup:
    # Restore registers
    lw s0, 0(sp)
    lw s1, 4(sp)
    lw s2, 8(sp)
    lw s3, 12(sp)
    lw s4, 16(sp)
    lw s5, 20(sp)
    lw ra, 24(sp)
    addi sp, sp, 28
    
    ret

# -----------------------------------------------------------------------------
# simulateHit:
#
# Given the block that the hit occurred on (block 0 or block 1),
# simulateHit must set the LRU bit to the opposite block (if the hit was on
# block 0, the LRU bit should be set to 1; if the hit was on block 1, then the
# LRU bit should be set to 0).
#
# If the request was a load, the dirty bit of the requested block must be left
# unchanged. If the request was a store, then simulateHit must set the dirty
# bit of the requested block to 1.
#
# simulateHit must call logHit to print information about the hit.
#
# Args:
#   a0: 0 if the request is a load, 1 if the request is a store
#   a1: tag of the requested address
#   a2: index of the requested address
#   a3: offset of the requested address
#   a4: pointer to meta_bytes[index]
#   a5: 0 if the hit is on block 0, 1 if the hit is on block 1
#
# Register usage:
#   s0: saved meta_bytes pointer
#   s1: saved load/store flag (0=load, 1=store)
#   s2: saved tag value
#   s3: saved index value
#   s4: saved offset value
#   s5: saved block number (0 or 1)
#   t0: meta_byte value being modified
# -----------------------------------------------------------------------------

simulateHit:
    # Saving registers as above
    addi sp, sp, -28
    sw s0, 0(sp)     	# meta_bytes pointer
    sw s1, 4(sp)     # load/store flag
    sw s2, 8(sp)     		# tag
    sw s3, 12(sp)    # index
    sw s4, 16(sp)    	# offset
    sw s5, 20(sp)    # block number
    sw ra, 24(sp)
    
    # Saving the all arguments
    mv s1, a0        
    mv s2, a1        
    mv s3, a2        
    mv s4, a3        
    mv s0, a4        
    mv s5, a5        
    
    # Load current meta_byte
    lbu t0, 0(s0)
    
    # Updating the LRU bit
    beqz s5, hit_on_block0
    
    andi t0, t0, 0xEF       # clear bit 4
    j check_store
    
hit_on_block0:
    ori t0, t0, 0x10        # set bit 4
    
check_store:
    # Update dirty bit if it's a store
    beqz s1, save_meta      # if load, skip dirty bit update
    
    # It's a store - set dirty bit of the hit block
    beqz s5, set_dirty0
    
    # Set dirty1 (bit 0)
    ori t0, t0, 0x01
    j save_meta
    
set_dirty0:
    # Set dirty0 (bit 2)
    ori t0, t0, 0x04
    
save_meta:
    # Store updated meta_byte
    sb t0, 0(s0)
    
    # Call logHit with saved arguments
    mv a0, s2               # tag
    mv a1, s3              	 # index
    mv a2, s4               # offset
    mv a3, s5          # block number
    jal logHit
    
    # Restore registers
    lw s0, 0(sp)
    lw s1, 4(sp)
    lw s2, 8(sp)
    lw s3, 12(sp)
    lw s4, 16(sp)
    lw s5, 20(sp)
    lw ra, 24(sp)
    addi sp, sp, 28
    
    ret
# -----------------------------------------------------------------------------
# simulateMiss:
#
# simulateMiss must determine which block to replace by checking the LRU bit
# of the set (if the LRU bit is 0, replace block 0; if the LRU bit is 1,
# replace block 1). Then, simulateMiss must check the valid bit and dirty bit
# of the replaced block to determine if a write-back should occur (if the
# valid bit is 1 and the dirty bit is 1, then write-back; otherwise, don't
# write-back).
#
# simulateMiss must set the dirty bit of the replaced block to
# 0 if the request is a load or 1 if the request is a store.
#
# simulateMiss must call logMiss to print information about the miss and
# whether or not a write-back occurred.
#
# simulateMiss must replace the tag of the replaced block with the tag of the
# request, and set the valid bit of the replaced block to 1. Lastly,
# simulateMiss must update the LRU bit of the set to the non-replaced block
# (if block 0 was replaced, then the LRU bit should be set to 1; if block 1
# was replaced, then the LRU bit should be set to 0).
#
# Args:
#   a0: 0 if the request is a load, 1 if the request is a store
#   a1: tag of the requested address
#   a2: index of the requested address
#   a3: offset of the requested address
#   a4: pointer to tags[index]
#   a5: pointer to meta_bytes[index]
#
# Register usage:
#   s0: saved tags pointer
#   s1: saved meta_bytes pointer
#   s2: saved load/store flag (0=load, 1=store)
#   s3: saved tag value
#   s4: saved index value
#   s5: saved offset value
#   s6: block to replace (0 or 1)
#   t0: meta_byte value being modified
#   t1: LRU bit extracted
#   t2: valid bit extracted
#   t3: dirty bit extracted
#   t4: write-back flag (0 or non-zero)
#   t5: old tag value for logging
# -----------------------------------------------------------------------------
simulateMiss:
    # doing the same thing as above storing them in stack
    addi sp, sp, -32
    sw s0, 0(sp)     
    sw s1, 4(sp)     
    sw s2, 8(sp)     
    sw s3, 12(sp)    
    sw s4, 16(sp)    
    sw s5, 20(sp)    
    sw s6, 24(sp)    
    sw ra, 28(sp)
    
    #saving all the values in the registers as well 
    #And also we can use the addi for the same
    mv s0, a4        
    mv s1, a5       
    mv s2, a0       
    mv s3, a1        
    mv s4, a2        
    mv s5, a3        
    
    # Load meta_byte
    lbu t0, 0(s1)
    
    # checking which block to replace
    andi t1, t0, 0x10      
    srli t1, t1, 4          # shift to get 0 or 1
    mv s6, t1               # save block to replace
    
    # Check if write-back needed
    beqz t1, check_block0_writeback
    
    andi t2, t0, 0x02       # valid1 (bit 1)
    andi t3, t0, 0x01       # dirty1 (bit 0)
    and t4, t2, t3          
    srli t4, t4, 0          
    j get_old_tag
    
check_block0_writeback:
    andi t2, t0, 0x08       # valid0 (bit 3)
    andi t3, t0, 0x04       # dirty0 (bit 2)
    and t4, t2, t3          
    srli t4, t4, 2          
    
get_old_tag:
    beqz s6, get_tag0
    lw t5, 4(s0)            
    j update_block
    
get_tag0:
    lw t5, 0(s0)            
    
update_block:
    # Updated the replaced block
    beqz s6, replace_block0
    
    # Replaced block 1
    sw s3, 4(s0)            # store new tag in tags[index].tag1
    
    # Updated meta_byte
    ori t0, t0, 0x02        
    andi t0, t0, 0xFE       
    beqz s2, update_lru_for_block1
    ori t0, t0, 0x01        
    
update_lru_for_block1:
    # we have to set LRU = 0 (clear bit 4) - block 0 is now LRU
    andi t0, t0, 0xEF
    j save_and_log
    
replace_block0:
    # Replace block 0
    sw s3, 0(s0)            # store new tag in tags[index].tag0
    
    # Updating the meta_byte
    ori t0, t0, 0x08        
    andi t0, t0, 0xFB       
    beqz s2, update_lru_for_block0
    ori t0, t0, 0x04        
    
update_lru_for_block0:
    # we have to set LRU = 1 (set bit 4) - block 1 is now LRU
    ori t0, t0, 0x10
    
save_and_log:
    # Storing the updated meta_byte
    sb t0, 0(s1)
    
    # Calling the logMiss
    mv a0, s3               
    mv a1, s4               
    mv a2, s5               
    mv a3, s6               
    mv a4, t5               
    snez a5, t4             
    jal logMiss
    
    lw s0, 0(sp)
    lw s1, 4(sp)
    lw s2, 8(sp)
    lw s3, 12(sp)
    lw s4, 16(sp)
    lw s5, 20(sp)
    lw s6, 24(sp)
    lw ra, 28(sp)
    addi sp, sp, 32
    
    ret
 
