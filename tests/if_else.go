package main

import "fmt"
// Teste if_else et if_else imbriques
// Résultat attendu : 110
func main() {
    a := 10
    b := 5

    // 1
    if a > b {
        if a != b { // 1
            fmt.Print(1)
        } else {
            fmt.Print(0)
        }
    } else {
        fmt.Print(0)
    }

    // 1
    if a >= b {
        if b < a { // 1
            fmt.Print(1)
        } else {
            fmt.Print(0)
        }
    } else {
        fmt.Print(0)
    }

    // 0
    if a == b {
        if a > b { // 0
            fmt.Print(1)
        } else {
            fmt.Print(0)
        }
    } else {
        fmt.Print(0)
    }
}
