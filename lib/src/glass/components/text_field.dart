// Adapted from compose-miuix-ui GlassTextField.kt
// Copyright 2026, compose-miuix-ui contributors
// SPDX-License-Identifier: Apache-2.0
import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import '../../controls/textfield.dart';

abstract final class MiuixGlassTextFieldDefaults {
  static const insideMargin = MiuixTextFieldDefaults.insideMargin;
  static const cornerRadius = MiuixTextFieldDefaults.cornerRadius;
  static MiuixTextFieldColors textFieldColors(
    BuildContext context, {
    Color? backgroundColor,
    Color? labelColor,
    Color? borderColor,
  }) {
    final c = MiuixTheme.of(context).colors;
    final dark = c.background.computeLuminance() < .5;
    return MiuixTextFieldColors(
      backgroundColor:
          backgroundColor ?? c.onBackground.withAlpha(dark ? 26 : 24),
      labelColor:
          labelColor ?? c.onBackground.withValues(alpha: dark ? .5 : .45),
      borderColor: borderColor ?? c.primary,
    );
  }
}

class MiuixGlassTextField extends StatelessWidget {
  const MiuixGlassTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.onChanged,
    this.label = '',
    this.useLabelAsPlaceholder = false,
    this.enabled = true,
    this.readOnly = false,
    this.textStyle,
    this.leadingIcon,
    this.trailingIcon,
    this.singleLine = false,
    this.maxLines,
    this.minLines,
    this.colors,
    this.cornerRadius = MiuixTextFieldDefaults.cornerRadius,
    this.insideMargin = MiuixTextFieldDefaults.insideMargin,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.onSubmitted,
    this.obscureText = false,
    this.cursorColor,
    this.autofocus = false,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final String label;
  final bool useLabelAsPlaceholder;
  final bool enabled;
  final bool readOnly;
  final TextStyle? textStyle;
  final Widget? leadingIcon;
  final Widget? trailingIcon;
  final bool singleLine;
  final int? maxLines;
  final int? minLines;
  final MiuixTextFieldColors? colors;
  final double cornerRadius;
  final EdgeInsets insideMargin;
  final TextInputType? keyboardType;

  final TextInputAction? textInputAction;

  final TextCapitalization textCapitalization;

  final ValueChanged<String>? onSubmitted;

  final bool obscureText;
  final Color? cursorColor;

  final bool autofocus;
  @override
  Widget build(BuildContext context) => MiuixTextField(
    controller: controller,
    focusNode: focusNode,
    onChanged: onChanged,
    label: label,
    useLabelAsPlaceholder: useLabelAsPlaceholder,
    enabled: enabled,
    readOnly: readOnly,
    textStyle: textStyle,
    leadingIcon: leadingIcon,
    trailingIcon: trailingIcon,
    singleLine: singleLine,
    maxLines: maxLines,
    minLines: minLines,
    colors: colors ?? MiuixGlassTextFieldDefaults.textFieldColors(context),
    cornerRadius: cornerRadius,
    insideMargin: insideMargin,
    keyboardType: keyboardType,
    textInputAction: textInputAction,
    textCapitalization: textCapitalization,
    onSubmitted: onSubmitted,
    obscureText: obscureText,
    cursorColor: cursorColor,
    autofocus: autofocus,
  );
}
