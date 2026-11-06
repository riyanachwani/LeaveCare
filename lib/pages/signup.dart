import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:leavecare/utils/routes.dart';
import 'package:leavecare/utils/auth_errors.dart';
import 'package:leavecare/utils/validators.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({Key? key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  /// Creates the Firebase account and the user's Firestore document.
  /// Throws a [FirebaseAuthException] when the account cannot be created.
  static Future<User?> signUp(
      {required String email, required String password}) async {
    UserCredential userCredential =
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    // Create a new document in the 'users' collection with the user's ID
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userCredential.user!.uid)
        .set({
      'Email': email, // Store user's email
      'Phone Number': null,
      'Department': null,
    });

    return userCredential.user;
  }

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscureText = true;
  bool _isLoading = false;
  final _formKey = GlobalKey<FormState>();

  void moveToLogin(BuildContext context) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      if (!mounted) return;
      // The new account is already signed in, so go straight home
      Navigator.pushReplacementNamed(this.context, MyRoutes.homeRoute);
    } on FirebaseAuthException catch (e) {
      debugPrint("Error signing up: ${e.code}");
      _showAlertDialog(authErrorMessage(e.code));
    } catch (e) {
      debugPrint("Error signing up: $e");
      _showAlertDialog(authErrorMessage(''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _showAlertDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Sign Up Failed"),
        content: Text(
          message,
          style: TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: Colors.white,
        centerTitle: true,
        title: SvgPicture.asset(
          "assets/images/completelogo.svg",
          width: 300,
          height: 60,
        ),
      ),
      body: Material(
        color: Colors.white,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Center(
                      child: SvgPicture.asset(
                        "assets/images/signup.svg",
                        fit: BoxFit.cover,
                        width: 500,
                        height: 420,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 30),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Sign Up",
                            style: TextStyle(
                              fontSize: 35,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(
                            height: 10,
                          ), // Add some space between widgets
                          GestureDetector(
                            onTap: () {
                              // Navigate to login page when clicked
                              Navigator.pushNamed(context, MyRoutes.loginRoute);
                            },
                            child: Text(
                              "Already Signed Up? Login",
                              style: TextStyle(
                                fontSize: 18,
                                color: Color(
                                    0xFF417141), // Use the color code you provided
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: 16, horizontal: 32),
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _emailController,
                            decoration: const InputDecoration(
                              hintText: "Enter Email",
                              labelText: "Email",
                              labelStyle: TextStyle(fontSize: 20),
                              hintStyle: TextStyle(fontSize: 22),
                            ),
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            validator: (value) => Validators.email(value),
                          ),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscureText,
                            decoration: InputDecoration(
                              hintText: "Enter Password",
                              labelText: "Password",
                              labelStyle: TextStyle(fontSize: 20),
                              hintStyle: TextStyle(fontSize: 22),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureText
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                  color: Colors.grey,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscureText = !_obscureText;
                                  });
                                },
                              ),
                            ),
                            autofillHints: const [AutofillHints.newPassword],
                            validator: (value) => Validators.password(value),
                          ),
                          TextFormField(
                            controller: _confirmPasswordController,
                            obscureText: _obscureText,
                            decoration: const InputDecoration(
                              hintText: "Re-enter Password",
                              labelText: "Confirm Password",
                              labelStyle: TextStyle(fontSize: 20),
                              hintStyle: TextStyle(fontSize: 22),
                            ),
                            validator: (value) => Validators.confirmPassword(
                                value, _passwordController.text),
                          ),
                          const SizedBox(height: 30.0),
                          Material(
                            color: Color(0xFF69BF6F),
                            borderRadius: BorderRadius.circular(8),
                            child: InkWell(
                              onTap: _isLoading
                                  ? null
                                  : () => moveToLogin(context),
                              child: AnimatedContainer(
                                duration: const Duration(seconds: 1),
                                width: 150,
                                height: 50,
                                alignment: Alignment.center,
                                child: _isLoading
                                    ? const SizedBox(
                                        height: 24,
                                        width: 24,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text(
                                        "Sign Up",
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 22,
                                          color: Colors.white,
                                        ),
                                      ),
                              ),
                            ),
                          )
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
