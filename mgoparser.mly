%{

  open Lexing
  open Mgoast

  exception Error

%}

%token <int64> INT
%token <string> IDENT
%token <string> STRING
%token PACKAGE IMPORT TYPE STRUCT FUNC RETURN VAR IF ELSE FOR NIL TRUE FALSE NEW
%token TINT TBOOL TSTRING
%token LPAR RPAR BEGIN END SEMI STAR COMMA DOT
%token PLUS MINUS DIV MOD
%token EQ NEQ LT LE GT GE
%token AND OR NOT
%token ASSIGN COLONEQ INC DEC
%token EOF

%left OR
%left AND
%left EQ NEQ LT LE GT GE
%left PLUS MINUS
%left STAR DIV MOD
%left DOT
%nonassoc NOT UMINUS


%start prog
%type <Mgoast.program> prog

%%

prog:
  | PACKAGE main=IDENT SEMI decls=list(decl) EOF
    { if main="main" then (false, decls) else raise Parsing.Parse_error }
  | PACKAGE main=IDENT SEMI IMPORT fmt=STRING SEMI decls=list(decl) EOF
    { if main="main" && fmt="fmt" then (true, decls) else raise Parsing.Parse_error } 
;

ident:
  id = IDENT { { loc = $startpos, $endpos; id = id } }
;

decl:
| TYPE id=ident STRUCT BEGIN fl=loption(fields) END SEMI
   { Struct { sname = id; fields = List.flatten fl; } }
| FUNC id=ident LPAR params=loption(args) RPAR ret=loption(ret_types) body=block SEMI
    { Fun { fname = id; params = List.flatten params; return = ret; body = body } }
;

mgotype:
  | STAR s=IDENT { TStruct(s) }
  | TINT         { TInt }
  | TBOOL        { TBool }
  | TSTRING      { TString }
;

ident_list:
| id=ident { [id] }
| id=ident COMMA idl=ident_list { id :: idl }
;

varstyp:
| ids=ident_list t=mgotype
    { List.map (fun id -> (id, t)) ids }
;

fields:
| xt=varstyp SEMI?              { [xt]      }
| xt=varstyp SEMI xtl = fields  { xt :: xtl }
;

args:
| xt=varstyp COMMA? { [xt] }
| xt=varstyp COMMA xtl = args   { xt :: xtl } 
;

ret_types:
| t=mgotype { [t] }
| LPAR l=types_list RPAR { l }
;

types_list:
| t=mgotype COMMA? { [t] }
| t=mgotype COMMA tl=types_list { t :: tl }
;

expr:
| e = expr_desc {  { eloc = $startpos, $endpos; edesc = e } }
;

call_args:
| { [] }
| l=expr_list { l }
;

expr_list:
| e=expr COMMA? { [e] }
| e=expr COMMA el=expr_list { e :: el }
;

expr_desc:
| n=INT { Int(n) }
| s=STRING { String(s) }
| TRUE         { Bool(true) }
| FALSE        { Bool(false) }
| NIL          { Nil }

| id=ident { Var(id) }
| e=expr DOT id=ident { Dot(e, id) }

| NEW LPAR t=IDENT RPAR { New(t) }

| id=ident LPAR args=call_args RPAR { Call(id, args) }

 | e=expr DOT p=ident LPAR args=call_args RPAR
    {
      match e.edesc with
      | Var v when v.id = "fmt" && p.id = "Print" -> Print(args)
      | _ -> raise Parsing.Parse_error
    } 

| MINUS e=expr %prec UMINUS { Unop(Opp, e) }    
| NOT e=expr { Unop(Not, e) }    
| e1=expr op=binop e2=expr { Binop(op, e1, e2) }

| LPAR e=expr_desc RPAR { e }
;

%inline binop:
| PLUS { Add } | MINUS { Sub } | STAR { Mul } | DIV { Div } | MOD { Rem }
| EQ { Eq } | NEQ { Neq } | LT { Lt } | LE { Le } | GT { Gt } | GE { Ge }
| AND { And } | OR { Or }
;

block:
| BEGIN l=loption(instrs_list) END { l }
;

instrs_list:
| i_func=instrs SEMI? { i_func [] }
| i_func=instrs SEMI il=instrs_list { i_func il }
;

instrs:
| i=instr_simple { fun il -> i :: il }

| i=instr_if { fun il -> i :: il }

| b=block { fun il -> { iloc = $startpos, $endpos; idesc=Block(b) } :: il }

| FOR e=expr b=block
    {
      fun il -> { iloc = $startpos, $endpos; idesc=For(e, b) } :: il 
    }
| FOR b=block
    {
      fun il -> { iloc = $startpos, $endpos; idesc=For({eloc = $startpos, $endpos; edesc=Bool(true)}, b) } :: il
    }
| FOR i1=for_init SEMI e=expr SEMI i2=instr_simple b=block
    { fun il ->
      let loop_body = b @ [i2] in
      let loop = { iloc = $startpos, $endpos; idesc=For(e, loop_body) } in
      i1 (loop :: il)
    }

| RETURN e=call_args
  {
    fun il -> { iloc = $startpos, $endpos; idesc=Return(e) } :: il
  }

| VAR vl=ident_list t=option(mgotype) eq=option(assign_part)
    { fun il -> 
      let seq_with_init = match eq with
        | None -> il
        | Some exprs -> 
            let targets = List.map (fun id -> {eloc=id.loc; edesc=Var id}) vl in
            { iloc = $startpos, $endpos; idesc=Set(targets, exprs) } :: il
      in
      [{ iloc = $startpos, $endpos; idesc=Vars(vl, t, seq_with_init) }]
    }
| d=short_decl { d }
;

instr_if: 
| IF e=expr b=block { { iloc = $startpos, $endpos; idesc=If(e, b, []) } }
| IF e=expr b1=block ELSE b2=block
    {
      { iloc = $startpos, $endpos; idesc=If(e, b1, b2) }
    }
| IF e=expr b1=block ELSE i=instr_if
    {
      { iloc = $startpos, $endpos; idesc=If(e, b1, [i]) }
    }
;

instr_simple:
| e=expr { { iloc = $startpos, $endpos; idesc=Expr(e) } }
| e=expr INC { { iloc = $startpos, $endpos; idesc=Inc(e) } }
| e=expr DEC { { iloc = $startpos, $endpos; idesc=Dec(e) } }
| vl=expr_list ASSIGN el=expr_list
    { { iloc = $startpos, $endpos; idesc=Set(vl, el) } }
;

short_decl:
| vl=expr_list COLONEQ el=expr_list
    { fun il ->
      let ids = List.map (fun e -> 
        match e.edesc with
        | Var id -> id  
        | _ -> raise Parsing.Parse_error 
      ) vl in
      let set_instr = { iloc = $startpos, $endpos; idesc=Set(vl, el) } in
      [{ iloc = $startpos, $endpos; idesc=Vars(ids, None, set_instr :: il) }]
    }
;

for_init:
| i=instr_simple { fun il -> i :: il } 
| d=short_decl   { d }                 
;

assign_part:
| ASSIGN l=expr_list { l }
;

