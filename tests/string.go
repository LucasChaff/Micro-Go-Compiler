package main;
import "fmt";

type Info struct {
    version int;
    message string;
};

// Teste fmt.Print(var) quand var est string
// Résultat attendu: 1.0 - OK
func main() {
    var i = new(Info);
    i.version = 1;
    i.message = "OK";
    
    fmt.Print(i.version);
    fmt.Print(".0 - ");
    fmt.Print(i.message);
};