package main
import "fmt";

// Teste les portées
func main() {
    // 1. Portée de la fonction main (x = 100)
    var x = 100;

    // Affiche 100
    fmt.Print(x);

    // Appel à une fonction qui utilise un argument du même nom
    var result = testScope(x);

    // X dans main doit rester 100
    fmt.Print(x);


    // Resultat de la fonction doit être 50
    fmt.Print(result);
}

// Teste portées imbriquées
func testScope(x int) int {
    // (x = 100)
    var y = 2;
    var z int;
    
    // (y = 50)
    if (x > 50) {
        var y = 50; 
        
        z = x / y; // z = 2
        x = x + 1; // x devient 101 dans ce if
    } 
    return z * y; // 2 * 2 = 4
}