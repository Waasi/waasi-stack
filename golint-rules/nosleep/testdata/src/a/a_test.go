package a

import (
	"testing"
	"time"
)

func TestSleep(t *testing.T) {
	time.Sleep(time.Second) // want "don't use time.Sleep"
}
