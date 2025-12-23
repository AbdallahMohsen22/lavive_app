class UserModel {
  String? name, email, deviceToken, password, phone;
  dynamic image;

  UserModel(
      {this.image,
      this.name,
      this.password,
      this.email,
      this.phone,
      this.deviceToken});

  Map<String, dynamic> toJson() {
    return {
      "image": image,
      "name": name,
      "password": password,
      "email": email,
      "phone": phone,
      "device_token": deviceToken
    };
  }
}
