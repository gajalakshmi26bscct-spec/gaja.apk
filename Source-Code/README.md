# Source-Code/

The Flutter application lives here. All `flutter` commands run from this folder.

```powershell
cd Source-Code
flutter pub get
flutter run -d chrome --web-port=8080
flutter run            # Android device / emulator
flutter build apk --release
```

## Firebase setup

1. Create an Android app in Firebase using package name `com.rationwise.app`.
2. Download `google-services.json` and place it in `android/app/google-services.json`.
3. Enable **Email/Password** authentication in Firebase Authentication.
4. Create a Firestore database for registration profiles.
5. Run:

```powershell
flutter pub get
flutter run
```

Registration stores profile details in `users/{uid}` in Cloud Firestore.

## Firestore profile security

Deploy `firestore.rules` so signed-in users can only read and update their own
profile document. The profile stores personal details, ration card details,
residential address and the selected ration shop.

## Ration shop owner setup

Shop owners can use **Register as a ration shop owner** on the login screen.
Registration creates a `shops/{shopCode}` document with
`verificationStatus: pending`. Shop owners receive management access only
after an administrator verifies the shop and changes that status to
`verified`. Verified owners can update shop open status and stock quantities.

## Nearby shop location

The shop directory requests Android location permission and calculates distance
to verified shops that include `latitude` and `longitude` fields in Firestore.
Until location or shop coordinates are available, it uses fallback demo
distances and still provides search and distance filtering.

## Ration stock management

The stock screen includes rice, wheat, sugar, toor dal, moong dal, cooking oil
and salt. Owners save quantities in Firestore, while zero quantities display as
out of stock and low quantities display as low stock.

Every ration item displays its own last modification date and time. Information
older than 24 hours is marked outdated. Owners preserve unchanged item
timestamps, while changed items receive a new server timestamp.

## Stock update history

Verified shop owners save quantities to `shops/{shopCode}.stock` and create a
timestamped record in `shops/{shopCode}/stockHistory`. Member screens stream
the latest shop stock and display its date and last update time.

## Shop contact information

Shop detail screens provide call and Google Maps directions actions. Verified
shop owners can update the address, phone number and working hours in their
owner profile. Contact changes are merged into the Firestore shop document.

## Firebase Cloud Messaging

Notification permission is requested after sign-in and the FCM device token is
saved to `users/{uid}.fcmToken`. Foreground messages use an in-app snackbar,
and background messages use the FCM background handler.

Stock and distribution events also create read-state notifications under
`users/{uid}/notifications`. For device push delivery, configure an authenticated
Firebase Cloud Function or admin server to listen for stock/distribution changes
and send messages to the saved FCM token. Deploy the notification entries and
Firestore rules before testing.

## Advanced shop search

The shop directory supports combined filters for shop name or address,
current location distance, available ration items and distribution date.
Verified shop data comes from `shops/{shopCode}`, including `stock.items`,
`distributionDate`, open status, address and contact details.

## Firebase and Android verification

1. Create an Android app in Firebase using `com.rationwise.app`.
2. Download `google-services.json` and place it at `android/app/google-services.json`.
3. Enable Email/Password Authentication and create a Cloud Firestore database.
4. Deploy `firestore.rules` with Firebase CLI.
5. Add a Firebase Admin SDK or trusted Cloud Function to assign
   `admin: true` custom claims to administrator accounts.
6. Run `flutter pub get`, then `flutter run` on an Android device or emulator.
7. Test member registration/login, owner registration/verification, stock updates,
   distribution dates, notifications and report resolution.

The Android build applies the Google Services plugin only when
`android/app/google-services.json` exists, preventing an unrelated missing-config
build error. Firebase features require the file and enabled Firebase services.

## Stock and distribution history

Shop owners have a History tab with stock update records, previous/current
item quantities, distribution schedule changes and shop open/closed changes.
The Summary tab reports update counts for today and the current month plus the
latest quantity totals. Records are maintained in Firestore under
`shops/{shopCode}/stockHistory` and
`shops/{shopCode}/distributionHistory`.

## Admin dashboard

Administrators require the Firebase custom claim `admin: true`. The admin
dashboard verifies or rejects shops, manages user account status, and resolves
or dismisses incorrect-information reports. Firestore rules use the same admin
custom claim for server-side authorization. Assign admin claims only through a
trusted Firebase Admin SDK server or Cloud Function.

## Starting a new project here

If this folder is empty, scaffold the app in place:

```powershell
flutter create . --project-name <your_app> --org com.example --platforms=android,web
```

