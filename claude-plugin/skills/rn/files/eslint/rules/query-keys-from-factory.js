const KEY_PROPERTIES = new Set(["queryKey", "mutationKey"]);
const KEY_FIRST_METHODS = new Set([
  "getQueryData",
  "setQueryData",
  "getQueryState",
  "getQueryDefaults",
  "setQueryDefaults",
  "getMutationDefaults",
  "setMutationDefaults",
]);
const TYPE_WRAPPERS = new Set([
  "TSAsExpression",
  "TSSatisfiesExpression",
  "TSNonNullExpression",
]);

function constantValue(identifier, sourceCode) {
  let scope = sourceCode.getScope(identifier);
  while (scope && !scope.set.has(identifier.name)) scope = scope.upper;
  const [definition] = scope?.set.get(identifier.name)?.defs ?? [];
  if (definition?.type !== "Variable") return null;
  if (definition.node.id.type !== "Identifier") return null;
  return definition.parent.kind === "const" ? definition.node.init : null;
}

function isInlineKey(node, sourceCode) {
  if (!node) return false;
  if (TYPE_WRAPPERS.has(node.type)) {
    return isInlineKey(node.expression, sourceCode);
  }
  switch (node.type) {
    case "ArrayExpression":
      return true;
    case "ConditionalExpression":
      return (
        isInlineKey(node.consequent, sourceCode) ||
        isInlineKey(node.alternate, sourceCode)
      );
    case "LogicalExpression":
      return (
        isInlineKey(node.left, sourceCode) ||
        isInlineKey(node.right, sourceCode)
      );
    case "Identifier":
      return isInlineKey(constantValue(node, sourceCode), sourceCode);
    default:
      return false;
  }
}

module.exports = {
  meta: {
    type: "suggestion",
    docs: { description: "require query keys to come from a key factory" },
    schema: [],
    messages: {
      inlineKey:
        'Inline query key: take it from the feature\'s key factory, so every query and invalidation uses the same key. Add it to the factory, such as `export const userKeys = { all: ["users"], detail: (id: string) => [...userKeys.all, id] }`, then use `userKeys.detail(id)` here.',
    },
  },
  create(context) {
    const { sourceCode } = context;
    const check = (key) => {
      if (isInlineKey(key, sourceCode)) {
        context.report({ node: key, messageId: "inlineKey" });
      }
    };
    return {
      "ObjectExpression > Property"(property) {
        const name = property.key.name ?? property.key.value;
        if (!property.computed && KEY_PROPERTIES.has(name)) {
          check(property.value);
        }
      },
      "CallExpression[callee.type='MemberExpression']"(call) {
        if (KEY_FIRST_METHODS.has(call.callee.property.name)) {
          check(call.arguments[0]);
        }
      },
    };
  },
};
