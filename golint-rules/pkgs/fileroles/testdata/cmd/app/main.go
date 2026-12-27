package main

type config struct{}

const name = "app"

var current config

func NewConfig() config { return current }

func main() {
	_ = name
	_ = NewConfig()
}
