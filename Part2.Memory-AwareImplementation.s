.globl _start
.text
_start:
    li   s10, 8             # CHANGE SIZE HERE: 8, 32, 64, or 256
    la   t0, row_ptrs
    la   t1, matrix_data
    la   t2, sum_arr
    li   t3, 0
    slli t6, s10, 2

init_rows:
    bge  t3, s10, init_done
    sw   t1, 0(t0)
    sw   zero, 0(t2)

    li   t4, 0
    mv   t5, t1
init_cols:
    bge  t4, s10, next_init_row
    li   a4, 1
    sw   a4, 0(t5)
    addi t5, t5, 4
    addi t4, t4, 1
    j    init_cols

next_init_row:
    add  t1, t1, t6
    addi t0, t0, 4
    addi t2, t2, 4
    addi t3, t3, 1
    j    init_rows

init_done:
    la   a0, row_ptrs
    mv   a1, s10
    mv   a2, s10
    la   a3, sum_arr

    ebreak                  # PAUSE 1: Record starting Cycles & Stalls
    jal  ra, sum_columns
    ebreak                  # PAUSE 2: Record ending Cycles & Stalls
done:
    j    done

# ***REUSING do_add from step 1***
# do_add: adds two numbers WITHOUT using add/sub
# input : a0 = x, a1 = y
# output : a0 = x + y
# a1 = 1 if overflow occurs, otherwise = 0
# XOR gives the sum without carries, AND then shift-left gives the carries.
# repeat until there are no more carries left.

do_add:
    xor t3, t3, t3            # t3 = Initialize overflow flag to 0
add_loop:
    beq a1, zero, add_end      # no carries -> done
    and t0, a0, a1             # t0 = carry bits
    xor a0, a0, a1            # a0 = sum ignoring carries
    srli t1, t0, 31            # t1 = 1 if a carry fell off bit 31
    or t3, t3, t1            # if so, remember the overflow
    slli a1, t0, 1            # carries move one place left
    j add_loop                # repeat
add_end:
    or a1, t3, zero        # return overflow flag in a1
    ret   


# sum_columns (rows outside, columns inside)
# a0 = matrix (array of row pointers)
# a1 = nrow,  a2 = ncol,  a3 = address of sum array
# returns a0 = 1 if overflow occurs, otherwise = 0
# Saved registers used as variables:
# s0 = matrix   s1 = nrow   s2 = ncol   s3 = sum
# s4 = i (row)  s5 = k (column)
# s6 = matrix[i] pointer to the current row
# s7 = overflow flag
# s8 = matrix[i][k] element
# s9 = address of sum[k]

sum_columns:
    # save registers on the stack 
    addi sp, sp, -48
    sw ra, 44(sp)
    sw s0, 40(sp)
    sw s1, 36(sp)
    sw s2, 32(sp)
    sw s3, 28(sp)
    sw s4, 24(sp)
    sw s5, 20(sp)
    sw s6, 16(sp)
    sw s7, 12(sp)
    sw s8, 8(sp)
    sw s9, 4(sp)

    # copy arguments into saved registers
    or s0, a0, zero        # s0 = matrix
    or s1, a1, zero        # s1 = nrow
    or s2, a2, zero        # s2 = ncol
    or s3, a3, zero        # s3 = sum array
    xor s4, s4, s4          # i = 0
    xor s7, s7, s7          # overflow flag = 0

outer:                       # for (i = 0; i < nrow; i++)
    bge s4, s1, finish      # i >= nrow? rows done

    # find matrix[i] (pointer to row i), once per row
    slli t0, s4, 2           # t0 = i * 4 (word = 4 bytes)
    or a0, s0, zero        # a0 = matrix
    or a1, t0, zero        # a1 = i * 4
    jal ra, do_add          # a0 = address of matrix[i]
    lw s6, 0(a0)           # s6 = matrix[i]

    xor s5, s5, s5          # k = 0

inner:                       # for (k = 0; k < ncol; k++)
    bge s5, s2, next_row    # k >= ncol? this row is finished

    # get the element matrix[i][k]
    slli t0, s5, 2           # t0 = k * 4
    or a0, s6, zero        # a0 = row pointer
    or a1, t0, zero        # a1 = k * 4
    jal ra, do_add          # a0 = address of matrix[i][k]
    lw s8, 0(a0)           # s8 = matrix[i][k]

    # find the address of sum[k]
    slli t0, s5, 2           # t0 = k * 4
    or a0, s3, zero        # a0 = sum array
    or a1, t0, zero        # a1 = k * 4
    jal ra, do_add          # a0 = address of sum[k]
    or s9, a0, zero        # s9 = &sum[k] (keep it for the store)

    # sum[k] = sum[k] + matrix[i][k]
    lw a0, 0(s9)           # a0 = current sum[k]
    or a1, s8, zero        # a1 = element
    jal ra, do_add          # a0 = sum[k] + element
    sw a0, 0(s9)           # store the new value in sum[k]
    or s7, s7, a1          # keep overflow flag if one occurred

    # k = k + 1 
    ori t0, zero, 1         # t0 = 1
    or a0, s5, zero        # a0 = k
    or a1, t0, zero        # a1 = 1
    jal ra, do_add
    or s5, a0, zero        # k = result
    j inner               # next column

next_row:
    # i = i + 1 
    ori t0, zero, 1
    or a0, s4, zero
    or a1, t0, zero
    jal ra, do_add
    or s4, a0, zero        # i = result
    j outer               # next row

finish:
    or a0, s7, zero        # return the overflow flag
    # restore registers and return 
    lw ra, 44(sp)
    lw s0, 40(sp)
    lw s1, 36(sp)
    lw s2, 32(sp)
    lw s3, 28(sp)
    lw s4, 24(sp)
    lw s5, 20(sp)
    lw s6, 16(sp)
    lw s7, 12(sp)
    lw s8, 8(sp)
    lw s9, 4(sp)
    addi sp, sp, 48
    ret

.data
.align 2
row_ptrs:    .space 1024
sum_arr:     .space 1024
matrix_data: .space 262144
