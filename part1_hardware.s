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

# --- Part 1 Hardware-Add Implementation ---
sum_columns:
    li   t0, 0
    li   t3, 0

outer:
    bge  t0, a2, finish
    li   t2, 0
    li   t1, 0
    slli t6, t0, 2

inner:
    bge  t1, a1, store

    slli t4, t1, 2
    add  t4, a0, t4
    lw   t4, 0(t4)

    add  t4, t4, t6
    lw   t5, 0(t4)

    add  t4, t2, t5
    sltu t5, t4, t2
    or   t3, t3, t5
    mv   t2, t4

    addi t1, t1, 1
    j    inner

store:
    add  t4, a3, t6
    sw   t2, 0(t4)

    addi t0, t0, 1
    j    outer

finish:
    mv   a0, t3
    ret

.data
.align 2
row_ptrs:    .space 1024
sum_arr:     .space 1024
matrix_data: .space 262144
