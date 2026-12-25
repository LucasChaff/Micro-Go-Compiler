package main
import "fmt";
// Echoue a l'execution du .s
// Fonction récursive simple : Calcule la somme de 1 à n
// Si n=5, fait 5 appels récursifs
func sumTo(n int) int {
    if (n <= 0) {
        return 0; 
    } else {
        var result = sumTo(n - 1); 
        return n + result;
    }
}

// Résultat attendu : 1 + 2 + 3 + 4 + 5 = 15
func main() {
    var final_sum = sumTo(5);
    
    fmt.Print("Somme de 1 a 5: ");
    fmt.Print(final_sum); 
    fmt.Print("\n");
}