import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:vdsadmin/models/UserType.dart';
import 'package:get_storage/get_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_dashboard/flutter_dashboard.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import '../app/modules/billing/controllers/billing_controller.dart';
import '../app/modules/home/controllers/home_controller.dart';
import '../app/modules/products/product_management/controllers/product_management_controller.dart';
import '../app/modules/products/products_listing/controllers/products_listing_controller.dart';
import '../app/modules/storefront/controllers/storefront_controller.dart';
import '../app/routes/app_pages.dart';
import '../models/Users.dart';
import 'account_deletion.dart';
import 'data_service.dart';
import 'session_rules.dart';

class AuthService extends GetxService {
  static AuthService get to => Get.find<AuthService>();

  final GetStorage _storage = GetStorage();

  Rx<UserType> logedInUserType = Rx<UserType>(UserType.ADMIN);

  final Rx<Users?> user = Rx<Users?>(null);

  final Rx<User?> firebaseUser = Rx<User?>(null);

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore Collection = FirebaseFirestore.instance;

  String? authToken;

  final Rx<UserType> userType = Rx<UserType>(UserType.ADMIN);

  String? readAuthToken() {
    String? _token = _storage.read('token');
    return _token;
  }

  bool saveAuthToken(String _token) {
    _storage.write('token', _token);
    return true;
  }

  bool removeAuthToken() {
    _storage.remove('token');
    return true;
  }

  /// Signed in means Firebase holds a live session for the saved account
  /// and its profile was accepted at sign-in (that is when the id is saved).
  bool get isAuthenticated {
    authToken = readAuthToken();
    return SessionRules.isSignedIn(
      savedUid: authToken,
      firebaseUid: _auth.currentUser?.uid,
    );
  }

  /// Waits for Firebase to restore its saved session, then forgets anything
  /// saved on this device that doesn't belong to it. Runs in main() before
  /// the first screen is chosen, so an expired session opens sign-in rather
  /// than an empty dashboard. Returns whether someone is signed in.
  static Future<bool> restoreSession() async {
    User? current;
    try {
      current = await FirebaseAuth.instance
          .authStateChanges()
          .first
          .timeout(const Duration(seconds: 10));
    } catch (e) {
      Get.log('Session restore failed: $e');
    }
    final GetStorage storage = GetStorage();
    final bool signedIn = SessionRules.isSignedIn(
      savedUid: storage.read('token')?.toString(),
      firebaseUid: current?.uid,
    );
    if (!signedIn) {
      await storage.remove('token');
      await storage.remove(_cachedRoleKey);
    }
    return signedIn;
  }

  /// Nav-menu visibility only — this is a convenience for hiding items the
  /// signed-in user shouldn't see, not an authorization boundary. Actual
  /// access control is [hasPermission] plus (eventually) Firestore
  /// security rules; never trust this list server-side.
  ///
  /// Keyed on the user's actual [UserType] with a `switch`, not the old
  /// `user.user_type ?? UserType.X` pattern repeated per branch: that
  /// pattern meant a user with a `null` user_type (a missing/malformed
  /// profile) satisfied *every* branch's null-coalesced check at once and
  /// walked away with every role's routes enabled simultaneously — the
  /// most fail-open outcome possible. A `null`/unrecognized type here now
  /// gets no routes at all.
  void enableOrDisableRoutes(Users user) {
    final navRoutes = FlutterDashboardNavService.to.enabledRoutes;
    navRoutes.clear();
    switch (user.user_type) {
      case UserType.ADMIN:
        navRoutes.addAll(const [
          "Dashboard", //Firstpage alsways need to be enabled
          "Country Partners",
          // "Users",
          "Merchants",
          "Riders",
          "Promotions",
          "Action Log",
          "Subscriptions",
          "Banner Ads"
        ]);
        break;
      case UserType.SHOP_ADMIN:
        navRoutes.addAll(const [
          "Dashboard", //Firstpage alsways need to be enabled - stays pinned first, rest alphabetical
          "Billing",
          "Customers",
          "Orders",
          // Must match the nav item's title in AppPages.allPages exactly -
          // the old "Master List" / "Product Listing" / "Published
          // Products" / "Scheduled Products" entries were merged into
          // one Products page, and leaving only the old titles here is
          // what dropped Products from the sidebar entirely.
          "Products",
          "Riders",
          "Storefront",

          // "Magazine",
          // "Registration"
        ]);
        break;
      case UserType.MERCHANT: // Region Admin — see UserTypeLabel.
        navRoutes.addAll(const [
          "Dashboard", //Firstpage alsways need to be enabled
          "Shop Listing",
          "Magazine",
          "Subscriptions",
          "Action Log",
        ]);
        break;
      case UserType.AFFILIATES:
        navRoutes.addAll(const [
          "Dashboard",
          "Merchants", //Firstpage alsways need to be enabled
          "Subscriptions",
          "Action Log",
        ]);
        break;
      case UserType.COUNTRY_HEAD:
        navRoutes.addAll(const [
          "Dashboard", //Firstpage alsways need to be enabled
          "Merchants",
          "Subscriptions",
          "Action Log",
          "Banner Ads",
        ]);
        break;
      case UserType.CUSTOMER:
      case UserType.RIDER:
      case null:
        // No admin-panel routes for a customer or rider account (riders
        // use the separate Delivery app, not this panel) or an
        // unrecognized/missing profile — fail closed, not open.
        break;
    }
  }

  /// `FlutterDashboardNavService`'s own listener only reacts to *future*
  /// changes to `enabledRoutes` (it registers via `ever(enabledRoutes, ...)`
  /// in its own `onInit()`) — if this runs even slightly before that
  /// listener is live, the write is silently missed and the sidebar stays
  /// empty until something else touches `enabledRoutes`, which on a plain
  /// page refresh might be never. That's the "nav bar disappeared on
  /// refresh" bug: [_applyCachedRoleForInstantNav] used to call
  /// [enableOrDisableRoutes] exactly once. Re-applying a few times a short
  /// delay apart is idempotent (same route list each time) and guarantees
  /// at least one application lands after the listener is registered,
  /// without needing to know its exact registration timing.
  Future<void> _reapplyRoutesReliably(Users forUser) async {
    for (int attempt = 0; attempt < 5; attempt++) {
      enableOrDisableRoutes(forUser);
      Get.forceAppUpdate();
      if (attempt < 4) {
        await Future.delayed(const Duration(milliseconds: 150));
      }
    }
  }

  UserType? loggedUser;
  String? get token {
    final _token = _storage.read('token');
    if (_token != null) {
      return _token;
    } else {
      return null;
    }
  }

  void removeToken() {
    _storage.remove('token');
  }

  static const String _cachedRoleKey = 'cachedUserTypeName';

  /// GetX singletons that resolve the signed-in Shop Admin's shopId once
  /// (in onInit()) and cache it in an instance field/Rx - a plain
  /// `Get.lazyPut` instance isn't recreated just because a *different*
  /// user logs in on top of it in the same browser tab, so without this,
  /// switching accounts (logout, then log in as another Shop Admin)
  /// carried the previous shop's products/orders/dashboard data straight
  /// into the new session. Deleting them here forces each to be rebuilt
  /// fresh - via its GetPage binding - the next time its page is opened,
  /// so onInit() reruns fetchShopId() for whoever is actually signed in.
  void _resetShopScopedControllers() {
    Get.delete<BillingController>();
    Get.delete<HomeController>();
    Get.delete<StorefrontController>();
    Get.delete<ProductManagementController>();
    Get.delete<ProductsListingController>();
  }

  /// Whose data the shop-scoped controllers currently hold.
  String? _controllersOwnerId;

  @override
  void onInit() {
    ever(user, (Users? _user) {
      if (_user != null) {
        // Only when the account actually changes. This used to run on
        // every `user` emission - including the profile fetch that
        // resolves on every page load - which deleted HomeController
        // out from under a dashboard that was already on screen. Its
        // binding had already run, so nothing re-created it, the next
        // rebuild threw "HomeController not found", and release builds
        // rendered the whole dashboard as a blank grey ErrorWidget.
        if (_controllersOwnerId != null && _controllersOwnerId != _user.id) {
          _resetShopScopedControllers();
        }
        _controllersOwnerId = _user.id;
        loggedUser = _user.user_type;
        // Never fall back to the platform-admin role: a profile that
        // failed to load keeps whatever role is already shown.
        if (_user.user_type != null) userType(_user.user_type!);
        _reapplyRoutesReliably(user.value!);
        // Remember the role so a future refresh can render the nav
        // instantly (see _applyCachedRoleForInstantNav) instead of showing
        // an empty sidebar for the second or so the profile re-fetch takes.
        if (_user.user_type != null) {
          _storage.write(_cachedRoleKey, _user.user_type!.name);
        }
      }
    });
    // Defer the startup user-restore fetch until after the first frame.
    // FlutterDashboardNavService registers its own `ever(enabledRoutes, ...)`
    // listener during its onInit(), which normally runs while that first
    // frame is being built. `ever` only reacts to *future* changes, so if
    // enableOrDisableRoutes() (triggered by the fetch above resolving) ran
    // before that listener was registered, the nav menu would silently stay
    // empty after a refresh even though the user is authenticated.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _applyCachedRoleForInstantNav();
      getLogedInUserDetails();
    });
    // The session can also end while the panel is open: revoked, account
    // disabled or deleted, or signed out in another tab.
    _authChanges = _auth.authStateChanges().listen((User? current) {
      if (current == null && !_endingSession && readAuthToken() != null) {
        _endSession('Your session has ended. Please sign in again.'.tr);
      }
    });
    super.onInit();
  }

  StreamSubscription<User?>? _authChanges;
  bool _endingSession = false;

  @override
  void onClose() {
    _authChanges?.cancel();
    super.onClose();
  }

  Future<void> _endSession(String message) async {
    await logout();
    signInError(message);
  }

  /// Renders the nav menu immediately from the last-known role cached
  /// locally, before the authoritative Firestore profile fetch
  /// (`getLogedInUserDetails`) has had a chance to complete. Without this,
  /// every page refresh showed an empty sidebar for however long that
  /// fetch's network round trip took, then popped the real routes in —
  /// jarring on a slow connection and pointless when the role essentially
  /// never changes between refreshes. This is purely a rendering
  /// optimization: `getLogedInUserDetails()` still runs right after and its
  /// `ever(user, ...)` callback re-applies (and corrects, if anything
  /// changed) the authoritative routes.
  void _applyCachedRoleForInstantNav() {
    if (!isAuthenticated || user.value != null) return;
    final String? cachedRoleName = _storage.read(_cachedRoleKey);
    if (cachedRoleName == null) return;
    final UserType? cachedType = getUserTypeFromString(cachedRoleName);
    if (cachedType == null) return;
    userType(cachedType);
    _reapplyRoutesReliably(Users(user_type: cachedType));
  }

  Future<void> getLogedInUserDetails() async {
    if (!isAuthenticated || user.value != null) return;
    final String uid = _auth.currentUser!.uid;
    final Users? profile;
    try {
      profile = await _readProfile(uid);
    } catch (e) {
      Get.log('Profile load failed: $e');
      if (_auth.currentUser?.uid == uid) {
        await _endSession(
            'Could not load your profile. Check your connection and sign in again.'.tr);
      }
      return;
    }
    // Signed out, or signed in as someone else, while the read was running.
    if (_auth.currentUser?.uid != uid || user.value != null) return;
    if (profile == null || !SessionRules.canUsePanel(profile.user_type)) {
      await _endSession(_notTeamMember);
      return;
    }
    user(profile);
    // The dashboard shell (drawer/nav menu) has already been built by
    // this point on a page refresh, and it reads the nav-service route
    // list as a one-off snapshot rather than reactively — so populating
    // enabledRoutes above (via the `ever(user, ...)` listener) isn't
    // picked up on its own. Force a rebuild so the restored session's
    // nav items actually show up instead of leaving the sidebar empty.
    Get.forceAppUpdate();
  }

  String get _notTeamMember =>
      "This account isn't registered as a team member. Ask an admin to invite you."
          .tr;

  /// How long any one sign-in request may take before it counts as failed.
  static const Duration _networkLimit = Duration(seconds: 12);

  /// The account's profile, or null when it has none. Unlike
  /// [fetchUserDetails], a read that keeps failing throws, so a bad
  /// connection is never mistaken for a missing profile.
  Future<Users?> _readProfile(String uid) async {
    for (int attempt = 1;; attempt++) {
      try {
        final DocumentSnapshot<Map<String, dynamic>> doc =
            await Collection.collection('Users').doc(uid).get().timeout(_networkLimit);
        final Map<String, dynamic>? data = doc.data();
        return data == null ? null : _userFromData(data, uid);
      } catch (_) {
        if (attempt == 2) rethrow;
        await Future.delayed(const Duration(seconds: 1));
      }
    }
  }

  /// Takes a completed Firebase sign-in the rest of the way: loads the
  /// profile, checks its role and saves the session. Anything less signs
  /// back out, so there is no half-signed-in state.
  Future<bool> _openSession(User account) async {
    String message = _notTeamMember;
    try {
      final Users? profile = await _readProfile(account.uid);
      if (profile != null && SessionRules.canUsePanel(profile.user_type)) {
        // Saved first: everything that reacts to `user` checks isAuthenticated.
        await _storage.write('token', account.uid);
        user(profile);
        return true;
      }
    } catch (e) {
      Get.log('Profile load failed: $e');
      message = 'Could not load your profile. Check your connection and try again.'.tr;
    }
    await _auth.signOut();
    firebaseUser(null);
    signInError(message);
    return false;
  }

  String _errorText = "";

  /// Why the last sign-in failed or the session ended. The sign-in page shows
  /// it until the next attempt.
  final RxString signInError = ''.obs;

  String _describe(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'invalid-login-credentials':
      case 'wrong-password':
      case 'user-not-found':
        return 'Wrong email or password.'.tr;
      case 'user-disabled':
        return 'This account has been disabled.'.tr;
      case 'too-many-requests':
        return 'Too many attempts. Please wait a few minutes and try again.'.tr;
      case 'network-request-failed':
        return 'No connection. Check your internet and try again.'.tr;
      case 'popup-closed-by-user':
      case 'cancelled-popup-request':
      case 'user-cancelled':
        return 'Google sign-in was cancelled.'.tr;
      case 'popup-blocked':
        return 'Your browser blocked the Google window. Allow pop-ups and try again.'.tr;
      default:
        return e.message ?? 'Sign-in failed. Please try again.'.tr;
    }
  }

  String get _tooSlow =>
      'Signing in is taking too long. Check your connection and try again.'.tr;

  Future<UserCredential?> _getUserCredentials(
      Map<String, dynamic> credential) async {
    try {
      return await _auth
          .signInWithEmailAndPassword(
              email: credential['email'], password: credential["password"])
          .timeout(_networkLimit);
    } on FirebaseAuthException catch (e) {
      _errorText = _describe(e);
    } on TimeoutException {
      _errorText = _tooSlow;
    } catch (e) {
      _errorText = 'Firebase Login Error :  ${e.toString()}';
    }
  }

  Future<bool> login(Map<String, dynamic> credential) async {
    return await _getUserCredentials(credential)
        .then((UserCredential? _userCreds) async {
      // print(_userCreds);
      if (_userCreds != null) {
        firebaseUser(_userCreds.user!);
        return await checkUser(
                email: firebaseUser.value?.providerData[0].email ??
                    firebaseUser.value?.email,
                userData: firebaseUser)
            .then((bool _userExists) async {
          print("Does User exist ?");
          print(_userExists);
          if (_userExists) {
            BotToast.showText(
              text: 'Login Success'.tr,
              duration: 2.seconds,
            );
            // Fire-and-forget: the activity log write shouldn't hold up
            // navigation into the dashboard.
            DataService.to.CreateLogs(action: "User Logged in");
            return _userExists;
          }
          return false; // checkUser has already said why
        });
      } else {
        signInError(_errorText);
        return false;
      }
    });
  }

  Future<bool> register(Map<String, dynamic> registrationPayload) async {
    return false;
  }

  /// Deletes the signed-in user's account: switches off shops they own,
  /// deletes their profile, then the sign-in itself.
  ///
  /// Returns false, without deleting anything, when the last sign-in is too
  /// old for Firebase to allow it; the user then signs in again and retries.
  Future<bool> deleteAccount() async {
    final User? current = _auth.currentUser;
    if (current == null) return false;
    if (!AccountDeletion.signedInRecently(current.metadata.lastSignInTime)) {
      return false;
    }
    await AccountDeletion(FirebaseFirestore.instance).deleteUserData(current.uid);
    _endingSession = true; // logout() below does the cleanup
    try {
      await current.delete();
    } catch (e) {
      // Profile is already gone; signing out still leaves nothing stored.
      Get.log('Auth user delete failed: $e');
    }
    await logout();
    return true;
  }

  Future<void> logout() async {
    _endingSession = true;
    try {
      await _logout();
    } finally {
      _endingSession = false;
    }
  }

  Future<void> _logout() async {
    user(null);
    await _auth.signOut();
    removeAuthToken();
    // The cached role (see _applyCachedRoleForInstantNav) is only meant to
    // survive a refresh of the *same* signed-in session, not a logout - a
    // stale role here would flash the previous account's nav items for an
    // instant if a different user (or the same one) logs back in. (Not
    // clearing `enabledRoutes` itself: an empty list there means "show
    // every route" as far as `FlutterDashboardNavService` is concerned -
    // the next real login's `ever(user, ...)` callback overwrites it with
    // the correct list anyway.)
    _storage.remove(_cachedRoleKey);
    Get.resetRootNavigator();
    // After the navigator is torn down, so no mounted view is left
    // reading a controller that's just been deleted.
    _resetShopScopedControllers();
    _controllersOwnerId = null;
    await Future.delayed(2.seconds, () {
      Get.rootDelegate.toNamed(Routes.LOGIN);
    });
  }

  Future<bool> checkUser(
      {required String? email, required Rx<User?> userData}) async {
    final User? account = userData.value;
    if (email != null && account != null) return _openSession(account);
    BotToast.showText(text: 'No User Found'.tr);
    return false;
  }

  /// Google/Facebook/phone sign-in. Used to call [_checkUser], which always
  /// returned `true` unconditionally (never actually checked Firestore) -
  /// meaning *any* successful Firebase Auth sign-in was treated as a
  /// logged-in user, but with only a bare `Users(fullname: ...)` object
  /// ([refreshUserDetails]) carrying no role/permissions at all. That
  /// produced a session that looked "logged in" but had zero nav routes
  /// (fail-closed) rather than a real login or a clear rejection.
  ///
  /// Now mirrors what [login] (the email/password path) already did
  /// correctly: after Firebase Auth succeeds, look the uid up in
  /// `Users/{uid}` via [fetchUserDetails] and only treat it as a real login
  /// if that doc actually exists with a role. An OAuth identity with no
  /// matching Firestore doc is a real person who was never invited as a
  /// team member - not something to silently fabricate an account for
  /// (that would let anyone with a Google account sign in as staff), so
  /// they're signed back out and shown an accurate reason instead of a
  /// broken half-logged-in state.
  Future<bool> globalLogin({
    required String loginby,
    Map<String, dynamic>? credential,
  }) async {
    _errorText = 'Sign-in failed. Please try again.'.tr;
    return await getUserCredentials(
      loginby,
      credential,
    ).then(
      (_userCreds) async {
        if (_userCreds?.user == null) {
          signInError(_errorText);
          return false;
        }
        firebaseUser(_userCreds!.user!);
        if (!await _openSession(_userCreds.user!)) return false;
        BotToast.showText(
          text: 'Login Success'.tr,
          duration: 2.seconds,
        );
        DataService.to.CreateLogs(action: "User Logged in");
        return true;
      },
    );
  }

  Future<UserCredential?> getUserCredentials(
      String loginby, Map<String, dynamic>? credential) async {
    // FirebaseAuth auth = FirebaseAuth.instance;
    UserCredential? userCredential;
    User? user;
    try {
      if (loginby == "login") {
        print("loginging user credentials");
        try {
          userCredential = await _auth.signInWithEmailAndPassword(
              email: credential!['email'], password: credential["password"]!);
        } on FirebaseAuthException catch (e) {
          if (e.code == 'account-exists-with-different-credential') {
            BotToast.showText(text: 'The account already exists with a different credential');
          } else if (e.code == 'invalid-credential') {
            BotToast.showText(text: 'Error occurred while accessing credentials. Try again.');
          }
        } catch (e) {
          BotToast.showText(text: 'Error occurred using Google Sign In. Try again.');
        }
        return userCredential;
      }

      if (loginby == "register") {
        return await _auth.createUserWithEmailAndPassword(
            email: credential!['email'], password: credential["password"]);
      }

      if (loginby == "google") {
        // final GoogleSignInAccount? googleSignInAccount =
        //     await _googleSignIn.signIn();
        // if (googleSignInAccount != null) {
        //   final GoogleSignInAuthentication googleSignInAuthentication =
        //       await googleSignInAccount.authentication;
        //   final firebase_auth.AuthCredential googleAuthCredential =
        //       firebase_auth.GoogleAuthProvider.credential(
        //     idToken: googleSignInAuthentication.idToken,
        //     accessToken: googleSignInAuthentication.accessToken,
        //   );
        //   return await firebase_auth.FirebaseAuth.instance
        //       .signInWithCredential(googleAuthCredential);
        // }
        if (kIsWeb) {
          GoogleAuthProvider authProvider = GoogleAuthProvider();

          try {
            userCredential = await _auth.signInWithPopup(authProvider);

            user = userCredential.user;
          } on FirebaseAuthException catch (e) {
            // This used to just print(e) and fall through, leaving
            // globalLogin()'s hardcoded default ("User not found") as the
            // only message shown - completely unrelated to what actually
            // went wrong (most commonly a popup/COOP failure, not a missing
            // account). Surfacing the real reason here instead.
            _errorText = _describe(e);
            print('Google sign-in (web) failed: ${e.code} ${e.message}');
          } catch (e) {
            _errorText = 'Google sign-in failed: $e';
            print('Google sign-in (web) failed: $e');
          }
        } else {
          final GoogleSignIn googleSignIn = GoogleSignIn();

          final GoogleSignInAccount? googleSignInAccount =
              await googleSignIn.signIn();

          if (googleSignInAccount != null) {
            final GoogleSignInAuthentication googleSignInAuthentication =
                await googleSignInAccount.authentication;

            final AuthCredential credential = GoogleAuthProvider.credential(
              accessToken: googleSignInAuthentication.accessToken,
              idToken: googleSignInAuthentication.idToken,
            );

            try {
              userCredential =
                  await _auth.signInWithCredential(credential).timeout(_networkLimit);

              user = userCredential.user;
            } on FirebaseAuthException catch (e) {
              _errorText = e.code == 'invalid-credential'
                  ? 'Google sign-in failed. Please try again.'.tr
                  : _describe(e);
            } on TimeoutException {
              _errorText = _tooSlow;
            } catch (e) {
              _errorText = 'Google sign-in failed. Please try again.'.tr;
            }
          }
        }

        // return user;
        return userCredential;
      }

      if (loginby == "apple") {
        // Apple signs a SHA-256 of this nonce into the identity token;
        // Firebase checks it against the raw value to block replays.
        const String charset =
            '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-._';
        final Random random = Random.secure();
        final String rawNonce = List<String>.generate(
            32, (_) => charset[random.nextInt(charset.length)]).join();
        final String hashedNonce =
            sha256.convert(utf8.encode(rawNonce)).toString();

        final AuthorizationCredentialAppleID appleCredential;
        try {
          appleCredential = await SignInWithApple.getAppleIDCredential(
            scopes: [
              AppleIDAuthorizationScopes.email,
              AppleIDAuthorizationScopes.fullName,
            ],
            nonce: hashedNonce,
          );
        } on SignInWithAppleAuthorizationException catch (e) {
          // Closing the sheet (or no Apple ID on the device) is not an error.
          _errorText = (e.code == AuthorizationErrorCode.canceled ||
                  e.code == AuthorizationErrorCode.unknown)
              ? 'Apple sign-in was cancelled.'
              : 'Apple sign-in failed. Please try again.';
          return null;
        }

        userCredential = await _auth.signInWithCredential(
          OAuthProvider('apple.com').credential(
            idToken: appleCredential.identityToken,
            rawNonce: rawNonce,
          ),
        ).timeout(_networkLimit);

        // Apple shares the name only on the first sign-in, and Firebase
        // does not copy it from the token, so save it now.
        final String fullName =
            [appleCredential.givenName, appleCredential.familyName]
                .whereType<String>()
                .join(' ')
                .trim();
        final User? appleUser = userCredential.user;
        if (appleUser != null &&
            fullName.isNotEmpty &&
            (appleUser.displayName ?? '').isEmpty) {
          await appleUser.updateDisplayName(fullName);
        }
        return userCredential;
      }

      if (loginby == "facebook") {
        // Firebase runs the Facebook sign-in itself, so the app ships no
        // Facebook SDK. Needs the Facebook provider enabled in Firebase.
        final FacebookAuthProvider provider = FacebookAuthProvider();
        return kIsWeb
            ? await FirebaseAuth.instance.signInWithPopup(provider)
            : await FirebaseAuth.instance.signInWithProvider(provider);
      }
    } on TimeoutException {
      _errorText = _tooSlow;
    } on FirebaseAuthException catch (e) {
      _errorText = _describe(e);
      print(_errorText);
    } catch (e) {
      _errorText = e.toString();
      print(_errorText);
    }
  }

  Users _userFromData(Map<String, dynamic> userDataMap, String uid) {
    // Explicit per-user grants, if an admin has set any — `permissions`
    // is absent on every user doc that predates this field, in which
    // case Users.effectivePermissions falls back to the role default.
    final List<dynamic>? permissionsRaw =
        userDataMap['permissions'] as List<dynamic>?;
    final Set<String>? permissions =
        permissionsRaw?.map((dynamic p) => p.toString()).toSet();
    return Users(
        id: userDataMap['id'] ?? uid,
        fullname: userDataMap['fullname'],
        img_token: userDataMap['imgToken'],
        phn_number: userDataMap['phone'] ?? "",
        gmail_id: "",
        fb_id: "",
        applie_id: "",
        email: userDataMap['email'] ?? "",
        phonepinID: "",
        user_type: getUserTypeFromString(userDataMap['userType']?.toString() ?? ''),
        current_language: "",
        current_lat: 0.0,
        isUserSecure: true,
        radiusPreference: 0.0,
        saved_location: "",
        current_lon: 0.0,
        managed_by: "",
        country: userDataMap['Country'],
        shops: [],
        permissions: permissions);
  }

  Future<Users> fetchUserDetails(String? uid) async {
    Users temp;
    CollectionReference UsersDB = Collection.collection('Users');
    print("*****************************");

    // A thrown read (permission-denied, transient network error, etc.)
    // used to propagate out of this Future uncaught — since the caller
    // (getLogedInUserDetails) doesn't await/catch it either, that silently
    // dropped the real profile fetch and left the nav menu stuck on
    // whatever the cached-role fast path had already applied, with no
    // retry. Treating a failed read the same as "no doc" keeps the
    // existing fail-closed behavior below instead of leaving this hanging.
    DocumentSnapshot<Object?>? querySnapshot;
    try {
      querySnapshot = await UsersDB.doc(uid).get();
    } catch (e) {
      print('Error fetching user doc for $uid: $e');
    }
    print(querySnapshot);
    if (querySnapshot != null && querySnapshot.data() != null) {
      // Assuming 'email' is a unique field, so there should be at most one document
      var userDataMap = querySnapshot.data() as Map<String, dynamic>;
      print(userDataMap);
      print("*****************************");
      print("Are we here ?");
      temp = _userFromData(userDataMap, querySnapshot.id);
      print("----------------------------------------------");
      print("User Type: ${temp.user_type}");
      print(temp.fullname);
    } else {
      // Fail closed: a missing/unreadable profile gets no role and no
      // permissions (see [Users.hasPermission] / [enableOrDisableRoutes]),
      // rather than the ADMIN fallback this used to have — a broken
      // profile read should never be more privileged than a working one.
      print("Error fetching user details:");

      temp = Users(
          id: "123",
          fullname: "",
          img_token: "",
          phn_number: "",
          gmail_id: "",
          fb_id: "",
          applie_id: "",
          email: "",
          phonepinID: "",
          user_type: null,
          current_language: "",
          current_lat: 0.0,
          isUserSecure: true,
          radiusPreference: 0.0,
          saved_location: "",
          current_lon: 0.0,
          managed_by: "");
      print("User Details Updated");
      BotToast.showText(text: 'No User Found'.tr);
    }
    return temp;
  }

  bool hasPermission(String permission) =>
      user.value?.hasPermission(permission) ?? false;
}

/// Returns `null` for an unrecognized/missing role string instead of
/// throwing, so a malformed `userType` field fails closed (no role, see
/// the `case null` branch in [AuthService.enableOrDisableRoutes]) rather
/// than crashing the profile fetch entirely.
UserType? getUserTypeFromString(String userTypeString) {
  switch (userTypeString) {
    case 'ADMIN':
      return UserType.ADMIN;
    case 'MERCHANT':
      return UserType.MERCHANT;
    case 'CUSTOMER':
      return UserType.CUSTOMER;
    case 'AFFILIATES':
      return UserType.AFFILIATES;
    case 'COUNTRY_HEAD':
      return UserType.COUNTRY_HEAD;
    case 'SHOP_ADMIN':
      return UserType.SHOP_ADMIN;
    case 'RIDER':
      return UserType.RIDER;
    default:
      return null;
  }
}
