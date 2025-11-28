import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

Future<String> uploadImage(File imageFile) async {
  final url = Uri.parse('http://192.168.1.X:5000/predict'); // Replace with your local network IP

  var request = http.MultipartRequest('POST', url);
  request.files.add(await http.MultipartFile.fromPath('image', imageFile.path));

  var response = await request.send();

  if (response.statusCode == 200) {
    var jsonResponse = await response.stream.bytesToString();
    var data = jsonDecode(jsonResponse);
    return 'Prediction: ${data['prediction']}';
  } else {
    return 'Error: Could not connect';
  }
}