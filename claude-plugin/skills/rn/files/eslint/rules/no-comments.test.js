const { RuleTester } = require("eslint");
const tsParser = require("typescript-eslint").parser;
const rule = require("./no-comments");

const tester = new RuleTester({
  languageOptions: {
    parser: tsParser,
    parserOptions: { ecmaFeatures: { jsx: true } },
  },
});

const errors = [{ messageId: "comment" }];

tester.run("no-comments", rule, {
  valid: [
    "const total = 1;",
    'const url = "https://example.com";',
    "// WHY: the API returns cents\nconst total = 1;",
    "/* WHY: the API returns cents */\nconst total = 1;",
    "// WHY: the API returns cents,\n// so we divide before showing it\nconst total = 1;",
    "const view = <View>{/* WHY: Android clips shadows */}</View>;",
    "// @ts-expect-error the library types miss this prop\nrun();",
    "// eslint-disable-next-line no-console\nrun();",
    "/* eslint-disable no-console */\nrun();",
    "run(); // eslint-disable-line no-console",
    "/* eslint no-console: off */\nrun();",
    '/* eslint "no-console": "off", eqeqeq: "error" */\nrun();',
    "/* global jest, expect */\nrun();",
    "/* globals $: readonly, window */\nrun();",
    "/* exported run -- the page calls it */\nfunction run() {}",
    "#!/usr/bin/env node\nrun();",
  ],
  invalid: [
    { code: "// adds one\nconst total = 1;", errors },
    { code: "const total = 1; // adds one", errors },
    { code: "/* adds one */\nconst total = 1;", errors },
    { code: "/** Adds one. */\nfunction add() {}", errors },
    { code: "const view = <View>{/* the title */}</View>;", errors },
    { code: "// WHY:\nconst total = 1;", errors },
    { code: "// @ts-expect-error\nrun();", errors },
    { code: "// @ts-ignore the types are wrong\nrun();", errors },
    { code: "// eslint is great\nrun();", errors },
    { code: "// global state\nrun();", errors },
    { code: "// exported helper\nrun();", errors },
    { code: "/* exported helper for tests */\nrun();", errors },
    { code: "// eslint-disable no-console\nrun();", errors },
    { code: "#!/usr/bin/env node\n// adds one\nrun();", errors },
    {
      code: "// WHY: the API returns cents\n\n// adds one\nconst total = 1;",
      errors,
    },
    {
      code: "const total = 1; // WHY: cents\nconst next = 2; // adds one",
      errors,
    },
    { code: "// TODO: later\n// adds one\nrun();", errors: 2 },
  ],
});
