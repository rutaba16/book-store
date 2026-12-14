# Developer Guide – Paper & Ink Book Store

This document explains how the app is built, so another developer can maintain or extend it.

## 1. Tech stack

| Part | Technology | Why |
|---|---|---|
| App | Flutter (Dart), `material_ui` widgets | One code base for Android, iOS and Web |
| State management | `provider` (ChangeNotifier) | Simple, official recommendation for small/medium apps |
| Login | Firebase Authentication | Email/password, Google sign-in and password-reset emails built in |
| Database | Cloud Firestore | Real-time updates, offline cache, security rules |
| Images | `cached_network_image` | Downloads a cover once, then shows it from the phone's cache |
| Fonts | `google_fonts` (Playfair Display + DM Sans) | Book-like serif headings, clean body text |

No custom server is needed – the app talks to Firebase directly and Firestore **security rules**
(`firestore.rules`) protect the data.

## 2. Architecture

```
 Screens (UI)  ──reads──►  Providers (state)  ──listen──►  Firestore
      │                         ▲
      └──── actions ──► Services (OrderService, ReviewService, AdminService, UserService)
```

* **Models** (`lib/models`) turn Firestore documents into Dart objects. Every field is read with
  safe helpers (`toDouble`, `toInt`, `toDate` …) so a missing or wrong field can never crash the app.
* **Providers** (`lib/providers`) hold live data:
  * `AuthProvider` – current user + profile document (role, addresses, payment methods).
  * `BookProvider` – the whole catalog, loaded **once** with a live listener. Search, filter, sort,
    bestsellers, new arrivals, genres and authors are all computed on the phone.
  * `CartProvider`, `WishlistProvider` – follow the logged-in user automatically
    (`ChangeNotifierProxyProvider` in `main.dart`).
* **Services** (`lib/services`) contain the few multi-step database operations
  (placing an order, submitting a review, admin actions).

## 3. Database structure (Cloud Firestore)

```
books/{bookId}
    title, titleLower, author, genre, description, coverUrl, language,
    price, stock, pages, isBestseller, releaseDate,
    rating (average), ratingCount, soldCount, createdAt

books/{bookId}/reviews/{userId}          ← one review per user
    userName, rating (1-5), comment, likes [userIds], createdAt, updatedAt

users/{uid}
    name, email, phone, role ("user" | "admin"), isBlocked, createdAt,
    addresses      [ {id, label, fullName, phone, line, city, isDefault} ],
    paymentMethods [ {id, type, title, subtitle, isDefault} ]   ← only last 4 digits

users/{uid}/cart/{bookId}                qty, addedAt
users/{uid}/wishlist/{bookId}            addedAt

orders/{orderId}
    userId, userName, userEmail,
    items [ {bookId, title, author, coverUrl, price, qty} ],
    subtotal, shipping, total, address {…}, paymentMethod,
    status ("Placed" → "Confirmed" → "Shipped" → "Out for Delivery" → "Delivered" | "Cancelled"),
    history [ {status, note, time} ], createdAt
```

Entity relationship (simplified):

```
USER 1───* ORDER *───* BOOK
USER 1───* REVIEW *───1 BOOK
USER 1───* CART_ITEM *───1 BOOK
USER 1───* WISHLIST_ITEM *───1 BOOK
```

No composite indexes are needed: queries use at most one `where` or one `orderBy`,
and sorting of a user's orders happens on the phone.

## 4. Security rules (summary)

| Collection | Read | Write |
|---|---|---|
| books | everyone | admin; customers may only change `rating`, `ratingCount`, `soldCount`, `stock` |
| reviews | everyone | the author (doc id = their uid); others may only change `likes` |
| users | the user, admin | the user (never `role` / `isBlocked`); admin everything |
| cart, wishlist | the user | the user |
| orders | owner, admin | owner creates; owner may only set status to `Cancelled`; admin everything |

## 5. Networking and crash safety

These rules are followed everywhere in the code:

1. **Every network call goes through `runSafely()`** (`services/db.dart`). It adds a timeout
   (20 s by default), catches every error and turns it into a friendly message. The UI shows the
   message in a snackbar – the app never crashes because of the network.
2. **Buttons lock while working.** `AppButton(loading: true)` shows a spinner and can't be tapped
   again, so double sign-ups / double orders can't happen.
3. **No duplicate orders.** The checkout screen creates the order id once. If the user retries after
   a slow network, the same id is used and `OrderService` first checks whether that order already
   exists.
4. **Safe counters.** Cart quantities use `FieldValue.increment`, likes use `arrayUnion/arrayRemove`,
   and ratings use a transaction – tapping many times or two users at once can't corrupt data.
5. **Streams are created once** (in `initState` / `late final`), never inside `build()`, so screens
   don't reconnect to the server on every rebuild. Every listener is cancelled in `dispose()`.
6. **One catalog listener for the whole app.** Search typing is debounced (250 ms) and runs on the
   phone – no server request per key press.
7. **Offline support.** Firestore keeps a local cache. The app opens and shows books offline; cart
   and wishlist changes are saved and synced later. A banner tells the user when they are offline.
8. **Optimistic UI.** Cart / wishlist changes show instantly and save in the background
   (`runInBackground`), with errors logged instead of thrown.
9. **Global error handlers** in `main.dart` (`FlutterError.onError`, `PlatformDispatcher.onError`,
   and a friendly `ErrorWidget` in release mode).
10. **Defensive parsing** of all Firestore data (see `models/parse.dart`).
11. **Images never break the layout** – a drawn placeholder cover is shown if a URL is empty or fails.
12. If Firebase is not configured the app shows a setup screen instead of crashing.

## 6. Feature → code map

| Requirement (spec) | Where |
|---|---|
| Register / login / logout, Google, password reset | `screens/auth/*`, `providers/auth_provider.dart` |
| Catalog with title, author, genre, description, cover, price | `screens/home`, `screens/book/book_details_screen.dart` |
| Categorised by genre and author | `screens/book/book_list_screen.dart`, `authors_screen.dart` |
| Bestsellers and new arrivals | Home sections, `BookProvider.bestsellers / newArrivals` |
| Search by title, author, genre | `screens/explore/explore_screen.dart`, `BookProvider.search` |
| Sort by price, popularity, release date (+ rating) | Explore → filter button (`SortOption`) |
| Profile, shipping addresses, payment methods | `screens/profile/*`, `services/user_service.dart` |
| Cart: add, change qty, total price | `screens/cart/cart_screen.dart`, `providers/cart_provider.dart` |
| Ratings, reviews, like reviews | `book_details_screen.dart`, `write_review_sheet.dart`, `services/review_service.dart` |
| Order history, status updates, delivery tracking | `screens/orders/*` (live timeline) |
| Admin: manage books, users, orders | `screens/admin/*`, `services/admin_service.dart` |
| Wishlist | `screens/wishlist/wishlist_screen.dart`, `providers/wishlist_provider.dart` |
| Only registered users can use certain features | `requireLogin()` in `utils/helpers.dart` + Firestore rules |
| Help / FAQs / tutorial inside the app | `screens/profile/help_screen.dart` |

## 7. How to add things

* **New field on a book:** add it to `Book` (constructor, `fromDoc`, `toEditableMap`), then to
  `BookFormScreen` and wherever you want to show it.
* **New screen:** create it under `lib/screens/<area>/`, open it with
  `Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MyScreen()))`.
* **New network action:** write it in a service as a `Future<void>`, call it from the UI with
  `final error = await runSafely(() => MyService.doThing());` and show `error` if not null.
* **Change colors / fonts:** `lib/theme/app_theme.dart`.

## 8. Useful commands

```bash
flutter pub get            # install packages
flutter analyze            # static checks (the project passes with no issues)
flutter run                # run on device
flutter build apk --release
flutter build web
```
