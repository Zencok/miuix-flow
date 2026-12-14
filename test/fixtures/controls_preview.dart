// Miuix Flow — SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:miuix_flow/miuix_flow.dart';

class ControlsPreview extends StatelessWidget {
  const ControlsPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = MiuixTheme.of(context).colors;
    final label = TextStyle(fontSize: 17, color: colors.onSurface);

    Widget section(String title, List<Widget> children) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 9),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: colors.onSurfaceVariantSummary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: colors.surfaceContainer,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              for (final (index, child) in children.indexed) ...[
                if (index > 0)
                  Divider(height: 1, thickness: 0.5, color: colors.dividerLine),
                child,
              ],
            ],
          ),
        ),
      ],
    );

    Widget row(String title, Widget control, {IconData? icon, Color? tint}) =>
        SizedBox(
          height: icon == null ? 55 : 66,
          child: Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: tint,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, size: 21, color: Colors.white),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(child: Text(title, style: label)),
              control,
            ],
          ),
        );

    return Column(
      children: [
        section('声音与振动', [
          row(
            '静音模式',
            MiuixSwitch(value: false, onChanged: (_) {}),
            icon: Icons.notifications_off_rounded,
            tint: const Color(0xFFFF9250),
          ),
          row(
            '来电时振动',
            MiuixSwitch(value: true, onChanged: (_) {}),
            icon: Icons.vibration_rounded,
            tint: const Color(0xFF447BFF),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: Text('铃声音量', style: label)),
                    Text(
                      '65%',
                      style: label.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: MiuixSlider(value: 0.65, onValueChanged: (_) {}),
                ),
              ],
            ),
          ),
        ]),
        const SizedBox(height: 14),
        section('触感强度', [
          for (final intensity in ['轻柔', '标准', '强烈'])
            row(
              intensity,
              MiuixRadioButton(selected: intensity == '标准', onChanged: (_) {}),
            ),
        ]),
        const SizedBox(height: 14),
        section('系统音效', [
          row('锁屏提示音', MiuixCheckbox(value: true, onChanged: (_) {})),
          row('点按提示音', MiuixCheckbox(value: false, onChanged: (_) {})),
        ]),
      ],
    );
  }
}
