const WHY = /^\s*WHY: \S/;
const EXPECT_ERROR_WITH_REASON = /^\s*@ts-expect-error:?\s+\S/;
const ESLINT_DISABLE_LINE = /^\s*eslint-disable-(next-)?line(\s|$)/;
const ESLINT_DISABLE_BLOCK = /^\s*eslint-(disable|enable)(\s|$)/;
const ESLINT_RULE_SETTING = /^\s*eslint\s+["']?[\w@/-]+["']?\s*:/;
const ESLINT_NAMES =
  /^\s*(globals?|exported)\s+[\w$]+(\s*:\s*\w+)?(\s*,\s*[\w$]+(\s*:\s*\w+)?)*\s*(\s--\s.*)?$/s;

function isToolDirective({ type, value }) {
  if (type === "Shebang") return true;
  if (EXPECT_ERROR_WITH_REASON.test(value)) return true;
  if (ESLINT_DISABLE_LINE.test(value)) return true;
  return (
    type === "Block" &&
    [ESLINT_DISABLE_BLOCK, ESLINT_RULE_SETTING, ESLINT_NAMES].some(
      (directive) => directive.test(value),
    )
  );
}

function continuesComment(previous, comment, sourceCode) {
  if (previous?.type !== "Line" || comment.type !== "Line") return false;
  const between = sourceCode.text.slice(previous.range[1], comment.range[0]);
  const lineStart = previous.range[0] - previous.loc.start.column;
  const before = sourceCode.text.slice(lineStart, previous.range[0]);
  return /^\r?\n[ \t]*$/.test(between) && before.trim() === "";
}

module.exports = {
  meta: {
    type: "suggestion",
    docs: { description: "ban comments except WHY notes and tool directives" },
    schema: [],
    messages: {
      comment:
        "Comment not allowed: remove it and say it in code instead. Rename the variable or function, extract a well-named function, or add a test. A reason the code can't show may stay as `// WHY: <reason>`.",
    },
  },
  create(context) {
    const { sourceCode } = context;
    return {
      Program() {
        let previous = null;
        let previousIsWhy = false;
        for (const comment of sourceCode.getAllComments()) {
          const isWhy =
            WHY.test(comment.value) ||
            (previousIsWhy && continuesComment(previous, comment, sourceCode));
          if (!isWhy && !isToolDirective(comment)) {
            context.report({ loc: comment.loc, messageId: "comment" });
          }
          previous = comment;
          previousIsWhy = isWhy;
        }
      },
    };
  },
};
