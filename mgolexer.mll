{

  open Lexing
  open Mgoparser

  exception Error of string

  let last_token = ref EOF

  let keyword_or_ident =
  let h = Hashtbl.create 17 in
  List.iter (fun (s, k) -> Hashtbl.add h s k)
    [ "package",    PACKAGE;
      "import",     IMPORT;
      "type",       TYPE;      
      "struct",     STRUCT;
      "func",       FUNC;
      "return",     RETURN;
      "var",        VAR;
      "if",         IF;
      "else",       ELSE;
      "for",        FOR;
      "nil",        NIL;
      "true",       TRUE;
      "false",      FALSE;
      "new",        NEW;
      "int",        TINT;
      "bool",       TBOOL;
      "string",     TSTRING;      
    ] ;
  fun s ->
    try  Hashtbl.find h s
    with Not_found -> IDENT(s)


  let should_insert_semi tok =
  match tok with 
    | IDENT _ | INT _ | STRING _ 
    | TRUE | FALSE | NIL | RETURN 
    | INC | DEC | RPAR | END | TINT
    | TBOOL | TSTRING-> true
    | _ -> false
        
}

let digit = ['0'-'9']
let hexa = ['0'-'9' 'a'-'f' 'A'-'F']
let number = digit+ | ("0x"|"0X") hexa+
let alpha = ['a'-'z' 'A'-'Z' '_']
let ident = alpha (alpha | digit)*
let car = [' '-'!' '#'-'[' ']'-'~'] | '\\' ['\\' '"' 'n' 't']
let chaine = '"' car* '"'

  
rule next_token = parse
  | ['\n']            
    { 
      new_line lexbuf;
      if should_insert_semi !last_token then (
        last_token := SEMI;
        SEMI
      ) else ( 
        next_token lexbuf
      )
    }
  | [' ' '\t' '\r']+  { next_token lexbuf }

  | "/*"              { comment lexbuf; next_token lexbuf }
  | "//"              { comment_line lexbuf }

  | chaine as s  { STRING(String.sub s 1 (String.length s - 2)) }

  | number as n  { try INT(Int64.of_string n) 
                   with _ -> raise (Error "literal constant too large") }
  | ident as id  { keyword_or_ident id }

  | ";"  { SEMI }
  | "("  { LPAR }
  | ")"  { RPAR }
  | "{"  { BEGIN }
  | "}"  { END }
  | "*"  { STAR }
  | "."  { DOT }
  | ","  { COMMA}

  | "+"  { PLUS }
  | "-"  { MINUS }
  | "/"  { DIV }
  | "%"  { MOD }
  | "==" { EQ }
  | "!=" { NEQ }
  | "<"  { LT }
  | "<=" { LE }
  | ">"  { GT }
  | ">=" { GE }
  | "&&" { AND }
  | "||" { OR }
  | "!"  { NOT }

  | "="  { ASSIGN }
  | ":=" { COLONEQ }
  | "++" { INC }
  | "--" { DEC }

  | _    { raise (Error ("unknown character : " ^ lexeme lexbuf)) }
  | eof  
      {
        if should_insert_semi !last_token then (
          SEMI
        ) else (
          EOF
        )
      }
    

and comment = parse
  | '\n' { new_line lexbuf; comment lexbuf }
  | "*/" { () }
  | _    { comment lexbuf }
  | eof  { raise (Error "unterminated comment") }

and comment_line = parse
  | '\n' 
    { 
      new_line lexbuf;
      if should_insert_semi !last_token then (
        SEMI
      ) else (
          next_token lexbuf
      ) 
    }
  | _    { comment_line lexbuf }
  | eof  
    {
        if should_insert_semi !last_token then (
          SEMI
        ) else (
          EOF
        )
    }

{ 
  let token lexbuf = 
    let t = next_token lexbuf in
    last_token := t;
    t
}
