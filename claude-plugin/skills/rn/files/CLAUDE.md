# Working in this repo

- Run `make test` after changing behavior.
- Don't write comments in code. Express intent in names, types and tests. Enforced by lint.

## Layout

- `src/app/`: routes and layouts only. A route renders a screen from a feature. Lint keeps API clients, TanStack Query and feature internals out of routes.
- `src/features/<feature>/`: a feature's screens, components, hooks and API calls. Other code imports only its `index.ts`. Enforced by lint.
- `src/components/`: UI shared by features
- `src/lib/`: clients and setup. `src/lib/api/` holds the only API client.
- `.maestro/`: flows that `make verify` runs in the app

## App rules

- **Server data** goes through TanStack Query, in hooks inside the feature. Keys come from the feature's key factory, such as `userKeys.detail(id)`. Lint checks the keys.
- **API calls** go through the client in `src/lib/api/`, which sends the Clerk token as a bearer token and validates each response with a schema, such as Zod. Lint bans `fetch` anywhere else.
- **Auth** uses Clerk's Expo SDK, with route groups for signed-in and signed-out screens and the token cache in secure storage.
- **Client state** stays in React state or context. Add a global store only when they aren't enough.
- **Config** comes from one `env` module that validates `EXPO_PUBLIC_*` when the app starts. Never put a secret in the app: anyone can read it.
- **Errors**: every route exports an `ErrorBoundary`.
- **Accessibility**: everything touchable has a label and a role. Lint checks for a missing description.
- **Long lists** are virtualized, such as with `FlatList`. Lint bans `.map()` inside a `ScrollView`.
- **UI** uses NativeWind. Start components from [React Native Reusables](https://reactnativereusables.com), which are copied into the project.
