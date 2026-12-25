package main
import "fmt";
//Echoue à l'execution du .s
// Fonction qui retourne deux valeurs distinctes
func calculs(a int, b int) (int, int) {
    return a + b, a - b;
}

// Résultat attendu : 60,40,10,4
func main() {
    // 1. Déclaration et Affectation Multiple (50, 10)
    var val1, val2 = calculs(50, 10); 
    
    // 60
    fmt.Print(val1);
    // 40
    fmt.Print(val2); 
    
    // 2. Affectation Multiple avec réaffectation (7, 3)
    val1, val2 = calculs(7, 3);
    
    // 10
    fmt.Print(val1);
    // 4
    fmt.Print(val2);
}