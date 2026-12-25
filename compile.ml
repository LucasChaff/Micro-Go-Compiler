open Mgoast
open Mips

let string_table = Hashtbl.create 16

let get_string_label s =
  try Hashtbl.find string_table s
  with Not_found ->
    let l = Printf.sprintf "_str_%d" (Hashtbl.length string_table) in
    Hashtbl.add string_table s l;
    l

type gen_env = (string * int * typ) list

let get_var_info env id =
  try List.find (fun (n, _, _) -> n = id) env
  with Not_found -> failwith ("Variable non trouvee: " ^ id)

let get_var_offset env id =
  let (_, off, _) = get_var_info env id in 
  off

let get_expr_type env e senv = 
  match e.edesc with
  | String _ -> TString
  | Int _ | Binop _ | Unop _ -> TInt
  | Nil -> TInt 
  | New _ -> TInt 
  
  | Var(id) -> 
      let (_, _, t) = get_var_info env id.id in 
      t
      
  | Dot(_, field) ->
       let found = Typechecker.Env.fold (fun _ fields acc ->
        match acc with Some _ -> acc | None ->
          try 
            let (_, t, _) = List.find (fun (id, _, _) -> id.id = field.id) fields in
            Some t
          with Not_found -> None
       ) senv None in
       (match found with Some t -> t | None -> TInt)
  | Call(_, _) -> TInt 
  | _ -> TInt

let find_field_offset senv field_name =
  let found = Typechecker.Env.fold (fun _struct_name fields acc ->
    match acc with
    | Some _ -> acc 
    | None ->
        try 
          let (_, _, off) = List.find (fun (id, _, _) -> id.id = field_name) fields in
          Some off
        with Not_found -> None
  ) senv None 
  in
  match found with
  | Some off -> off
  | None -> failwith ("Champ inconnu lors de la compilation : " ^ field_name)


let get_struct_size senv struct_name =
  try
    let fields = Typechecker.Env.find struct_name senv in
    List.fold_left (fun mx (_, _, off) -> max mx (off + 4)) 0 fields
  with Not_found -> failwith ("Structure inconnue pour allocation : " ^ struct_name)


let new_label =
  let cpt = ref (-1) in
  fun () -> incr cpt; Printf.sprintf "_label_%i" !cpt


let rec compile_addr env e senv =
  match e.edesc with
  | Var(ident) ->
      let offset = get_var_offset env ident.id in
      addi t0 fp offset
  | Dot(e_ptr, field) ->
      tr_expr env e_ptr senv      
      @@ let offset = find_field_offset senv field.id in
         addi t0 t0 offset 
  | _ -> failwith "Pas une L-Value valide"

(* le résultat de l'expression est dans le registre $t0,
   la pile est utilisée pour les valeurs intermédiaires *)
and tr_expr env e senv = match e.edesc with
  | Int(n)  -> li t0 (Int64.to_int n)   (* on supposera que les constantes entières
                                           sont représentables sur 32 bits *)
  | String(s) ->  
    let l = get_string_label s in
    la t0 l
  | Bool(b) -> li t0 (if b then 1 else 0)
  | Nil -> li t0 0
  
  | Var(_) | Dot(_, _) -> 
    compile_addr env e senv 
      @@ lw t0 0 t0

  | New(struct_name) -> 
    let size = get_struct_size senv struct_name in
    li v0 9
    @@ li a0 size
    @@ syscall
    @@ move t0 v0

  | Binop(bop, e1, e2) ->
    let op = match bop with
      | Add -> add
      | Sub -> sub
      | Mul -> mul
      | Div -> div
      | Rem -> rem
      | Lt  -> slt
      | Le  -> sle
      | Gt  -> sgt
      | Ge  -> sge
      | Eq  -> seq
      | Neq -> sne
      | And -> and_
      | Or  -> or_
    in
    tr_expr env e2 senv 
    @@ push t0
    @@ tr_expr env e1 senv 
    @@ pop t1
    @@ op t0 t0 t1

  | Unop(Opp, e1) ->
    tr_expr env e1 senv 
    @@ neg t0 t0
  | Unop(Not, e1) ->
    tr_expr env e1 senv 
    @@ not_ t0 t0
  
  | Print(args) ->
    let rec print_args l = 
      match l with
      | [] -> nop
      | a :: ll ->
        tr_expr env a senv 
        @@ move a0 t0
        @@ (match get_expr_type env a senv with
            | TString -> li v0 4
            | _ -> li v0 1)
        @@ syscall
        @@ print_args ll
    in
    print_args args

  | Call(f, args) -> 
    let rec compile_args l =
      match l with
      | [] -> nop
      | arg :: ll -> tr_expr env arg senv 
      @@ push t0
      @@ compile_args ll
    in
    compile_args (List.rev args)
    @@ jal f.id
    @@ addi sp sp (4 * List.length args)



let rec tr_seq env stack_offset s senv = 
  match s with 
  | []   -> nop
  | i :: ss -> 
    match i.idesc with
    | Vars(ids, Some t, inner_seq) ->
      let (new_env, new_offset, code_alloc) = 
        List.fold_left (fun (e, off, code) id ->
          let current = off - 4 in
          let ee = (id.id, current, t) :: e in
          (ee, current, code @@ li t0 0 @@ push t0)
          ) (env, stack_offset, nop) ids
        in
      code_alloc @@ tr_seq new_env new_offset inner_seq senv

    | Vars(ids, None, inner_seq) ->
       let default_type = TInt in 
       let (new_env, new_offset, code_alloc) = 
        List.fold_left (fun (e, off, code) id ->
          let current = off - 4 in
          let ee = (id.id, current, default_type) :: e in
          (ee, current, code @@ li t0 0 @@ push t0)
          ) (env, stack_offset, nop) ids
        in
      code_alloc @@ tr_seq new_env new_offset inner_seq senv
    | _ -> tr_instr env stack_offset i senv @@ tr_seq env stack_offset ss senv

and tr_instr env stack_offset i senv = match i.idesc with 
  | If(c, s1, s2) ->
    let then_label = new_label()
    and end_label = new_label()
    in
    tr_expr env c senv
    @@ bnez t0 then_label
    @@ tr_seq env stack_offset s2 senv
    @@ b end_label
    @@ label then_label
    @@ tr_seq env stack_offset s1 senv
    @@ label end_label

  | For(c, s) ->
    let test_label = new_label()
    and code_label = new_label()
    in
    b test_label
    @@ label code_label
    @@ tr_seq env stack_offset s senv 
    @@ label test_label
    @@ tr_expr env c senv 
    @@ bnez t0 code_label

  | Expr(e) -> tr_expr env e senv 

  | Set(lvals, rvals) -> 
    let num_lvals = List.length lvals in
    let num_rvals = List.length rvals in
    if num_lvals = num_rvals then
      let rec compile_simple_assignment lrs =
        match lrs with
        | [] -> nop
        | (lval, rval) :: lrss ->
          tr_expr env rval senv 
          @@ push t0
          @@ compile_addr env lval senv
          @@ pop t1
          @@ sw t1 0 t0
          @@ compile_simple_assignment lrss
        in
        compile_simple_assignment (List.combine lvals rvals)
    else if num_rvals = 1 then
      tr_expr env (List.hd rvals) senv
      @@ push t0 
      @@ let code_dispatch = 
        List.fold_left (fun (acc_code, idx) lval ->
          let c = 
            lw t1 0(sp) 
            @@ lw t0 (idx * 4)(t1) 
            @@ push t0           
            @@ compile_addr env lval senv 
            @@ pop t1            
            @@ sw t1 0 t0        
          in
          (acc_code @@ c, idx + 1)
        ) (nop, 0) lvals
      in
      fst code_dispatch
      @@ addi sp sp 4 
    else
       failwith ("Cas d'affectation non géré")

  | Return(exprs) -> 
    (match exprs with
    | [] -> nop
    | [e] -> tr_expr env e senv 
    | _ -> 
      let len = List.length exprs in
      let size = len * 4 in
       
      li v0 9 @@ li a0 size @@ syscall 
      @@ move t1 v0   

      @@ let code_fill = 
        List.mapi (fun idx e -> 
            push t1
            @@ tr_expr env e senv
            @@ pop t1
            @@ sw t0 (idx * 4)(t1)
        ) exprs 
      in
      List.fold_left (@@) nop code_fill
      @@ pop t0
    )
    @@ move sp fp
    @@ lw fp 0(sp)
    @@ addi sp sp 4
    @@ lw ra 0(sp)
    @@ addi sp sp 4
    @@ jr ra

  | Inc e -> 
    compile_addr env e senv
    @@ lw t1 0 t0
    @@ addi t1 t1 1
    @@ sw t1 0 t0
  | Dec e -> 
    compile_addr env e senv
    @@ lw t1 0 t0
    @@ addi t1 t1 (-1)
    @@ sw t1 0 t0

  | Block b -> 
    tr_seq env stack_offset b senv
  
  | _ -> failwith ("Instruction non reconnue")


let tr_fun df senv =
  let (param_env, _) = 
      List.fold_left (fun (env, offset) (id, t) ->
        ((id.id, offset, t) :: env, offset + 4)
      ) ([], 8) df.params
      in

    label df.fname.id

    @@ addi sp sp (-4)
    @@ sw ra 0(sp)
    @@ addi sp sp (-4)
    @@ sw fp 0(sp)
    @@ move fp sp
    
    @@ tr_seq param_env 0 df.body senv

    @@ move sp fp
    @@ lw fp 0(sp)
    @@ addi sp sp 4
    @@ lw ra 0(sp)
    @@ addi sp sp 4
    @@ li v0 10      
    @@ syscall

let rec tr_ldecl p senv = 
  match p with
  | Fun p :: pp -> tr_fun p senv @@ tr_ldecl pp senv
  | _ :: pp -> tr_ldecl pp senv
  | [] -> nop

let tr_prog ld senv =  
  let text_code = tr_ldecl ld senv in

  let data_code = 
    Hashtbl.fold (fun s l acc -> 
      acc @@ label l @@ asciiz s
    ) string_table nop 
  in
  { text = text_code ; data = data_code }
