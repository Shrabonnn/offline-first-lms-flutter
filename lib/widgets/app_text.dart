import 'package:flutter/material.dart';

import '../res/app_colors.dart';
import '../utils/app_size.dart';

class AppText extends StatelessWidget {
  const AppText(
      this.text, {
        super.key,
        this.color,
        this.size,
        this.height,
        this.weight,
        this.align,
        this.maxLines,
        this.overflow,
        this.letterSpacing,
        this.decoration,
      });

  final String text;
  final Color? color;
  final double? size;
  final double? height;
  final FontWeight? weight;
  final TextAlign? align;
  final int? maxLines;
  final TextOverflow? overflow;
  final double? letterSpacing;
  final TextDecoration? decoration;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: align,
      maxLines: maxLines,
      overflow: overflow ?? (maxLines != null ? TextOverflow.ellipsis : null),
      style: TextStyle(
        color: color ?? AppColors.textPrimary,
        fontSize: size ?? AppSizes.body,
        height: height,
        fontWeight: weight ?? FontWeight.normal,
        letterSpacing: letterSpacing,
        decoration: decoration,
      ),
    );
  }
}