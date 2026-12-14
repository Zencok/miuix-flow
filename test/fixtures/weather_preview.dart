import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:miuix_flow/miuix_flow.dart';

class WeatherPreview extends StatefulWidget {
  const WeatherPreview({super.key});
  @override
  State<WeatherPreview> createState() => _WeatherPreviewState();
}

class _WeatherPreviewState extends State<WeatherPreview> {
  final sky = MiuixLayerBackdrop();
  int selected = 0;
  @override
  void dispose() {
    sky.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? Colors.white : const Color(0xff102852);
    final muted = ink.withValues(alpha: .74);
    Widget label(
      String text,
      double size, {
      bool secondary = false,
      FontWeight weight = FontWeight.w500,
    }) => Text(
      text,
      style: TextStyle(
        color: secondary ? muted : ink,
        fontSize: size,
        fontWeight: weight,
        height: 1.2,
      ),
    );
    Widget panel(Widget child) => MiuixGlassPanel(
      backdrop: sky,
      material: MiuixGlassMaterials.puredThinGlass(dark),
      shape: const MiuixGlassShape(cornerRadius: 26),
      child: Padding(padding: const EdgeInsets.all(20), child: child),
    );
    Widget metric(IconData icon, String title, String value) => Expanded(
      child: panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 19, color: muted),
                const SizedBox(width: 7),
                label(title, 15, secondary: true),
              ],
            ),
            const SizedBox(height: 13),
            label(value, 27),
          ],
        ),
      ),
    );
    final hours = dark
        ? ['现在', '21时', '22时', '23时', '明天']
        : ['现在', '10时', '11时', '12时', '13时'];
    final temps = dark ? [21, 20, 20, 19, 18] : [26, 27, 28, 29, 29];
    return Stack(
      fit: StackFit.expand,
      children: [
        MiuixLayerBackdropCapture(
          backdrop: sky,
          child: CustomPaint(painter: _Sky(dark)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 96,
                child: Row(
                  children: [
                    label('杭州', 32, weight: FontWeight.w600),
                    const SizedBox(width: 6),
                    MiuixIcon(
                      vector: MiuixIcons.os4.location,
                      size: 20,
                      tint: ink,
                    ),
                    const Spacer(),
                    MiuixGlassIconButton(
                      backdrop: sky,
                      onPressed: () {},
                      child: MiuixIcon(vector: MiuixIcons.os4.more, tint: ink),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              label('${temps.first}°', 90, weight: FontWeight.w300),
              label('晴朗   29° / 18°', 18),
              const Spacer(),
              panel(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    label('逐时预报', 16, weight: FontWeight.w600),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (var i = 0; i < hours.length; i++)
                          SizedBox(
                            width: 48,
                            child: Column(
                              children: [
                                label(hours[i], 14, secondary: true),
                                const SizedBox(height: 12),
                                Icon(
                                  i == 2 || i == 3
                                      ? Icons.cloud_rounded
                                      : dark
                                      ? Icons.nightlight_round
                                      : Icons.wb_sunny_rounded,
                                  size: 25,
                                  color: dark
                                      ? const Color(0xfff5f3ff)
                                      : i == 2 || i == 3
                                      ? const Color(0xff6587ab)
                                      : const Color(0xffee8700),
                                ),
                                const SizedBox(height: 12),
                                label('${temps[i]}°', 18),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  metric(Icons.air_rounded, '风速', '6 km/h'),
                  const SizedBox(width: 14),
                  metric(Icons.water_drop_outlined, '湿度', dark ? '64%' : '52%'),
                ],
              ),
              const SizedBox(height: 32),
              MiuixGlassNavigationBar(
                backdrop: sky,
                selectedIndex: selected,
                onSelect: (i) => setState(() => selected = i),
                items: const [
                  MiuixGlassNavigationItem(
                    icon: Icon(Icons.cloud_outlined),
                    label: '天气',
                  ),
                  MiuixGlassNavigationItem(
                    icon: Icon(Icons.map_outlined),
                    label: '地图',
                  ),
                  MiuixGlassNavigationItem(
                    icon: Icon(Icons.location_city_rounded),
                    label: '城市',
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Sky extends CustomPainter {
  const _Sky(this.dark);
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xff101a45), Color(0xff5551a4), Color(0xffff9985)]
              : const [Color(0xff9cd3ff), Color(0xffffefd6), Color(0xffffbfa3)],
          stops: const [0, .47, .68],
        ).createShader(rect),
    );
    if (dark) {
      final rand = math.Random(27);
      for (var i = 0; i < 85; i++) {
        canvas.drawCircle(
          Offset(
            rand.nextDouble() * size.width,
            rand.nextDouble() * size.height * .43,
          ),
          rand.nextDouble() * .95,
          Paint()..color = const Color(0x99ffffff),
        );
      }
    }
    final center = Offset(size.width * .735, size.height * .255);
    canvas.drawCircle(
      center,
      100,
      Paint()
        ..shader = RadialGradient(
          colors: [
            dark ? const Color(0x88b2bfff) : const Color(0xffffe282),
            const Color(0x00ffffef),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: 100)),
    );
    canvas.drawCircle(
      center,
      43,
      Paint()..color = dark ? const Color(0xfff2f5ff) : const Color(0xfffff5c6),
    );
    final colors = dark
        ? const [0xff785f9a, 0xff454583, 0xff2e3167, 0xff191c44, 0xff10142e]
        : const [0xffadbde1, 0xff849fd6, 0xff638bc9, 0xff4874b9, 0xff365a97];
    for (int i = 0; i < colors.length; i++) {
      final path = Path()..moveTo(0, size.height);
      for (int x = 0; x <= size.width.ceil(); x++) {
        final y =
            size.height * (.42 + .112 * i) +
            44 * math.sin(x * .012 + i * 2.1) +
            9 * math.sin(x * .027 + i);
        path.lineTo(x.toDouble(), y);
      }
      path.lineTo(size.width, size.height);
      canvas.drawPath(path..close(), Paint()..color = Color(colors[i]));
    }
  }

  @override
  bool shouldRepaint(_Sky oldDelegate) => dark != oldDelegate.dark;
}
