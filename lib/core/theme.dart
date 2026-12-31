import 'package:flutter/material.dart';

/// 设计 token（取自设计稿「06 设计规范」）。
abstract final class SColors {
  static const bg = Color(0xFF0F0E0E);
  static const surface = Color(0xFF151412);
  static const blank = Color(0xFF1B1916);
  static const text = Color(0xFFF4EFE4);
  static const gold = Color(0xFFE8C268);
  static const green = Color(0xFF82A88E);
  static const coral = Color(0xFFD77A69);
}

abstract final class SFonts {
  /// 打包的思源宋体 Bold 子集（SIL OFL 1.1）
  static const serif = 'SourceHanSerifSC';
}

/// 展示文案用衬线体（留白槽文字 / 主视觉标题 / 品牌）。
TextStyle serifStyle({
  double size = 32,
  Color color = SColors.text,
  FontWeight weight = FontWeight.w700,
  double height = 1.5,
}) {
  return TextStyle(
    fontFamily: SFonts.serif,
    fontFamilyFallback: const ['Noto Serif CJK SC', 'Noto Serif SC', 'serif'],
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  );
}
