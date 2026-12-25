package main;
import "fmt";
// Echoue a l'execution du .s
// Si n=7, cette fonction fait 7 appels récursifs
func countdown(n int) int {
    if (n == 0) {
        return 0;
    } else {
        var result = countdown(n-1); 
        return result + 1;
    };
};

// Résultat attendu: 7
func main() {
    var res = countdown(7);
    fmt.Print(res);
};