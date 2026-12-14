import 'package:flutter_test/flutter_test.dart';
import 'package:miuix_flow/blur.dart' as blur;
import 'package:miuix_flow/color.dart' as color;
import 'package:miuix_flow/controls.dart' as controls;
import 'package:miuix_flow/foundation.dart' as foundation;
import 'package:miuix_flow/glass.dart' as glass;
import 'package:miuix_flow/icons.dart' as icons;
import 'package:miuix_flow/layout.dart' as layout;
import 'package:miuix_flow/miuix_flow.dart';
import 'package:miuix_flow/navigation.dart' as navigation;
import 'package:miuix_flow/overlays.dart' as overlays;
import 'package:miuix_flow/pickers.dart' as pickers;
import 'package:miuix_flow/preferences.dart' as preferences;
import 'package:miuix_flow/theme.dart' as theme;

void main() {
  test('module imports share the public types of the combined library', () {
    expect(blur.MiuixLayerBackdrop, MiuixLayerBackdrop);
    expect(color.Hsv, Hsv);
    expect(controls.MiuixButton, MiuixButton);
    expect(foundation.MiuixSquircleBorder, MiuixSquircleBorder);
    expect(glass.MiuixGlassCard, MiuixGlassCard);
    expect(icons.MiuixIcons, MiuixIcons);
    expect(layout.MiuixScaffold, MiuixScaffold);
    expect(navigation.MiuixNavigationBar, MiuixNavigationBar);
    expect(overlays.MiuixOverlayDialog, MiuixOverlayDialog);
    expect(pickers.MiuixDatePicker, MiuixDatePicker);
    expect(preferences.MiuixSwitchPreference, MiuixSwitchPreference);
    expect(theme.MiuixTheme, MiuixTheme);
  });
}
