package layout

const (
	implementationLayer layer = iota
	edgeLayer
	typesLayer
	utilsLayer
)

const (
	mainMessage = "main packages go in cmd/<name>."
	codeMessage = "Code goes under pkgs/."

	edgeToImplementationMessage           = "Depend on the interface in pkgs/types and receive it through Deps."
	implementationToImplementationMessage = "Take it as an interface from pkgs/types. Only cmd/ wires concrete types."
	implementationToEdgeMessage           = "Implementations must not depend on edge packages. Move shared code to pkgs/types or pkgs/utils."
	foundationMessage                     = "This package must not depend on the rest of the app. Move the code that needs this import to the package that uses it."
)
