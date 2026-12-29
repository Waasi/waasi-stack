const { RuleTester } = require("eslint");
const tsParser = require("typescript-eslint").parser;
const rule = require("./query-keys-from-factory");

const tester = new RuleTester({ languageOptions: { parser: tsParser } });

const errors = [{ messageId: "inlineKey" }];

tester.run("query-keys-from-factory", rule, {
  valid: [
    "useQuery({ queryKey: userKeys.detail(id), queryFn });",
    "useQuery({ queryKey: userKeys.all, queryFn });",
    "useQuery(userQueries.detail(id));",
    "useMutation({ mutationKey: userKeys.update(), mutationFn });",
    "client.invalidateQueries({ queryKey: userKeys.all });",
    "client.invalidateQueries();",
    "client.setQueryData(userKeys.detail(id), user);",
    "client.getQueryData(userKeys.detail(id));",
    "const key = userKeys.detail(id); useQuery({ queryKey: key, queryFn });",
    "function useThing(key) { return useQuery({ queryKey: key, queryFn }); }",
    'const userKeys = { all: ["users"], detail: (id) => ["users", id] };',
    'const userKeys = { all: ["users"] as const };',
    "const load = ({ queryKey: [, id] }) => fetchUser(id);",
    'form.setValue(["users"], user);',
  ],
  invalid: [
    { code: 'useQuery({ queryKey: ["users"], queryFn });', errors },
    { code: 'useQuery({ queryKey: ["users"] as const, queryFn });', errors },
    { code: 'useQuery({ "queryKey": ["users"], queryFn });', errors },
    { code: "useQuery({ queryKey: [...userKeys.all, id], queryFn });", errors },
    {
      code: 'useQuery({ queryKey: id ? userKeys.detail(id) : ["users"], queryFn });',
      errors,
    },
    {
      code: 'const key = ["users"]; useQuery({ queryKey: key, queryFn });',
      errors,
    },
    {
      code: 'const queryKey = ["users"]; useQuery({ queryKey, queryFn });',
      errors,
    },
    { code: 'useInfiniteQuery({ queryKey: ["users"], queryFn });', errors },
    { code: 'queryOptions({ queryKey: ["users"], queryFn });', errors },
    {
      code: 'useQueries({ queries: [{ queryKey: ["users"], queryFn }] });',
      errors,
    },
    { code: 'useMutation({ mutationKey: ["save"], mutationFn });', errors },
    { code: 'client.invalidateQueries({ queryKey: ["users"] });', errors },
    { code: 'client?.invalidateQueries({ queryKey: ["users"] });', errors },
    { code: 'client.setQueryData(["users", id], user);', errors },
    { code: 'client.getQueryData<User>(["users", id]);', errors },
    { code: "client.getQueryState([id]);", errors },
  ],
});
