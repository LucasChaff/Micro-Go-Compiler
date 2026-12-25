package main;
import "fmt";

type Point struct { x int };
// Teste nil
// Résultat attendu: 0042
func main() {
    var p *Point = nil;
    var q = new(Point);
    q.x = 42;

    // Afficher nil (adresse) doit donner 0
    fmt.Print(p); 
    
    // Afficher nil == nil doit donner 1 (true)
    fmt.Print(p == nil); 

    fmt.Print(q.x);
    fmt.Print(p != q); // true (1)
};