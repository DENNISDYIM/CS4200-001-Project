.globl _start
.text
_start:
    li   s10, 8             # CHANGE SIZE HERE: 8, 32, 64, or 256
    la   t0, row_ptrs       # t0 = base of row pointer array A
    la   t1, matrix_data    # t1 = start of raw matrix data
    la   t2, sum_arr        # t2 = base of sum array
    li   t3, 0              # r = 0
    slli t6, s10, 2         # row stride in bytes = N * 4

init_rows:
    bge  t3, s10, init_done
    sw   t1, 0(t0)          # A[r] = &matrix_data[r][0]
    sw   zero, 0(t2)        # sum[r] = 0 (required for Part 2)

    li   t4, 0              # c = 0
    mv   t5, t1             # pointer to current element
init_cols:
    bge  t4, s10, next_init_row
    li   a4, 1
    sw   a4, 0(t5)          # matrix[r][c] = 1
    addi t5, t5, 4
    addi t4, t4, 1
    j    init_cols

next_init_row:
    add  t1, t1, t6         # advance to next row
    addi t0, t0, 4          # advance row pointer slot
    addi t2, t2, 4          # advance sum slot
    addi t3, t3, 1
    j    init_rows

init_done:
    la   a0, row_ptrs       # matrix
    mv   a1, s10            # nrow = N
    mv   a2, s10            # ncol = N
    la   a3, sum_arr        # sum array

    ebreak                  # PAUSE 1: Record starting Cycles & Stalls
    jal  ra, sum_columns
    ebreak                  # PAUSE 2: Record ending Cycles & Stalls
done:
    j    done

# do_add: adds two numbers WITHOUT using add/sub
# input : a0 = x, a1 = y
# output : a0 = x + y
# a1 = 1 if overflow occurs, otherwise = 0
# XOR gives the sum without carries, AND then shift-left gives the carries.
# repeat until there are no more carries left.

do_add:
    xor  t3, t3, t3            # t3 = Initialize overflow flag to 0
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
    ret                      # a0 = sum


# sum_columns: sums each column of the matrix
# a0 = matrix (array of row pointers)
# a1 = nrow,  a2 = ncol,  a3 = address of sum array
# returns a0 = 1 if overflow occurs, else 0
# Saved registers used as variables:
# s0 = matrix,  s1 = nrow, s2 = ncol, s3 = sum
# s4 = i (column)  s5 = k (row)
# s6 = sum total   s7 = overflow flag

sum_columns:
    # save registers to stack (addi on sp is allowed)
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

    # save arguments registers
    or s0, a0, zero        # s0 = matrix
    or s1, a1, zero        # s1 = nrow
    or s2, a2, zero        # s2 = ncol
    or s3, a3, zero        # s3 = sum array
    xor s4, s4, s4          # i = 0
    xor s7, s7, s7          # overflow flag = 0

outer:                       # for (i = 0; i < ncol; i++)
    bge s4, s2, finish      # i >= ncol? exit
    xor s6, s6, s6          # total = 0 (this is sum[i] = 0)
    xor s5, s5, s5          # k = 0

inner:                       # for (k = 0; k < nrow; k++)
    bge s5, s1, store       # k >= nrow? column finished

    # find matrix[k] (the row pointer
    slli t0, s5, 2           # t0 = k * 4 (word = 4 bytes)
    or a0, s0, zero        # a0 = matrix
    or a1, t0, zero        # a1 = k * 4
    jal ra, do_add          # a0 = address of matrix[k]
    lw t1, 0(a0)           # t1 = matrix[k] (pointer to row k)

    # find matrix[k][i] 
    slli t0, s4, 2           # t0 = i * 4
    or a0, t1, zero        # a0 = row pointer
    or a1, t0, zero        # a1 = i * 4
    jal ra, do_add          # a0 = address of matrix[k][i]
    lw a1, 0(a0)           # a1 = element value

    # total = total + element 
    or a0, s6, zero        # a0 = running total
    jal ra, do_add          # a0 = total + element
    or s6, a0, zero        # save the new total
    or s7, s7, a1          # keep overflow flag if one occurred

    # k = k + 1 (using do_add)
    ori t0, zero, 1         # t0 = 1
    or a0, s5, zero        # a0 = k
    or a1, t0, zero        # a1 = 1
    jal ra, do_add
    or s5, a0, zero        # k = result
    j inner               # next row

store:                       # sum[i] = total
    slli t0, s4, 2           # t0 = i * 4
    or a0, s3, zero        # a0 = sum array
    or a1, t0, zero        # a1 = i * 4
    jal ra, do_add          # a0 = address of sum[i]
    sw s6, 0(a0)           # sum[i] = total

    # i = i + 1 
    ori t0, zero, 1
    or a0, s4, zero
    or a1, t0, zero
    jal ra, do_add
    or s4, a0, zero        # i = result
    j outer               # next column

finish:
    or a0, s7, zero        # return overflow flag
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
    addi sp, sp, 48
    ret

.data
.align 2
row_ptrs:    .space 1024        # up to 256 row pointers (256 * 4 B)
sum_arr:     .space 1024        # up to 256 column sums (256 * 4 B)
matrix_data: .space 262144      # up to 256x256 ints (65,536 * 4 B)
