module.exports = {
  projects: [
    {
      displayName: "app",
      preset: "jest-expo",
      testPathIgnorePatterns: ["/node_modules/", "<rootDir>/eslint/"],
    },
    {
      displayName: "lint rules",
      testEnvironment: "node",
      testMatch: ["<rootDir>/eslint/**/*.test.js"],
    },
  ],
};
