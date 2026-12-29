const { defineConfig, globalIgnores } = require("eslint/config");
const expo = require("eslint-config-expo/flat");
const prettier = require("eslint-config-prettier");
const query = require("@tanstack/eslint-plugin-query");
const a11y = require("@studyflash/eslint-plugin-react-native-a11y");
const tseslint = require("typescript-eslint");
const noComments = require("./eslint/rules/no-comments");
const queryKeysFromFactory = require("./eslint/rules/query-keys-from-factory");

const code = ["**/*.{js,jsx,ts,tsx}"];
const tests = ["**/*.test.{js,jsx,ts,tsx}", "**/__tests__/**"];
const maxFeatureDepth = 5;

const featureInternals = {
  regex: "^(@/|(\\.{1,2}/)+(src/)?)features/[^/]+/.+",
  message:
    "This is another feature's internal file. Import from `@/features/<feature>`, and export what you need from its index file.",
};

const routeImplementation = {
  regex: "^((@/|(\\.\\./)+)lib(/|$)|@tanstack/react-query$)",
  message:
    "Routes only render a screen. Move this into a screen or hook in `src/features/<feature>/` and import that.",
};

const leavesFeature = (depth) => ({
  regex: `^(\\.\\./){${depth}}`,
  message:
    "This leaves the feature. Import another feature from `@/features/<feature>`, and shared code from `@/components` or `@/lib`.",
});

const fetchOutsideClient = [
  "CallExpression[callee.name='fetch']",
  "CallExpression[callee.object.name=/^(globalThis|window|global)$/][callee.property.name='fetch']",
].map((selector) => ({
  selector,
  message:
    "Call the API through the client in `src/lib/api`, which adds the token and validates the response.",
}));

const mapInScrollView = {
  selector:
    "JSXElement[openingElement.name.name='ScrollView'] CallExpression[callee.property.name='map']",
  message:
    "This renders every item at once. Use a virtualized list, such as `FlatList`, instead of `.map()` in a `ScrollView`.",
};

const restrictImports = (files, patterns, ignores = []) => ({
  files,
  ignores,
  rules: { "no-restricted-imports": ["error", { patterns }] },
});

const featureFolders = Array.from({ length: maxFeatureDepth }, (_, index) =>
  restrictImports(
    [`src/features/*/${"*/".repeat(index)}*.{js,jsx,ts,tsx}`],
    [featureInternals, leavesFeature(index + 1)],
  ),
);

module.exports = defineConfig([
  globalIgnores([
    "dist/**",
    "example/**",
    "ios/**",
    "android/**",
    ".expo/**",
    "*-env.d.ts",
  ]),
  expo,
  tseslint.configs.recommended,
  query.configs["flat/recommended"],
  a11y.configs.flat.all,
  prettier,
  {
    files: code,
    plugins: {
      project: {
        rules: {
          "no-comments": noComments,
          "query-keys-from-factory": queryKeysFromFactory,
        },
      },
    },
    rules: {
      "project/query-keys-from-factory": "error",
      "react-hooks/rules-of-hooks": "error",
      "react-hooks/exhaustive-deps": "error",
      "react-native-a11y/has-accessibility-hint": "off",
      "no-restricted-syntax": ["error", ...fetchOutsideClient, mapInScrollView],
    },
  },
  {
    files: code,
    ignores: tests,
    rules: { "project/no-comments": "error" },
  },
  {
    files: ["src/lib/api/**"],
    rules: { "no-restricted-syntax": ["error", mapInScrollView] },
  },
  {
    files: ["**/*.js"],
    rules: { "@typescript-eslint/no-require-imports": "off" },
  },
  restrictImports(code, [featureInternals]),
  ...featureFolders,
  restrictImports(
    ["src/app/**"],
    [featureInternals, routeImplementation],
    ["src/app/**/_layout.*", "src/app/**/*+api.*"],
  ),
]);
