package main
import "fmt";

/*
* Ce fichier teste les hexa et les commentaires.
*/
func main() {
    // 1. Initialisation avec hexadécimal (0xA = 10, 0x1A = 26)
    var a = 0xA;
    var b = 0x1A;
    
    // 2. Opération utilisant des hexadécimaux
    var sum = a + b; // 10 + 26 = 36
    
    // 3. Constante hexadécimale en majuscule (0xFF = 255)
    var large = 0XFF; 
    
    // Test des résultats (36, 255)
    fmt.Print(sum);
    fmt.Print(large);
}