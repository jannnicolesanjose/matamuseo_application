import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:matamuseo/models/user.dart';
import 'package:matamuseo/screens/authentication/authenticate.dart';
import 'home/home.dart';

class Wrapper extends StatelessWidget {
  const Wrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<VisitorUser?>(context);

    if (user == null) {
      return Authenticate();
    } else {
      return Home();
    }
  }
}
