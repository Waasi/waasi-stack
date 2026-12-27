package a

import (
	"time"
	clock "time"
)

type sleeper struct{}

func (sleeper) Sleep(time.Duration) {}

func flagged() {
	time.Sleep(time.Second)  // want "don't use time.Sleep"
	clock.Sleep(time.Second) // want "don't use time.Sleep"
	wait := time.Sleep       // want "don't use time.Sleep"
	wait(time.Second)
	<-time.After(time.Second)    // want "don't use a bare <-time.After"
	(<-clock.After(time.Second)) // want "don't use a bare <-time.After"
}

func allowed(done chan struct{}) {
	sleeper{}.Sleep(time.Second)
	<-done
	select {
	case <-done:
	case <-time.After(time.Second):
	}
	select {
	case <-done:
	case <-time.After(time.Second):
		<-time.After(time.Second) // want "don't use a bare <-time.After"
	}
	{
		time := sleeper{}
		time.Sleep(0)
	}
}
