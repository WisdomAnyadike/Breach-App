

# Breach — Mobile (Flutter) — README


# Table of contents

Summary

Features implemented

Architecture & file map

Quick start (run locally)

Build guide (incl. a build script)

How to follow the code (file-by-file breakdown)

WebSocket streaming notes & debugging

Troubleshooting / common issues

Dependencies (high level)

# Summary

This Flutter app implements a small content/blog client ("Breach") that connects to the provided MVM Breach test API (REST + WebSocket). The app includes:

Authentication (login / register) with token stored in secure storage.

Onboarding (fetch categories and save user interests).

Posts feed (fetch posts; client-side filtering by user interests to ensure correct results even if backend filters are inconsistent).

Post detail view.

Live streams view using a WebSocket connection (wss://breach-api-ws.qa.mvm-tech.xyz) that shows recent server events (we keep the latest 5 events).

Global UI utilities: theme, flash messages, and a reusable bottom navigation widget.

The app uses Riverpod for state management and GoRouter for navigation.

# Features implemented

Login & registration with token persistence (SecureStorage).

Onboarding page: fetches categories from /api/blog/categories, displays icons & names, saves selected categories to /api/users/{id}/interests.

Posts feed: fetchPosts() and fetchPostsByInterests(userId) (tries server-side filter then falls back to client-side filter).

Post detail page that fetches post by id.

WebSocket service: WebsocketService connects with token query param, exposes eventsStream and connectionStateStream. Streams page shows the 5 most recent events (newest first).

Global GlobalFlash for user-facing messages (top floating toasts using flash package).

Central AppTheme and AppColors for consistent styling.

CoreBottomNav widget in core/widgets to reuse bottom navigation across pages.

Router (app_router.dart) with auth-aware redirects.

# Architecture & file map (high level)

Project uses core/ (shared code), features/ (feature modules), and presentation/ entry points.

lib/
├─ app.dart / main.dart                # App entry — wires ProviderScope, theme, router
├─ core/
│  ├─ network/
│  │  ├─ dio_client.dart               # global Dio instance + interceptors
│  │  └─ websocket_service.dart        # WebSocket service + Riverpod provider
│  ├─ storage/
│  │  └─ secure_storage.dart           # token save/read/delete wrapper
│  ├─ theme/
│  │  └─ theme.dart                    # AppTheme + AppColors
│  ├─ utils/
│  │  └─ errorflash.dart               # GlobalFlash helper (flash package)
│  └─ widgets/
│     └─ core_bottom_nav.dart          # Reusable bottom nav widget
├─ features/
│  ├─ auth/
│  │  ├─ data/auth_api.dart
│  │  ├─ presentation/screens/login_page.dart
│  │  ├─ presentation/screens/register_page.dart
│  │  └─ presentation/providers/auth_provider.dart
│  ├─ onboarding/
│  │  ├─ data/onboarding_api.dart
│  │  └─ presentation/screens/onboarding_page.dart
│  └─ posts/
│     ├─ data/posts_api.dart
│     ├─ models/post_entity.dart
│     ├─ models/category_entity.dart
│     └─ presentation/screens/
│        ├─ home_page.dart
│        ├─ post_detail_page.dart
│        ├─ streams_page.dart (/_streams_panel.dart)
│        ├─ write_page.dart
│        ├─ dashboard_page.dart
│        └─ publications_page.dart
├─ presentation/
│  └─ routes/
│     └─ app_router.dart


Note: file names above match the code created/changed during the take-home work. If you used different names/paths, adapt accordingly.

# Quick start (run locally)
Prerequisites

Flutter SDK (stable). Confirm with flutter --version.

Android Studio / Xcode (if building for mobile platforms).

A device or emulator/simulator running.

- Setup

Clone the repo and cd into it.

- Get packages:

flutter pub get


- Make sure lib/core/constants/api_constants.dart contains the correct API endpoints:

class ApiConstants {
  static const baseUrl = 'https://breach-api.qa.mvm-tech.xyz';
  static const wsUrl   = 'wss://breach-api-ws.qa.mvm-tech.xyz';
}


Ensure android/app/src/main/AndroidManifest.xml contains the Internet permission:

<uses-permission android:name="android.permission.INTERNET" />


- Run app:

flutter run

# Build guide (incl. a build script)

Below is a simple bash script scripts/generate_builds.sh that:

runs flutter pub get

builds a release APK

builds a web release

builds an iOS archive (no codesign) — note: iOS archive requires macOS and additional signing steps if you want a fully signed .ipa.

Create scripts/generate_builds.sh with executable permission (chmod +x scripts/generate_builds.sh):

#!/usr/bin/env bash
set -euo pipefail

APP_NAME="my_breach_app"
BUILD_DIR="builds"
DEBUG=false

echo "Starting build script..."
flutter pub get

mkdir -p $BUILD_DIR

echo "Building Android release APK..."
flutter build apk --release --no-tree-shake-icons
cp build/app/outputs/flutter-apk/app-release.apk $BUILD_DIR/${APP_NAME}-android.apk
echo "Android APK saved to $BUILD_DIR/${APP_NAME}-android.apk"

echo "Building Android App Bundle (optional)..."
flutter build appbundle --release
cp build/app/outputs/bundle/release/app-release.aab $BUILD_DIR/${APP_NAME}-android.aab
echo "Android AAB saved to $BUILD_DIR/${APP_NAME}-android.aab"

echo "Building web release..."
flutter build web --release
zip -r $BUILD_DIR/${APP_NAME}-web.zip build/web
echo "Web build archived to $BUILD_DIR/${APP_NAME}-web.zip"

echo "Building iOS (archive, no codesign)..."
# This will work only on macOS with Xcode installed.
flutter build ios --no-codesign
# you will need to open Xcode and sign the project to create an .ipa
echo "iOS build (xcarchive) produced — sign in Xcode to create an .ipa"

echo "All done. Builds available in $BUILD_DIR"

Release signing (Android)

To produce an APK signed with your keystore:

Create android/key.properties (keep it out of source control).

Add keystore config per standard Flutter docs.

Run the script or flutter build apk --release.

Notes

iOS release requires a macOS host and code signing/capabilities; the script produces an unsigned build.

You can modify the script to only build certain targets.

# How to follow the code (file-by-file breakdown)

Below are the most important files and where to look for behavior.

main.dart / app.dart

Wraps the app with ProviderScope (Riverpod).

Sets theme: AppTheme.light().

Instantiates router provider from lib/presentation/routes/app_router.dart.

If you get Bad state: No ProviderScope found, it means your main.dart does not wrap the app properly — fix by wrapping the app widget in ProviderScope(child: App()).

lib/presentation/routes/app_router.dart

Defines all application routes and redirect logic based on authProvider state.

Uses Consumer for the /streams route so it can ref.read(websocketServiceProvider) and pass ws into StreamsPanel.

Core utilities

lib/core/network/dio_client.dart — global Dio instance. Interceptors for adding Authorization header are placed here (make sure it reads SecureStorage token).

lib/core/network/websocket_service.dart — WebSocket connection manager. Key methods:

connect(): attaches token as ?token=... and connects.

eventsStream: broadcast Stream of parsed Maps.

connectionStateStream: broadcast Stream of bool representing connection state.

disconnect(): close socket and controllers.

lib/core/storage/secure_storage.dart — wrapper around flutter_secure_storage to save/read token.

lib/core/theme/theme.dart — AppColors and AppTheme.light(); central styling.

lib/core/utils/errorflash.dart — GlobalFlash.showError/info/success() helper using flash package.

lib/core/widgets/core_bottom_nav.dart — shared bottom navigation widget. Use this on pages to keep consistent nav; it reads GoRouter to navigate.

Auth feature

lib/features/auth/data/auth_api.dart — login() and register() using Dio; returns parsed response.

lib/features/auth/presentation/providers/auth_provider.dart — AuthNotifier (StateNotifier) that exposes AuthState. Methods:

loadFromStorage() — call at app start to init auth.

login(...), register(...), logout().

Saves token to secure storage and updates state.isAuthenticated.

Pages: login_page.dart, register_page.dart. Update these to use authProvider.notifier for actions and GlobalFlash for nicer error messages (we patched them to extract ErrorEntity.message if present).

Onboarding

lib/features/onboarding/data/onboarding_api.dart — fetch categories via GET /api/blog/categories and submit user interests via POST /api/users/{id}/interests.

Important: server expects payload like:

{ "interests": [1, 2, 3] }


(per Swagger). If you saw categoryIds is not iterable it means the server expected interests array but received { categoryIds: [...] }. Use the interests key.

lib/features/onboarding/presentation/onboarding_page.dart — fetch categories, show choice chips (with icon from icon field), optimistic save to show immediate success, and error handling.

Posts (feed)

lib/features/posts/data/posts_api.dart — provides:

fetchCategories() → GET /api/blog/categories.

fetchPosts({limit}) → GET /api/blog/posts.

fetchPostById(id) → GET /api/blog/posts/{id} (or request /api/blog/posts and find by id).

fetchPostsByInterests(userId) → reads /api/users/{id}/interests, extracts category ids, tries server-side filtering, then always applies client-side filter to guarantee correct results.

lib/features/posts/models/post_entity.dart, category_entity.dart — canonical entity mapping. Ensure category is parsed fully or client-side filters will not match.

lib/features/posts/presentation/home_page.dart — feed page:

Uses PostsApi to load posts (by interests if user is authenticated).

Shows Top Picks, tabs (Featured/Popular/Recent), category chips, and uses CoreBottomNav.

lib/features/posts/presentation/post_detail_page.dart — loads full post and displays it.

lib/features/posts/presentation/streams_page.dart — WebSocket UI (shows latest 5 events, connecting overlay, open event behavior).

# WebSocket streaming notes & debugging

Ensure ApiConstants.wsUrl points to wss://breach-api-ws.qa.mvm-tech.xyz.

The WebSocket service builds the connection URL with the token query parameter:

wss://breach-api-ws.qa.mvm-tech.xyz?token=TOKEN_HERE

To debug:

Make sure you are logged in and SecureStorage.readToken() returns a token.

Check console logs — WebsocketService.connect() prints the connecting URL and errors.

Use wscat (or websocat) to test the socket:

wscat -c "wss://breach-api-ws.qa.mvm-tech.xyz?token=YOUR_TOKEN"


If the server replies with event objects that include id, title, content, the Streams page will show them and tapping will open the post by id. If server sends only an ID, the app fetches that post when opening the event (PostDetailPage already fetches by id).

# Troubleshooting / common issues

Bad state: No ProviderScope found
Wrap your root with ProviderScope(child: App()) in main.dart.

Navigator.onGenerateRoute was null, but the route named "/login" was referenced
Using GoRouter removes the need to use named Navigator.pushNamed. Make sure the code uses context.go('/login') (GoRouter) and that your MaterialApp.router has the router configured.

categoryIds is not iterable (server 500)
The server expects the request body structure as documented. Use { "interests": [1,2,3] } for POST /api/users/{id}/interests. Sending {categoryIds: [...]} caused server-side errors.

WebSocket shows no events
See WebSocket debugging steps above. Most common: missing token, wrong ws URL, or server requires token in header instead of ?token.

Images failing to load
Use CachedNetworkImage and make sure images are valid URLs. Provide fallback placeholders for UX.

# Dependencies (high level)

Important packages used (check pubspec.yaml for exact versions):

flutter_riverpod — state management

go_router — navigation

dio — HTTP client

web_socket_channel — websocket client

flutter_secure_storage — token persistence

flash — global flash messages

cached_network_image — image caching

json_serializable / manual parsing — models (if used)

Final notes

API endpoint constants are centralized in lib/core/constants/api_constants.dart. Change them there if you need to target a different server or environment.

If you want events to persist across restarts (not just the most recent 5 in memory), I can add a simple local DB (Hive or sqflite) to persist and show a history view.

I included a build script to speed up packaging. For CI, adapt the script to your CI environment (GitHub Actions, Bitrise, etc.).

If you'd like, I can also produce a short CONTRIBUTING.md that lists how to add features in the repo structure and the code conventions used.