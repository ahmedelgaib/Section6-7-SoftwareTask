# MyAnime

A Flutter anime discovery app built on top of the [Kitsu API](https://kitsu.docs.apiary.io/) using `dio`, `go_router`, and `shared_preferences`.

## Features

- **Null-safe Kitsu API integration**: Safely parses incomplete or `null` fields (`averageRating: null` -> `"N/A"`, missing `posterImage` -> placeholder, empty `description` -> `"No description"`, `episodeCount` as `int?`), and skips any malformed item without crashing the page.
- **API error handling**: Extracts `errors[0].detail` from Kitsu error responses (e.g., `page[limit]=25` shows `"Limit exceeds maximum page size of 20."`) and provides clear messages for `400`, `406`, timeouts, and offline state.
- **Single Dio client**: Configured once in `lib/core/api_client.dart` with `baseUrl`, timeouts, and JSON:API headers.
- **Sparse fieldsets**: Requests only `canonicalTitle,description,averageRating,posterImage,episodeCount` via `fields[anime]`.
- **Infinite scroll & Pull-to-refresh**: Loads 20 anime per page, prevents duplicate requests while loading, stops when `links.next` is `null`, retries failed pages on scroll with a `SnackBar`, and supports `RefreshIndicator`.
- **Local accounts**: Sign up, log in, and log out backed by `shared_preferences` with form validation and `GoRouter` redirect persistence.
- **Search & filter**: Search by text (`filter[text]`) with `"No results for \"...\""` when `meta.count == 0`, plus an **All / Upcoming** filter (`filter[status]=upcoming`).
- **Per-user Favourites**: Stores favourite anime IDs per logged-in username in `shared_preferences` and loads all favourites in one request (`GET /anime?filter[id]=...`).

---

## Project Structure

```text
lib/
├── main.dart                         App entry point (initializes AuthService)
├── core/
│   ├── api_client.dart               Single shared Dio instance & BaseOptions
│   ├── api_exception.dart            Maps DioException & Kitsu errors[0].detail
│   └── router.dart                   GoRouter routes (/login, /home, /fav) & redirect
├── models/
│   └── anime.dart                    Null-safe Anime model with fallbacks
├── services/
│   ├── anime_service.dart            Kitsu API calls (list, search, filter, by IDs)
│   ├── auth_service.dart             Local user accounts & session in SharedPreferences
│   └── favourites_service.dart       Per-user favourite IDs in SharedPreferences
├── pages/
│   ├── login_page.dart               Login & Sign up form
│   ├── home_page.dart                Search, filter, paginated grid, pull-to-refresh
│   └── fav_page.dart                 Favourites grid loaded in one batch request
└── widgets/
    ├── anime_card.dart               Reusable anime card with fallback image & heart
    └── app_drawer.dart               Navigation drawer (Home, Favourites, Log out)
```

---

## Screenshots

### Login Page
![Login](screenshots/login.png)

### Home Page
![Home](screenshots/home.png)

### Favourites Page
![Favourites](screenshots/favourites.png)

---

## Part A6: The Release Build

**What was missing, and why did the debug build work without it?**

In Android, `android/app/src/main/AndroidManifest.xml` was missing `<uses-permission android:name="android.permission.INTERNET"/>`. Without this permission, a release APK cannot open network connections, so every API request fails immediately with a connection error.

The debug build worked without it because `android/app/src/debug/AndroidManifest.xml` already declares `android.permission.INTERNET` (Flutter needs it in debug mode for the VM service, DevTools, and hot reload). Gradle merges the debug manifest into debug builds, whereas release builds only use `main/AndroidManifest.xml`.

---

## Part C: Spot the Problem

### 1. In Test 1 (`context.go`), the heart on Home was updated. Why? What did the console show about the Home page?
When navigating with `context.go("/fav")`, GoRouter **replaces** the route stack and disposes `HomePage`. Later, when `context.go("/home")` is called, GoRouter creates a brand-new `HomePage` instance and runs `initState()` again, which reloads the latest favourites from `SharedPreferences`. The console printed `Home: initState` twice (once on initial open, and again after returning from Favourites).

### 2. In Test 2 (`context.push` and `pop`), the heart on Home is still filled, even though the anime is no longer in favourites. Why? What did the console show this time?
`context.push("/fav")` pushes `FavPage` **on top of** `HomePage`, keeping `HomePage` alive in memory underneath it. When `context.pop()` returns to Home, `HomePage` is simply revealed again without being recreated, so `initState()` does not run and `_favouriteIds` still holds the old in-memory set. The console showed `Home: initState` only **once** (no second call on pop).

### 3. In Test 2, which screen has the correct favourites, and which screen is showing an old copy?
`SharedPreferences` and `FavPage` have the correct, up-to-date favourites (the anime was removed from both). `HomePage` is showing a **stale/old copy** in its `_favouriteIds` state variable because it never re-read `SharedPreferences` after `FavPage` modified it.

### 4. How can you fix Test 2 using only what we know so far (`setState`, callbacks, reloading the data...)? Try it. What was hard or ugly about it?
With only `setState` and callbacks, you can `await context.push("/fav")` in `HomePage` and then reload `_favouriteIds` from `FavouritesService.getFavouriteIds()` inside `setState` (checking `mounted` first), or pass an `onChanged` callback into `FavPage`. This works, but it is ugly because every navigation call site must remember to await and manually sync state, and `HomePage` has to re-query storage even if the user didn't change anything on `FavPage`.

### 5. Imagine the app grows, and 10 screens show the favourites. Would your fix still work well? Why or why not?
No, it would not scale well. Passing callbacks or remembering to reload state after every `push`/`pop` across 10 different screens leads to duplicated boilerplate, tight coupling between pages, and bugs whenever one screen forgets to refresh. A shared state management solution (like Riverpod) is needed so all 10 screens watch one single source of truth and update automatically.

---

## How to Run

```bash
flutter pub get
flutter run
```

To build a release APK:

```bash
flutter build apk
```
