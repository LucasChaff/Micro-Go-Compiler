package main
import "fmt"

func main() {
    // boucle while-like
    i := 0
    for (i < 3) {
        fmt.Print(i)
        i++
    }

    
    // boucle infinie rompue
    // Fonctionne pour le parse et le typage mais à ne pas executer
    /*
    j := 0
    for {
        if j >= 3 {
        j++;
        }
        fmt.Print(j)
        j++
    }*/

    // boucle classique
    for k:=0; k < 3; k++ {
        fmt.Print(k)
    }
}
