# finance app 💰

A modern Flutter personal finance application for tracking income, expenses, and savings goals with a clean and intuitive user experience.

## ✨ Features

- Income and expense management
- Savings goals and financial planning
- Balance dashboard and analytics
- Multi-currency support
- English & Arabic localization with RTL support
- Secure authentication system
- Password reset and profile management
- Account deletion support
- Responsive and modern UI

## 🏗️ Architecture

The project follows **Clean Architecture** principles with:

- **BLoC** for state management
- **GetIt** for dependency injection
- Repository pattern
- Feature-based scalable structure

## ☁️ Backend & Database

- Firebase Authentication & Firestore
- Supabase Authentication & PostgreSQL

## 🛠️ Tech Stack

- Flutter
- Dart
- BLoC
- GetIt
- Supabase
- Firebase
- PostgreSQL

## 📱 Screenshots

<img src="https://github.com/user-attachments/assets/5ccb8856-76db-480f-af81-313aed882b5a" width="220"/> | <img src="https://github.com/user-attachments/assets/ca277c74-5b02-44f4-888b-f7ae2458a170" width="220"/> | <img src="https://github.com/user-attachments/assets/476d1591-35d2-4818-966e-e8a043f667f9" width="220"/> |

<img src="https://github.com/user-attachments/assets/3a6ace26-38aa-4099-9e7b-ec08f721d668" width="220"/> | <img src="https://github.com/user-attachments/assets/6bf7f35b-f354-4761-83b0-a8fbaa3e720d" width="220"/> | <img src="https://github.com/user-attachments/assets/f0f96144-860f-4d48-8ed1-03b47c304e65" width="220"/> |

<img src="https://github.com/user-attachments/assets/f970344c-f225-4959-a205-9ec7e398043e" width="220"/> |


## 🤝 Contributing

Contributions, issues, and feature requests are welcome.

## iOS App Store (Codemagic)

The iOS bundle ID is `com.yasmen.pocketly`. Codemagic workflows live in `codemagic.yaml`:

- `ios-testflight` builds a signed IPA and uploads it to TestFlight
- `ios-app-store` uploads the build and submits it for App Store review

Before the first Codemagic run:

1. Create the App Store Connect app with bundle ID `com.yasmen.pocketly`.
2. In Codemagic, add an App Store Connect API key named `pockio`.
3. Fetch an Apple Distribution certificate and App Store provisioning profile for that bundle ID.
4. Enable App Groups on `com.yasmen.pocketly` and create `com.yasmen.pocketly.ShareExtension` with the same App Group `group.com.yasmen.pocketly`. Fetch an App Store profile for the Share Extension as well. iPhone users import bank SMS by sharing the message to Pockio, because iOS does not allow inbox access.
5. Optionally set `APP_STORE_APPLE_ID` in the workflow variables so build numbers auto-increment.
6. Host `docs/privacy-policy.html` and paste the public URL into App Store Connect.
7. Add an iOS app in Firebase (`pocketly-fea6e`) and run FlutterFire so push notifications work on iPhone.

## 📄 License

This project is licensed under the MIT License.
