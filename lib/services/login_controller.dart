import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:vegesea/models/user_details.dart';

import '../models/user_model.dart';

class LoginController with ChangeNotifier {
  // object
  final _googleSignIn = GoogleSignIn();
  GoogleSignInAccount? googleSignInAccount;
  UserDetails? userDetails;

  // fucntion for google login
  Future<UserModel?> googleLogin() async {
    try {
      googleSignInAccount = await _googleSignIn.signIn();
      if (googleSignInAccount != null) {
        userDetails = UserDetails(
          displayName: googleSignInAccount!.displayName,
          email: googleSignInAccount!.email,
          photoURL: googleSignInAccount!.photoUrl,
        );
        log("Google Sign-In Success: ${userDetails!.displayName}");

        // Create a UserModel object with the user details
        UserModel user = UserModel(
          name: userDetails!.displayName,
          email: userDetails!.email,
          image: userDetails!.photoURL,
        );

        notifyListeners();
        return user;
      }
    } catch (e, stackTrace) {
      log("Google Sign-In Error: $e");
      log("Stack Trace: $stackTrace");
    }
    return null;
  }

  // function for facebook login
  Future<UserModel?> facebooklogin() async {
    try {
      var result = await FacebookAuth.i.login(
        permissions: ["public_profile", "email"],
      );

      // check the status of our login
      if (result.status == LoginStatus.success) {
        final requestData = await FacebookAuth.i.getUserData(
          fields: "email, name, picture",
        );

        userDetails = UserDetails(
          displayName: requestData["name"],
          email: requestData["email"],
          photoURL: requestData["picture"]["data"]["url"] ?? " ",
        );
        log("Facebook Sign-In Success: ${userDetails!.displayName}");

        // Create a UserModel object with the user details
        UserModel user = UserModel(
          name: userDetails!.displayName,
          email: userDetails!.email,
          image: userDetails!.photoURL,
        );

        notifyListeners();
        return user;
      }
    } catch (e, stackTrace) {
      log("Facebook Sign-In Error: $e");
      log("Stack Trace: $stackTrace");
    }
    return null;
  }

  // logout
  logout() async {
    googleSignInAccount = await _googleSignIn.signOut();
    await FacebookAuth.i.logOut();
    userDetails = null;
    notifyListeners();
  }
}
