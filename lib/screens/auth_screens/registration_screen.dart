import 'package:flutter/material.dart';
import 'package:garbage_collection_app/constants/app_colors.dart';
import 'package:garbage_collection_app/data/local_auth.dart';
import 'package:garbage_collection_app/screens/auth_screens/login_screen.dart';
import 'package:garbage_collection_app/services/account_service.dart';
import 'package:garbage_collection_app/widgets/button_widget.dart';
import 'package:garbage_collection_app/widgets/input_widget.dart';
import 'package:google_fonts/google_fonts.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _pickupAreaController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  bool _isSubmitting = false;

  final AccountService _authServices = AccountService();

  @override
  void dispose() {
    _scrollController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _pickupAreaController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    if (_isSubmitting) return;

    if (_passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Passwords do not match')));
      return;
    }

    if (_addressController.text.trim().isEmpty ||
        _pickupAreaController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter your pickup address and pickup area.'),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final user = await _authServices.signUp(
        firstName: _firstNameController.text,
        lastName: _lastNameController.text,
        email: _emailController.text,
        password: _passwordController.text,
        phone: _phoneController.text,
        address: _addressController.text,
        pickupArea: _pickupAreaController.text,
      );

      if (!mounted) return;
      if (user != null) {
        if (LocalAuth.instance.currentUser == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Account created. Confirm your email, then sign in.',
              ),
            ),
          );
        }
        Navigator.of(context).popUntil((route) => route.isFirst);
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Error creating account')));
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Sign up failed: $error')));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Scrollbar(
              controller: _scrollController,
              thumbVisibility: true,
              interactive: true,
              child: SingleChildScrollView(
                controller: _scrollController,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 24,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Container(
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade200),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.06),
                                blurRadius: 24,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Center(
                                child: Image.asset(
                                  'assets/images/i2.png',
                                  height: 80,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Create Your Account',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.poppins(
                                  color: AppColors.green,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 24),
                              InputWidget(
                                obscureText: false,
                                controller: _firstNameController,
                                hintText: 'First Name',
                                outlined: true,
                              ),
                              const SizedBox(height: 16),
                              InputWidget(
                                obscureText: false,
                                controller: _lastNameController,
                                hintText: 'Last Name',
                                outlined: true,
                              ),
                              const SizedBox(height: 16),
                              InputWidget(
                                obscureText: false,
                                controller: _phoneController,
                                hintText: 'Phone Number',
                                outlined: true,
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _addressController,
                                maxLines: 2,
                                decoration: _registrationInputDecoration(
                                  labelText: 'Pickup Address',
                                  hintText: 'Street, house number, or landmark',
                                ),
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _pickupAreaController,
                                decoration: _registrationInputDecoration(
                                  labelText: 'Pickup Area',
                                  hintText:
                                      'Type your neighborhood or community',
                                ),
                              ),
                              const SizedBox(height: 16),
                              InputWidget(
                                obscureText: false,
                                controller: _emailController,
                                hintText: 'Email',
                                outlined: true,
                              ),
                              const SizedBox(height: 16),
                              InputWidget(
                                obscureText: true,
                                controller: _passwordController,
                                hintText: 'Password',
                                outlined: true,
                              ),
                              const SizedBox(height: 16),
                              InputWidget(
                                obscureText: true,
                                controller: _confirmPasswordController,
                                hintText: 'Confirm Password',
                                outlined: true,
                              ),
                              const SizedBox(height: 24),
                              ButtonWidget(
                                name: _isSubmitting
                                    ? 'Creating Account...'
                                    : 'Sign Up',
                                onPressed: _signUp,
                                color: AppColors.green,
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: Text(
                                      'Already have an account?',
                                      style: GoogleFonts.poppins(
                                        color: Colors.grey,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      Navigator.pushReplacement(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => LoginScreen(),
                                        ),
                                      );
                                    },
                                    child: Text(
                                      'Login',
                                      style: GoogleFonts.poppins(
                                        color: AppColors.green,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  InputDecoration _registrationInputDecoration({
    required String labelText,
    required String hintText,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: Colors.grey.shade300),
    );

    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      filled: true,
      fillColor: AppColors.white,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.green),
      ),
    );
  }
}
