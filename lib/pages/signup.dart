import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:leavecare/utils/routes.dart';
import 'package:leavecare/utils/auth_errors.dart';
import 'package:leavecare/utils/validators.dart';
import 'package:leavecare/widget/auth_layout.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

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
          style: const TextStyle(fontSize: 16),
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
    return Form(
      key: _formKey,
      child: AuthLayout(
        illustration: 'assets/images/signup.svg',
        title: 'Create your account',
        subtitle: 'Set up LeaveCare in under a minute.',
        footer: AuthFooterLink(
          question: 'Already have an account?',
          action: 'Log in',
          onTap: () =>
              Navigator.pushReplacementNamed(context, MyRoutes.loginRoute),
        ),
        children: [
          TextFormField(
            controller: _emailController,
            decoration: const InputDecoration(
              labelText: 'Work email',
              hintText: 'you@company.com',
              prefixIcon: Icon(Icons.mail_outline_rounded),
            ),
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            validator: (value) => Validators.email(value),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscureText,
            decoration: InputDecoration(
              labelText: 'Password',
              helperText: 'At least 6 characters',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                tooltip: _obscureText ? 'Show password' : 'Hide password',
                icon: Icon(_obscureText
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined),
                onPressed: () => setState(() => _obscureText = !_obscureText),
              ),
            ),
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            validator: (value) => Validators.password(value),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _confirmPasswordController,
            obscureText: _obscureText,
            decoration: const InputDecoration(
              labelText: 'Confirm password',
              prefixIcon: Icon(Icons.verified_user_outlined),
            ),
            onFieldSubmitted: (_) => moveToLogin(context),
            validator: (value) =>
                Validators.confirmPassword(value, _passwordController.text),
          ),
          const SizedBox(height: 28),
          LoadingButton(
            label: 'Create account',
            icon: Icons.arrow_forward_rounded,
            isLoading: _isLoading,
            onPressed: () => moveToLogin(context),
          ),
        ],
      ),
    );
  }
}
