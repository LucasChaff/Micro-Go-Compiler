package main
import "fmt"

// Résultat attendu: 1010
func main() {
    var a = true;
    var b = false;

    // Test AND, OR, NOT
    fmt.Print(a || b); // true (1)
    fmt.Print(a && b); // false (0)
    fmt.Print(!b);     // true (1)
    fmt.Print(!a);     // false (0)
}