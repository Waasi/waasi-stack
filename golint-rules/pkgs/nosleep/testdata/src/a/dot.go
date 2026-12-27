package a

import . "time"

func dotImport() {
	Sleep(Second) // want "don't use time.Sleep"
}
