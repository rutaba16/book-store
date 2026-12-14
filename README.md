# Paper & Ink – Book Store App

Aptech eProject · Cross-platform mobile and web book store built with **Flutter**, **Firebase Authentication**, and **Cloud Firestore**.

## Features

- **Authentication:** Email/password registration, login, Google Sign-In, logout, and password reset via email.
- **Book Catalog:** Browse books by genre and author, explore bestsellers and new arrivals, and view full book details.
- **Search & Filters:** Search by title, author, or genre, filter by genre, and sort by popularity, release date, price, or rating.
- **User Profile:** Edit personal details, manage multiple shipping addresses, and save payment methods (last 4 digits only) alongside Cash on Delivery.
- **Shopping Cart & Checkout:** Add/remove books, adjust quantities, auto-calculate subtotal and delivery fees, and place orders safely.
- **Ratings & Reviews:** Submit and edit star ratings and written reviews, and like helpful reviews.
- **Order Management:** View order history, cancel newly placed orders, and follow a live 5-step delivery tracking timeline.
- **Wishlist:** Save favorite books for later and move them directly to the cart.
- **Admin Panel:** Overview metrics and alerts, add/edit/delete books, load 18 sample books, update order statuses with tracking notes, and manage user roles/blocks.

## Tech Stack

- **Frontend:** Flutter (`material_ui`, `provider`, `cached_network_image`, `google_fonts`)
- **Backend & Database:** Firebase Authentication & Cloud Firestore (`bookstore-a9be8`)
- **Security:** Role-based Firestore rules in [`firestore.rules`](firestore.rules)

## Running the App

1. Install dependencies:
   ```bash
   flutter pub get
   ```
2. Run on Chrome (web) or Android device/emulator:
   ```bash
   flutter run -d chrome
   # or for Android:
   flutter run
   ```
   *(For Google Sign-In on Android, add your debug/release SHA-1 fingerprint from `cd android && gradlew signingReport` to Firebase Project Settings.)*

## Admin Setup & Evaluator Credentials

1. Sign up inside the app.
2. In Firebase Console → **Firestore Database → `users`**, open your user document and change `role` from `"user"` to `"admin"`.
3. Reopen **Profile → Admin panel** and tap **Load sample books** to populate the catalog.

| Role | Email | Password |
|---|---|---|
| Admin | `admin@paperandink.pk` | `Admin@123` |
| Customer | `customer@paperandink.pk` | `Customer@123` |

## Documentation

- [`docs/USER_GUIDE.md`](docs/USER_GUIDE.md) – User manual & FAQs (also available in-app under **Profile → Help & FAQs**)
- [`docs/DEVELOPER_GUIDE.md`](docs/DEVELOPER_GUIDE.md) – Architecture, database schema, security rules, and build commands
