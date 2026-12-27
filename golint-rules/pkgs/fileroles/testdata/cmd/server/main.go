package main

type config struct{}

const name = "server"

var current config

func NewConfig() config { return current }

func main() {
	_ = name
	_ = NewConfig()
}
