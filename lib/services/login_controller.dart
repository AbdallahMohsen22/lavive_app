import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:vegesea/models/user_details.dart';

import '../cubits/auth_cubit/auth_cubit.dart';
import '../models/user_model.dart';

class LoginController with ChangeNotifier {
  // object
  var _googleSignIn = GoogleSignIn();
  GoogleSignInAccount? googleSignInAccount;
  UserDetails? userDetails;

  // fucntion for google login
  googleLogin(BuildContext context) async {
    try {
      this.googleSignInAccount = await _googleSignIn.signIn();
      if (this.googleSignInAccount != null) {
        this.userDetails = UserDetails(
          displayName: this.googleSignInAccount!.displayName,
          email: this.googleSignInAccount!.email,
          photoURL: this.googleSignInAccount!.photoUrl,
        );
        log("Google Sign-In Success: ${userDetails!.displayName}");
        log("Google Sign-In Success: ${userDetails!.email}");
        log("Google Sign-In Success: ${userDetails!.photoURL}");

        // Create a UserModel object with the user details
        UserModel user = UserModel(
          name: userDetails!.displayName,
          email: userDetails!.email,
          image: userDetails!.photoURL,
          // Add any other required fields here
        );

        // Call the socialLoginUser method in AuthCubit
        AuthCubit authCubit = AuthCubit();
        await authCubit.socialLoginUser(user, context);

        notifyListeners();
      }
    } catch (e, stackTrace) {
      log("Google Sign-In Error: $e");
      log("Stack Trace: $stackTrace");
    }
  }

  // function for facebook login
  facebooklogin(BuildContext context) async {
    var result = await FacebookAuth.i.login(
      permissions: ["public_profile", "email"],
    );

    // check the status of our login
    if (result.status == LoginStatus.success) {
      final requestData = await FacebookAuth.i.getUserData(
        fields: "email, name, picture",
      );

      this.userDetails = new UserDetails(
        displayName: requestData["name"],
        email: requestData["email"],
        photoURL: requestData["picture"]["data"]["url"] ?? " ",
      );
      log("Facebook Sign-In Success: ${userDetails!.displayName}");
      log("Facebook Sign-In Success: ${userDetails!.email}");
      log("Facebook Sign-In Success: ${userDetails!.photoURL}");

      // Create a UserModel object with the user details
      UserModel user = UserModel(
        name: userDetails!.displayName,
        email: userDetails!.email,
        image: userDetails!.photoURL,
        // Add any other required fields here
      );

      // Call the socialLoginUser method in AuthCubit
      AuthCubit authCubit = AuthCubit();
      await authCubit.socialLoginUser(user, context);

      notifyListeners();
    }
  }

  // logout

  logout() async {
    this.googleSignInAccount = await _googleSignIn.signOut();
    await FacebookAuth.i.logOut();
    userDetails = null;
    notifyListeners();
  }
}