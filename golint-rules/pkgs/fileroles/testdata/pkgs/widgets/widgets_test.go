package widgets

type fake struct{}

const fixture = 1

var shared = fake{}

func NewFake() fake { return shared }
