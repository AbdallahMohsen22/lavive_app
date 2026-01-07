import 'dart:convert';
import 'dart:typed_data';

void main() {
  String hexStr = "C77B1FF26AEFCA1DC86053C0A68E553E25338D25";
  List<int> bytes = [];
  for (int i = 0; i < hexStr.length; i += 2) {
    String part = hexStr.substring(i, i + 2);
    bytes.add(int.parse(part, radix: 16));
  }
  String base64Str = base64.encode(bytes);
  print(base64Str);
}
