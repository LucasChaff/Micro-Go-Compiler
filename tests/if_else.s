.text
main:
  addi $sp, $sp, -4
  sw   $ra, 0($sp)
  addi $sp, $sp, -4
  sw   $fp, 0($sp)
  move $fp, $sp
  li   $t0, 0
  addi $sp, $sp, -4
  sw   $t0, 0($sp)
  li   $t0, 10
  addi $sp, $sp, -4
  sw   $t0, 0($sp)
  addi $t0, $fp, -4
  lw   $t1, 0($sp)
  addi $sp, $sp, 4
  sw   $t1, 0($t0)
  li   $t0, 0
  addi $sp, $sp, -4
  sw   $t0, 0($sp)
  li   $t0, 5
  addi $sp, $sp, -4
  sw   $t0, 0($sp)
  addi $t0, $fp, -8
  lw   $t1, 0($sp)
  addi $sp, $sp, 4
  sw   $t1, 0($t0)
  addi $t0, $fp, -8
  lw   $t0, 0($t0)
  addi $sp, $sp, -4
  sw   $t0, 0($sp)
  addi $t0, $fp, -4
  lw   $t0, 0($t0)
  lw   $t1, 0($sp)
  addi $sp, $sp, 4
  sgt  $t0, $t0, $t1
  bnez $t0, _label_8
  li   $t0, 0
  move $a0, $t0
  li   $v0, 1
  syscall
  b    _label_9
_label_8:
  addi $t0, $fp, -8
  lw   $t0, 0($t0)
  addi $sp, $sp, -4
  sw   $t0, 0($sp)
  addi $t0, $fp, -4
  lw   $t0, 0($t0)
  lw   $t1, 0($sp)
  addi $sp, $sp, 4
  sne  $t0, $t0, $t1
  bnez $t0, _label_10
  li   $t0, 0
  move $a0, $t0
  li   $v0, 1
  syscall
  b    _label_11
_label_10:
  li   $t0, 1
  move $a0, $t0
  li   $v0, 1
  syscall
_label_11:
_label_9:
  addi $t0, $fp, -8
  lw   $t0, 0($t0)
  addi $sp, $sp, -4
  sw   $t0, 0($sp)
  addi $t0, $fp, -4
  lw   $t0, 0($t0)
  lw   $t1, 0($sp)
  addi $sp, $sp, 4
  sge  $t0, $t0, $t1
  bnez $t0, _label_4
  li   $t0, 0
  move $a0, $t0
  li   $v0, 1
  syscall
  b    _label_5
_label_4:
  addi $t0, $fp, -4
  lw   $t0, 0($t0)
  addi $sp, $sp, -4
  sw   $t0, 0($sp)
  addi $t0, $fp, -8
  lw   $t0, 0($t0)
  lw   $t1, 0($sp)
  addi $sp, $sp, 4
  slt  $t0, $t0, $t1
  bnez $t0, _label_6
  li   $t0, 0
  move $a0, $t0
  li   $v0, 1
  syscall
  b    _label_7
_label_6:
  li   $t0, 1
  move $a0, $t0
  li   $v0, 1
  syscall
_label_7:
_label_5:
  addi $t0, $fp, -8
  lw   $t0, 0($t0)
  addi $sp, $sp, -4
  sw   $t0, 0($sp)
  addi $t0, $fp, -4
  lw   $t0, 0($t0)
  lw   $t1, 0($sp)
  addi $sp, $sp, 4
  seq  $t0, $t0, $t1
  bnez $t0, _label_0
  li   $t0, 0
  move $a0, $t0
  li   $v0, 1
  syscall
  b    _label_1
_label_0:
  addi $t0, $fp, -8
  lw   $t0, 0($t0)
  addi $sp, $sp, -4
  sw   $t0, 0($sp)
  addi $t0, $fp, -4
  lw   $t0, 0($t0)
  lw   $t1, 0($sp)
  addi $sp, $sp, 4
  sgt  $t0, $t0, $t1
  bnez $t0, _label_2
  li   $t0, 0
  move $a0, $t0
  li   $v0, 1
  syscall
  b    _label_3
_label_2:
  li   $t0, 1
  move $a0, $t0
  li   $v0, 1
  syscall
_label_3:
_label_1:
  move $sp, $fp
  lw   $fp, 0($sp)
  addi $sp, $sp, 4
  lw   $ra, 0($sp)
  addi $sp, $sp, 4
  li   $v0, 10
  syscall
.data
