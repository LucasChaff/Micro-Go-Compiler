open Mgoast

exception Error of Mgoast.location * string
let error loc s = raise (Error (loc,s))

let type_error loc ty_actual ty_expected =
  error loc (Printf.sprintf "expected %s, got %s"
           (typ_to_string ty_expected) (typ_to_string ty_actual))

module Env = Map.Make(String)

(* 3 environnements pour stocker
     les variables avec leur type,
     les fonctions avec leur signature
     les structures avec leurs champs
*)
    
type tenv = typ Env.t
type fenv = (typ list * typ list) Env.t
type senv = (ident * typ * int) list Env.t

let dummy = "_"

let t_nil = TStruct "nil"

let add_env l tenv =
  List.fold_left (fun env (x, t) -> if x = dummy then env else Env.add x t env) tenv l

let prog (_, ld) =
  (* collecte les noms des fonctions et des structures sans les vérifier *)
  let (fenv,senv) =
    List.fold_left
      (fun (fenv,senv) d ->
        match d with 
        |Struct(s) ->
          if Env.mem s.sname.id senv then
            error s.sname.loc ("structure defined twice: " ^ s.sname.id);
          let fields_with_offsets = 
            let rec add_offsets current_offset l = 
              match l with
              | [] -> []
              | (id, t) :: ll -> 
                  (id, t, current_offset) :: add_offsets (current_offset + 4) ll
            in 
            add_offsets 0 s.fields 
          in
            (fenv, Env.add s.sname.id fields_with_offsets senv)
        | Fun(f)   -> 
          if Env.mem f.fname.id fenv then
            error f.fname.loc ("function defined twice: " ^ f.fname.id);
          let _ = List.fold_left (fun acc (id, _) ->
            if id.id = dummy then acc
            else if List.mem id.id acc then error id.loc ("parameter defined twice: " ^ id.id)
            else id.id :: acc  
          ) [] f.params in

          let param_types = List.map snd f.params in
          let return_types = f.return in

          (Env.add f.fname.id (param_types, return_types) fenv, senv)
      )
    (Env.empty, Env.empty) ld
  in
  let check_typ t loc = 
    match t with
    | TInt | TBool | TString -> ()
    | TStruct "nil" -> ()
    | TStruct s -> if not (Env.mem s senv) then error loc ("unknown structure type: " ^ s)
  in
  let check_fields lf = 
    let rec loop seen l =
      match l with
      | [] -> ()
      | (id, t, _) :: ll ->
        check_typ t id.loc;
        if List.mem id.id seen then
          error id.loc ("field defined twice: " ^ id.id)
        else
          loop (id.id :: seen) ll
    in
    loop [] lf
  in
  let rec check_expr e typ tenv =
    if e.edesc = Nil then 
      match typ with
    | TStruct _ -> ()
    | _ -> error e.eloc ("nil can only be used with structures")
    else let typ_e = type_expr e tenv in
    if typ_e <> typ then type_error e.eloc typ_e typ
  and type_expr e tenv = match e.edesc with
    | Int _  -> TInt
    | Bool _ -> TBool
    | String _ -> TString
    | Nil -> t_nil

    | Var id -> 
      begin try Env.find id.id tenv
            with Not_found -> error id.loc ("unbound variable: " ^ id.id)
      end
    
    | Unop (Opp, e1) -> 
      check_expr e1 TInt tenv;
      TInt
    | Unop (Not, e1) -> 
      check_expr e1 TBool tenv;
      TBool

    | Binop (op, e1, e2) -> 
      begin
        match op with
        | Add | Sub | Mul | Div | Rem -> 
          check_expr e1 TInt tenv;
          check_expr e2 TInt tenv;
          TInt
        | Lt | Le | Gt | Ge -> 
          check_expr e1 TInt tenv;
          check_expr e2 TInt tenv;
          TBool
        | And | Or -> 
          check_expr e1 TBool tenv;
          check_expr e2 TBool tenv;
          TBool
        | Eq | Neq -> 
          let t1 = type_expr e1 tenv in
          check_expr e2 t1 tenv;
          if t1 = t_nil then error e.eloc ("cannot compare nil with nil directly");
          TBool
      end
    
    | New n -> 
      if Env.mem n senv then TStruct n
      else error e.eloc ("unknown structure type: " ^ n)
    
    | Dot (e1, id) -> 
      let t1 = type_expr e1 tenv in
      begin match t1 with
      | TStruct s_name when s_name <> "nil" -> 
        let fields = try Env.find s_name senv
                     with Not_found -> error e1.eloc ("struct undefined: " ^ s_name) in
        begin try
          let (_, t_field, _) = List.find (fun (x, _, _) -> x.id = id.id) fields in
          t_field
        with Not_found -> error id.loc ("field: " ^ id.id ^ " unknown in struct: " ^ s_name)
        end
      | TStruct "nil" -> error e1.eloc ("cannot access field of nil")
      | _ -> error e1.eloc ("dot access except a structure")
      end
    
    | Call (f, args) -> 
      let (param_types, ret_types) = 
        try Env.find f.id fenv
        with Not_found -> error f.loc ("function: " ^ f.id ^ " is not defined")
      in
      if List.length args <> List.length param_types then
        error f.loc ("function: " ^ f.id ^ " expects: " ^ (string_of_int(List.length param_types)) ^ " arguments, and got: " ^ (string_of_int(List.length args)));
      List.iter2 (fun arg expected_t -> check_expr arg expected_t tenv) args param_types;
      begin match ret_types with
      | [t] -> t
      | [] -> error f.loc ("function used as expression return void")
      | _ -> error f.loc ("function returns multiple values, cannot be used as single expression")
      end
    
    | Print args -> 
      List.iter (fun arg -> 
        match arg.edesc with
        | Call (f, call_args) -> 
            let (param_types, ret_types) = 
              try Env.find f.id fenv
              with Not_found -> error f.loc ("function undefined: " ^ f.id)
            in
            if List.length call_args <> List.length param_types then
               error f.loc "wrong argument count in print call";
            List.iter2 (fun a expected -> check_expr a expected tenv) call_args param_types;
            List.iter (fun t -> 
              match t with
              | TInt | TBool | TString | TStruct _ -> () 
            ) ret_types
        | _ -> 
            let t = type_expr arg tenv in
            match t with
            | TInt | TBool | TString | TStruct _ -> ()
      ) args;
      t_nil 
  in

  let rec check_instr i ret tenv = match i.idesc with
    | Expr e -> let _ = type_expr e tenv in false 

    | Set (vars, exprs) -> 
      if List.length vars = List.length exprs then
        List.iter2 (fun lval rval -> 
          begin match lval.edesc with
            | Var _ | Dot _ -> ()
            | _ -> error lval.eloc ("invalid left hand side of assignment")
          end;
          let t_l = type_expr lval tenv in
          check_expr rval t_l tenv
        ) vars exprs
      else if List.length exprs = 1 then
        let expr = List.hd exprs in
        match expr.edesc with
        | Call (f, args) ->
             let (param_types, ret_types) = 
               try Env.find f.id fenv 
               with Not_found -> error f.loc ("function not defined: " ^ f.id) 
             in
             if List.length args <> List.length param_types then
               error f.loc "wrong argument count";
             List.iter2 (fun arg expected -> check_expr arg expected tenv) args param_types;
             if List.length vars <> List.length ret_types then
                error i.iloc "mismatch count in assignment (function returns different count)";
             List.iter2 (fun lval expected_type ->
                begin match lval.edesc with | Var _ | Dot _ -> () | _ -> error lval.eloc "invalid LHS" end;
                let t_l = type_expr lval tenv in
                if t_l <> expected_type then type_error lval.eloc t_l expected_type
             ) vars ret_types
        | _ -> error i.iloc "mismatch count in assignment"
      else 
        error i.iloc "mismatch count in assignment";
      false 
    
    | Inc e | Dec e -> 
      check_expr e TInt tenv; 
        begin match e.edesc with
        | Var _ | Dot _ -> () 
        | _ -> error e.eloc ("inc/dec require a variable")
        end;
      false 
        
    | If (cond, s1, s2) ->
      check_expr cond TBool tenv;
      let r1 = check_seq s1 ret tenv in 
      let r2 = check_seq s2 ret tenv in 
      r1 && r2 
      
    | For (cond, s) ->
      check_expr cond TBool tenv;
      let _ = check_seq s ret tenv in
      false 

    | Block s ->
      check_seq s ret tenv 
  
    | Vars (ids, oty, s) ->
      begin match oty with
      | Some t ->
        check_typ t i.iloc;
        let new_tenv = List.fold_left (fun env id -> Env.add id.id t env) tenv ids in
        check_seq s ret new_tenv 
      | None ->
        begin match s with
        | {idesc = Set (_, rvals); _} :: _ -> 
            if List.length ids = List.length rvals then
               let inferred_types = List.map (fun expr -> type_expr expr tenv) rvals in
               let new_tenv = List.fold_left2 (fun env id ty -> Env.add id.id ty env) tenv ids inferred_types in
               check_seq s ret new_tenv
            else if List.length rvals = 1 then
               let expr = List.hd rvals in
               match expr.edesc with
               | Call (f, args) ->
                   let (param_types, ret_types) = 
                      try Env.find f.id fenv 
                      with Not_found -> error f.loc ("function undefined: " ^ f.id) 
                   in
                   if List.length args <> List.length param_types then error f.loc "wrong arg count";
                   List.iter2 (fun arg exp -> check_expr arg exp tenv) args param_types;
                   if List.length ids <> List.length ret_types then 
                      error i.iloc "variable count mismatch with function return";
                   let new_tenv = List.fold_left2 (fun env id ty -> Env.add id.id ty env) tenv ids ret_types in
                   check_seq s ret new_tenv
               | _ -> error i.iloc "variable declaration mismatch count"
            else
               error i.iloc "variable declaration mismatch count"
        | _ -> error i.iloc ("variable declaration requires an explicit type or an initialization")
        end
      end

    | Return exprs ->
    if List.length exprs = List.length ret then
        List.iter2 (fun e expected_t -> 
          check_expr e expected_t tenv
        ) exprs ret
    else if List.length exprs = 1 then
        let e = List.hd exprs in
        match e.edesc with
        | Call (f, args) ->
            let (param_types, ret_types) = 
              try Env.find f.id fenv
              with Not_found -> error f.loc ("function undefined: " ^ f.id)
            in
            if List.length args <> List.length param_types then
               error f.loc "wrong argument count in call";
            List.iter2 (fun arg expected -> check_expr arg expected tenv) args param_types;
            if ret_types <> ret then
               error e.eloc "return types mismatch: function returns different types than expected";
            () 
        | _ -> error i.iloc "return count mismatch"
    else
        error i.iloc "return count mismatch";
    true

  and check_seq s ret tenv =
    match s with
    | [] -> false 
    | i :: rest ->
        let returns = check_instr i ret tenv in
        if returns then 
          let _ = check_seq rest ret tenv in 
          true
        else 
          check_seq rest ret tenv
  in
  
  let check_function f = 
    let params_as_strings = List.map (fun (param_ident, param_type) -> (param_ident.id, param_type)) f.params in
    let local_tenv = add_env params_as_strings Env.empty in

    let has_return = check_seq f.body f.return local_tenv in
    if f.return <> [] && not has_return then
       error f.fname.loc ("function " ^ f.fname.id ^ " might not return a value")
  in 

  Env.iter (fun _ lf -> check_fields lf) senv;
  List.iter (fun d -> 
    match d with 
    | Fun f -> check_function f
    | Struct _ -> ()
  ) ld;
  (ld, senv)