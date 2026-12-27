package layout

const (
	implementationLayer layer = iota
	edgeLayer
	typesLayer
	modelsLayer
	utilsLayer
)

const (
	mainMessage         = "main packages go in cmd/<name>."
	codeMessage         = "Code goes under pkgs/. Only cmd/, types/ and the edge folders listed in -layout.edges go at the module root."
	typesAtRootMessage  = "Global types go in types/ at the module root, not under pkgs/."
	edgesAtRootMessage  = "Edge packages go at the module root, not under pkgs/. pkgs/ is for models, utils and implementations of external services."
	modelsInPkgsMessage = "Models go in pkgs/models, not at the module root."
	utilsInPkgsMessage  = "Utils go in pkgs/utils, not at the module root."

	edgeToImplementationMessage           = "Depend on the interface in types/ and receive it through Deps."
	implementationToImplementationMessage = "Take it as an interface from types/. Only cmd/ wires concrete types."
	implementationToEdgeMessage           = "Implementations must not depend on edge packages. Move shared code to pkgs/models or pkgs/utils."
	typesMessage                          = "types/ may only depend on pkgs/models. Move the code that needs this import to the package that uses it."
	modelsMessage                         = "pkgs/models may only depend on pkgs/utils. Move the code that needs this import to the package that uses it."
	utilsMessage                          = "pkgs/utils must not depend on the rest of the app. Move the code that needs this import to the package that uses it."
)
