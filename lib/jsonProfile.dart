import 'dart:convert';
import 'dart:io';

import 'package:api_login_flutter/constantSp.dart';
import 'package:api_login_flutter/jsonLogin.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class JsonProfileState extends StatefulWidget {
  const JsonProfileState({super.key});

  @override
  State<JsonProfileState> createState() => _JsonProfileState();
}

class _JsonProfileState extends State<JsonProfileState> {

  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  late String sId, sFirstName, sLastName, sEmail, sContact, sGender, sProfile;
  String sPassword = "";

  int iGroupValue = 0;

  TextEditingController firstNameController = TextEditingController();
  TextEditingController lastNameController  = TextEditingController();
  TextEditingController emailController     = TextEditingController();
  TextEditingController contactController   = TextEditingController();
  TextEditingController passwordController  = TextEditingController();

  File? imageFile;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  // 🔹 FETCH DATA FROM SAME UPDATE API
  Future<void> loadProfile() async {
    var sp = await SharedPreferences.getInstance();
    sId = sp.getString(Constantsp.USER_ID) ?? "";

    var res = await http.post(
      Uri.parse(Constantsp.UPDATE_URL),
      body: {"userid": sId},
    );

    var json = jsonDecode(res.body);

    if (json["status"] == true && json["mode"] == "fetch") {
      var user = json["data"];

      setState(() {
        sFirstName = user["firstname"];
        sLastName  = user["lastname"];
        sEmail     = user["email"];
        sContact   = user["contact"];
        sGender    = user["gender"];
        sProfile   = user["profile"] ?? "";

        if (sGender == "Male") iGroupValue = 0;
        else if (sGender == "Female") iGroupValue = 1;
        else iGroupValue = 2;

        firstNameController.text = sFirstName;
        lastNameController.text  = sLastName;
        emailController.text     = sEmail;
        contactController.text   = sContact;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Profile")),
      body: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            children: [

              const SizedBox(height: 20),

              GestureDetector(
                onTap: showPicker,
                child: CircleAvatar(
                  radius: 55,
                  backgroundImage: imageFile != null
                      ? FileImage(imageFile!)
                      : sProfile.isNotEmpty
                          ? NetworkImage("${Constantsp.BASE_URL}/uploads/$sProfile")
                          : const AssetImage("asset/icons/application.png")
                              as ImageProvider,
                ),
              ),

              buildField(firstNameController, "First Name"),
              buildField(lastNameController, "Last Name"),
              buildField(emailController, "Email"),
              buildField(contactController, "Contact"),

              Padding(
                padding: const EdgeInsets.all(10),
                child: TextFormField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: "New Password",
                    border: OutlineInputBorder(),
                  ),
                ),
              ),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  radio("Male", 0),
                  radio("Female", 1),
                  radio("Transgender", 2),
                ],
              ),

              ElevatedButton(
                onPressed: () async {
                  if (formKey.currentState!.validate()) {
                    var conn = await Connectivity().checkConnectivity();
                    if (conn != ConnectivityResult.none) {
                      updateProfile();
                    }
                  }
                },
                child: const Text("Update"),
              ),

              ElevatedButton(
                onPressed: () async {
                  var sp = await SharedPreferences.getInstance();
                  sp.clear();
                  Navigator.pushReplacement(context,
                      MaterialPageRoute(builder: (_) => JsonLoginState()));
                },
                child: const Text("Logout"),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget buildField(TextEditingController controller, String hint) {
    return Padding(
      padding: const EdgeInsets.all(10),
      child: TextFormField(
        controller: controller,
        validator: (v) => v!.isEmpty ? "Required" : null,
        decoration: InputDecoration(labelText: hint, border: OutlineInputBorder()),
      ),
    );
  }

  Widget radio(String text, int value) {
    return Row(
      children: [
        Radio(
          value: value,
          groupValue: iGroupValue,
          onChanged: (v) {
            setState(() {
              iGroupValue = value;
              sGender = text;
            });
          },
        ),
        Text(text)
      ],
    );
  }

  void showPicker() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Select Image"),
        actions: [
          TextButton(onPressed: pickCamera, child: const Text("Camera")),
          TextButton(onPressed: pickGallery, child: const Text("Gallery")),
        ],
      ),
    );
  }

  Future pickGallery() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file != null) setState(() => imageFile = File(file.path));
  }

  Future pickCamera() async {
    final file = await ImagePicker().pickImage(source: ImageSource.camera);
    if (file != null) setState(() => imageFile = File(file.path));
  }

  Future<void> updateProfile() async {
    var map = {
      "userid": sId,
      "firstname": firstNameController.text,
      "lastname": lastNameController.text,
      "email": emailController.text,
      "contact": contactController.text,
      "gender": sGender,
      "password": passwordController.text
    };

    if (imageFile != null) {
      var request = http.MultipartRequest("POST", Uri.parse(Constantsp.UPDATE_URL));
      request.fields.addAll(map);
      request.files.add(await http.MultipartFile.fromPath("file", imageFile!.path));

      var res = await http.Response.fromStream(await request.send());
      var json = jsonDecode(res.body);

      Fluttertoast.showToast(msg: json["message"]);
    } else {
      var res = await http.post(Uri.parse(Constantsp.UPDATE_URL), body: map);
      var json = jsonDecode(res.body);
      Fluttertoast.showToast(msg: json["message"]);
    }

    await loadProfile();   // 🔥 Reload after update
  }
}
