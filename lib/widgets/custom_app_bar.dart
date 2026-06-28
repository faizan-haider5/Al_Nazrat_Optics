import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool isArabicTitle;
  final bool isGoldGradient;
  final List<Widget>? actions;
  final Widget? leading;
  final double height;

  const CustomAppBar({
    Key? key,
    required this.title,
    this.isArabicTitle = false,
    this.isGoldGradient = false,
    this.actions,
    this.leading,
    this.height = kToolbarHeight,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: isGoldGradient
            ? const LinearGradient(
                colors: [Color(0xFFC9A84C), Color(0xFFF0D080)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              )
            : const LinearGradient(
                colors: [Color(0xFF0A1628), Color(0xFF1E3A5F)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0.0,
        title: Text(
          title,
          style: isArabicTitle
              ? GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                  color: isGoldGradient ? const Color(0xFF0A1628) : Colors.white,
                )
              : GoogleFonts.playfairDisplay(
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                  color: isGoldGradient ? const Color(0xFF0A1628) : Colors.white,
                ),
        ),
        leading: leading ?? (Navigator.canPop(context)
            ? IconButton(
                icon: Icon(
                  Icons.arrow_back_ios_new,
                  color: isGoldGradient ? const Color(0xFF0A1628) : Colors.white,
                  size: 18,
                ),
                onPressed: () => Navigator.pop(context),
              )
            : null),
        actions: actions,
      ),
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(height);
}
