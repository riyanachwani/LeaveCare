import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:leavecare/utils/routes.dart';
import 'package:leavecare/utils/auth_errors.dart';
import 'package:leavecare/utils/validators.dart';
import 'package:leavecare/widget/auth_layout.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscureText = true;
  bool _isLoading = false;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  void moveToHome(BuildContext context) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text);
      if (!mounted) return;
      Navigator.of(this.context).pushReplacementNamed(MyRoutes.homeRoute);
    } on FirebaseAuthException catch (e) {
      debugPrint("Error logging in: ${e.code}"); // Log the error for debugging
      _showAlertDialog(authErrorMessage(e.code));
    } catch (e) {
      debugPrint("Error logging in: $e");
      _showAlertDialog(authErrorMessage(''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showAlertDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Login Failed"),
        content: Text(
          message,
          style: const TextStyle(fontSize: 16), // Increase text size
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
        illustration: 'assets/images/login.svg',
        title: 'Welcome back',
        subtitle: 'Log in to request leave and check on your team.',
        footer: AuthFooterLink(
          question: 'New to LeaveCare?',
          action: 'Create an account',
          onTap: () => Navigator.pushNamed(context, MyRoutes.signupRoute),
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
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                tooltip: _obscureText ? 'Show password' : 'Hide password',
                icon: Icon(_obscureText
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined),
                onPressed: () => setState(() => _obscureText = !_obscureText),
              ),
            ),
            autofillHints: const [AutofillHints.password],
            onFieldSubmitted: (_) => moveToHome(context),
            validator: (value) => Validators.required(value, 'Password'),
          ),
          const SizedBox(height: 28),
          LoadingButton(
            label: 'Log in',
            icon: Icons.arrow_forward_rounded,
            isLoading: _isLoading,
            onPressed: () => moveToHome(context),
          ),
        ],
      ),
    );
  }
}
