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
  li   $t0, 0
  addi $sp, $sp, -4
  sw   $t0, 0($sp)
  addi $t0, $fp, -4
  lw   $t1, 0($sp)
  addi $sp, $sp, 4
  sw   $t1, 0($t0)
  b    _label_2
_label_3:
  addi $t0, $fp, -4
  lw   $t0, 0($t0)
  move $a0, $t0
  li   $v0, 1
  syscall
  addi $t0, $fp, -4
  lw   $t1, 0($t0)
  addi $t1, $t1, 1
  sw   $t1, 0($t0)
_label_2:
  li   $t0, 3
  addi $sp, $sp, -4
  sw   $t0, 0($sp)
  addi $t0, $fp, -4
  lw   $t0, 0($t0)
  lw   $t1, 0($sp)
  addi $sp, $sp, 4
  slt  $t0, $t0, $t1
  bnez $t0, _label_3
  li   $t0, 0
  addi $sp, $sp, -4
  sw   $t0, 0($sp)
  li   $t0, 0
  addi $sp, $sp, -4
  sw   $t0, 0($sp)
  addi $t0, $fp, -8
  lw   $t1, 0($sp)
  addi $sp, $sp, 4
  sw   $t1, 0($t0)
  b    _label_0
_label_1:
  addi $t0, $fp, -8
  lw   $t0, 0($t0)
  move $a0, $t0
  li   $v0, 1
  syscall
  addi $t0, $fp, -8
  lw   $t1, 0($t0)
  addi $t1, $t1, 1
  sw   $t1, 0($t0)
_label_0:
  li   $t0, 3
  addi $sp, $sp, -4
  sw   $t0, 0($sp)
  addi $t0, $fp, -8
  lw   $t0, 0($t0)
  lw   $t1, 0($sp)
  addi $sp, $sp, 4
  slt  $t0, $t0, $t1
  bnez $t0, _label_1
  move $sp, $fp
  lw   $fp, 0($sp)
  addi $sp, $sp, 4
  lw   $ra, 0($sp)
  addi $sp, $sp, 4
  li   $v0, 10
  syscall
.data
