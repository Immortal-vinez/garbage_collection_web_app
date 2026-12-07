import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class InputWidget extends StatefulWidget {
  final bool obscureText;
  final TextEditingController controller;
  final String hintText;
  final bool outlined;

  const InputWidget({
    super.key,
    required this.obscureText,
    required this.controller,
    required this.hintText,
    this.outlined = false,
  });

  @override
  State<InputWidget> createState() => _InputWidgetState();
}

class _InputWidgetState extends State<InputWidget> {
  late bool _obscureText = widget.obscureText;

  @override
  Widget build(BuildContext context) {
    final outlineBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: Colors.grey.shade300),
    );

    return TextFormField(
      obscureText: _obscureText,
      controller: widget.controller,
      decoration: InputDecoration(
        hintText: widget.hintText,
        fillColor: widget.outlined ? Colors.white : Colors.grey.shade200,
        filled: true,
        hintStyle: GoogleFonts.poppins(
          color: Colors.grey,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        suffixIcon: widget.obscureText
            ? IconButton(
                icon: Icon(
                  _obscureText ? Icons.visibility_off : Icons.visibility,
                ),
                onPressed: () {
                  setState(() => _obscureText = !_obscureText);
                },
              )
            : null,
        border: widget.outlined ? outlineBorder : InputBorder.none,
        enabledBorder: widget.outlined ? outlineBorder : InputBorder.none,
        focusedBorder: widget.outlined
            ? outlineBorder.copyWith(
                borderSide: const BorderSide(color: Color(0xFF16834A)),
              )
            : InputBorder.none,
      ),
    );
  }
}
