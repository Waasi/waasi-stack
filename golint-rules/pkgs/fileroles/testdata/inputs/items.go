package inputs

type item struct{} // want `Move this type to types\.go\.`

func New() item { return item{} } // want `Move this function to new\.go\.`
