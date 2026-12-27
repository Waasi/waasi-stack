package handlers

type handler struct{} // want `Move this type to types\.go\.`

func New() handler { return handler{} } // want `Move this function to new\.go\.`
