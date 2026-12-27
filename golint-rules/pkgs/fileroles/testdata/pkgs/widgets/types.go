package widgets

type Widget struct{}

type (
	Alias       = Widget
	List[T any] []T
)

const inTypes = 1 // want `Move this const to constants\.go\.`
