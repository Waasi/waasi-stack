---
name: rn
description: Add the wastack React Native lint rules, tests, Renovate settings, app conventions and Maestro checks to an Expo project already set up with /wastack:init. Use only when the user asks for it or accepts the offer at the end of /wastack:init.
allowed-tools: Bash(sh "${CLAUDE_PLUGIN_ROOT}/scripts/copy-files.sh" rn)
---

# Add the React Native parts of wastack

Follow these steps in order. Don't commit anything. Don't change the project's app code.

## 1. Check the project

- `package.json` at the repository root must depend on `expo`. If it doesn't, change nothing and stop.
- The project must already have the general parts: a `Makefile` with a `setup` target, and `.githooks/`. If it doesn't, change nothing, tell the user to run `/wastack:init` first, and stop.

## 2. Install the tools

Install the ones `package.json` doesn't list yet:

```sh
npx expo install --dev eslint eslint-config-expo typescript-eslint @tanstack/eslint-plugin-query @studyflash/eslint-plugin-react-native-a11y prettier eslint-config-prettier jest jest-expo @types/jest @testing-library/react-native test-renderer
```

`@studyflash/eslint-plugin-react-native-a11y` is a fork of `eslint-plugin-react-native-a11y`, which doesn't support ESLint 9.

## 3. Copy the files

```sh
sh "${CLAUDE_PLUGIN_ROOT}/scripts/copy-files.sh" rn
```

It creates the files the project doesn't have and never changes one that exists. It prints `created`, `same` or `merge` for each file, and our version of each one marked `merge`.

## 4. Merge the files marked `merge`

Compare each one with our version, which the script printed. Add what's missing and keep everything the project already has. If the two conflict, ask the user. If nothing is missing, leave the file alone.

- **`Makefile`**: keep every target. If `lint` only prints "no linter set up yet", replace it with ours. Otherwise keep its commands and add the missing ones. Add `test`.
- **`tsconfig.json`**: add the missing `compilerOptions` and `exclude` entries. Keep the project's `paths`.
- **`eslint.config.js`**: keep the project's rules and add ours.
- **`eslint/rules/`**: these are our rules. Show the user what differs and offer to update them. Keep the changes the project made on purpose.
- **`jest.config.js`**: keep the project's settings and add our `lint rules` project.
- **`.prettierrc.json`** and **`.prettierignore`**: keep the project's style and add missing ignores.
- **`renovate.json`**: add `npm` and our package rule.
- **`CLAUDE.md`**: replace the Layout placeholder, and add the missing rules. Don't repeat a rule the project already states in other words.
- **`verify/verify.sh`** and **`.maestro/`**: keep the project's. Offer ours if they don't run the app.

The project may already configure a tool in another file, such as `eslint.config.mjs`, `.prettierrc` or `jest` in `package.json`. Merge into that one and delete the copy you just created.

If the project's routes aren't in `src/app/`, or its import alias isn't `@/`, change the paths in `eslint.config.js` and `CLAUDE.md` to match.

## 5. Offer a blank app

Only if the app is still Expo's untouched demo, with `scripts/reset-project.js` and `src/app/explore.tsx`: its code has comments, so lint fails on it. Offer to replace it with Expo's blank app, and ask whether to delete the demo or move it to `example/`. If they agree, run `echo n | node scripts/reset-project.js` to delete it or `echo y | node scripts/reset-project.js` to move it, then remove the `reset-project` script from `package.json`.

## 6. Point the sample flow at the app

Only if step 3 created `.maestro/first-screen.yaml`: its `assertVisible` text is from Expo's blank app. If the app's first screen shows something else, change it to text a user sees there on a first launch. If you can't tell from the code, leave it and say in the report that `make verify` fails until they set it.

## 7. Update the notes

In `README.md`, say:

- what `make lint`, `make test` and `make verify` run
- that there's no CI for these, so they should run `make lint` and `make test` in their own
- that `make verify` needs the [Maestro CLI](https://docs.maestro.dev/maestro-cli) and a running iOS simulator or Android emulator, not a phone, and that `VERIFY_PLATFORM=ios` or `android` picks one
- that the first `make verify` adds a placeholder app ID to `app.json`, such as `com.anonymous.<name>`, and changes the `ios` and `android` scripts in `package.json`. Tell them to set their own `ios.bundleIdentifier` and `android.package` before releasing. Commit those changes and run `make verify` again, because a run with uncommitted changes doesn't count as verified.
- how to write a flow: one YAML file in `.maestro/` for each thing a user does, starting with `appId: ${APP_ID}`, checking what they see and ending with `takeScreenshot`. When the first screen changes, update `first-screen.yaml`.

## 8. Lint and test

Run `make lint` and `make test`.

If they report problems in code that was already there, don't fix them and don't loosen the rules. Run each command in `lint`, so one failure doesn't hide the next. Count the problems by rule, tell the user, and ask how to proceed. Mention that the pre-commit hook blocks commits until lint passes. Formatting is the exception: offer to run `npx prettier --write .`.

## 9. Report

Tell the user which files you created, which you merged and what you added to each, and whether `make lint` and `make test` pass. Say that the conventions expect TanStack Query, Clerk, NativeWind and Zod, that you didn't install them, and offer to when they're first needed.
