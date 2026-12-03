import '../platform_keys.dart';

import 'package:material_ui/material_ui.dart';

enum ParleyPaletteId {
  graphiteWarm,
  quietPaper,
  midnightConsole,
  editorialSoft,
  cobaltClean;

  String get label => switch (this) {
    graphiteWarm => 'Graphite Warm',
    quietPaper => 'Quiet Paper',
    midnightConsole => 'Midnight Console',
    editorialSoft => 'Editorial Soft',
    cobaltClean => 'Cobalt Clean',
  };

  String get subtitle => switch (this) {
    graphiteWarm => 'Soft dark, amber accent',
    quietPaper => 'Warm light, forest green',
    midnightConsole => 'Dark ops, purple accent',
    editorialSoft => 'Lavender light, charcoal',
    cobaltClean => 'Cool light, cobalt',
  };

  bool get isDark => switch (this) {
    graphiteWarm || midnightConsole => true,
    _ => false,
  };
}

class ParleyType {
  const ParleyType({
    required this.ui,
    required this.display,
    required this.mono,
  });

  final String ui;
  final String display;
  final String mono;

  static const graphiteWarm = ParleyType(
    ui: 'Instrument Sans',
    display: 'Instrument Sans',
    mono: 'IBM Plex Mono',
  );
  static const graphite = ParleyType(
    ui: 'Instrument Sans',
    display: 'Newsreader',
    mono: 'IBM Plex Mono',
  );
  static const midnight = ParleyType(
    ui: 'IBM Plex Sans',
    display: 'IBM Plex Sans',
    mono: 'IBM Plex Mono',
  );
  static const editorial = ParleyType(
    ui: 'Public Sans',
    display: 'Bricolage Grotesque',
    mono: 'IBM Plex Mono',
  );
  static const cobalt = ParleyType(
    ui: 'IBM Plex Sans',
    display: 'Space Grotesk',
    mono: 'IBM Plex Mono',
  );
}

class ParleyColors extends ThemeExtension<ParleyColors> {
  const ParleyColors({
    required this.id,
    required this.typography,
    required this.bg,
    required this.bgRaised,
    required this.rail,
    required this.sidebar,
    required this.composer,
    required this.card,
    required this.border,
    required this.hairline,
    required this.composerBorder,
    required this.accent,
    required this.accentOn,
    required this.accentMuted,
    required this.alert,
    required this.success,
    required this.text,
    required this.textSecondary,
    required this.textIdle,
    required this.textMuted,
    required this.textFaint,
    required this.highlight,
    required this.input,
    required this.rowActive,
    required this.wash,
    required this.washHover,
    required this.channelTab,
    required this.sendHover,
    required this.diffBg,
    required this.diffDel,
    required this.diffAdd,
    required this.diffContext,
    required this.presence,
    required this.dnd,
    required this.shadow,
  });

  final ParleyPaletteId id;
  final ParleyType typography;
  final Color bg;
  final Color bgRaised;
  final Color rail;
  final Color sidebar;
  final Color composer;
  final Color card;
  final Color border;
  final Color hairline;
  final Color composerBorder;
  final Color accent;
  final Color accentOn;
  final Color accentMuted;
  final Color alert;
  final Color success;
  final Color text;
  final Color textSecondary;
  final Color textIdle;
  final Color textMuted;
  final Color textFaint;
  final Color highlight;
  final Color input;
  final Color rowActive;
  final Color wash;
  final Color washHover;
  final Color channelTab;
  final Color sendHover;
  final Color diffBg;
  final Color diffDel;
  final Color diffAdd;
  final Color diffContext;
  final Color presence;
  final Color dnd;
  final Color shadow;

  static const graphiteWarm = ParleyColors(
    id: ParleyPaletteId.graphiteWarm,
    typography: ParleyType.graphiteWarm,
    bg: Color(0xFF1A1917),
    bgRaised: Color(0xFF201F1C),
    rail: Color(0xFF141312),
    sidebar: Color(0xFF1C1B19),
    composer: Color(0xFF201F1C),
    card: Color(0xFF201F1C),
    border: Color(0x12FFFFFF),
    hairline: Color(0x12FFFFFF),
    composerBorder: Color(0x1AFFFFFF),
    accent: Color(0xFFE8A33D),
    accentOn: Color(0xFF1A1917),
    accentMuted: Color(0x24E8A33D),
    alert: Color(0xFFE06C4F),
    success: Color(0xFF5FA87C),
    text: Color(0xFFEDEAE4),
    textSecondary: Color(0xFFDFDAD1),
    textIdle: Color(0xFFC5BFB3),
    textMuted: Color(0xFF9A9488),
    textFaint: Color(0xFF9A9488),
    highlight: Color(0x24E8A33D),
    input: Color(0x12FFFFFF),
    rowActive: Color(0x12FFFFFF),
    wash: Color(0x12FFFFFF),
    washHover: Color(0x21FFFFFF),
    channelTab: Color(0xFF221F1C),
    sendHover: Color(0xFFF2B357),
    diffBg: Color(0xFF151412),
    diffDel: Color(0xFFE39683),
    diffAdd: Color(0xFF8FC4AC),
    diffContext: Color(0xFFA29C90),
    presence: Color(0xFF5FA87C),
    dnd: Color(0xFFA8324A),
    shadow: Color(0x80000000),
  );

  static const quietPaper = ParleyColors(
    id: ParleyPaletteId.quietPaper,
    typography: ParleyType.graphite,
    bg: Color(0xFFFFFDF9),
    bgRaised: Color(0xFFFAF7F2),
    rail: Color(0xFFEFE9DF),
    sidebar: Color(0xFFF6F1E9),
    composer: Color(0xFFFFFDF9),
    card: Color(0xFFFFFDF9),
    border: Color(0x12000000),
    hairline: Color(0x12000000),
    composerBorder: Color(0x1C000000),
    accent: Color(0xFF1F5D50),
    accentOn: Color(0xFFF6F2EA),
    accentMuted: Color(0xFFEAF0EC),
    alert: Color(0xFFC0492F),
    success: Color(0xFF4E9A6F),
    text: Color(0xFF1B1A17),
    textSecondary: Color(0xFF26241F),
    textIdle: Color(0xFF514D45),
    textMuted: Color(0xFF6E6A61),
    textFaint: Color(0xFF7A7468),
    highlight: Color(0xFFF7E5B0),
    input: Color(0xFFEDE6DA),
    rowActive: Color(0xFFFFFDF9),
    wash: Color(0x0A000000),
    washHover: Color(0x14000000),
    channelTab: Color(0xFFFAF7F2),
    sendHover: Color(0xFF17463D),
    diffBg: Color(0xFFF6F1E9),
    diffDel: Color(0xFFA63C25),
    diffAdd: Color(0xFF1F5D50),
    diffContext: Color(0xFF6E6A61),
    presence: Color(0xFF4E9A6F),
    dnd: Color(0xFFC0492F),
    shadow: Color(0x14000000),
  );

  static const midnightConsole = ParleyColors(
    id: ParleyPaletteId.midnightConsole,
    typography: ParleyType.midnight,
    bg: Color(0xFF0C0D10),
    bgRaised: Color(0xFF121419),
    rail: Color(0xFF101216),
    sidebar: Color(0xFF101216),
    composer: Color(0xFF121419),
    card: Color(0xFF121419),
    border: Color(0x17FFFFFF),
    hairline: Color(0x12FFFFFF),
    composerBorder: Color(0x1AFFFFFF),
    accent: Color(0xFF7C6CF6),
    accentOn: Color(0xFFFFFFFF),
    accentMuted: Color(0x267C6CF6),
    alert: Color(0xFFF2664B),
    success: Color(0xFF4ABA7A),
    text: Color(0xFFE7E9EE),
    textSecondary: Color(0xFFC6CAD4),
    textIdle: Color(0xFFB4B8C4),
    textMuted: Color(0xFF9CA1AF),
    textFaint: Color(0xFF858B9C),
    highlight: Color(0x407C6CF6),
    input: Color(0xFF16181E),
    rowActive: Color(0x14FFFFFF),
    wash: Color(0x12FFFFFF),
    washHover: Color(0x21FFFFFF),
    channelTab: Color(0xFF16181E),
    sendHover: Color(0xFF9488FF),
    diffBg: Color(0xFF0A0B0E),
    diffDel: Color(0xFFF2664B),
    diffAdd: Color(0xFF4ABA7A),
    diffContext: Color(0xFF9CA1AF),
    presence: Color(0xFF4ABA7A),
    dnd: Color(0xFFF2664B),
    shadow: Color(0x80000000),
  );

  static const editorialSoft = ParleyColors(
    id: ParleyPaletteId.editorialSoft,
    typography: ParleyType.editorial,
    bg: Color(0xFFF4F3F7),
    bgRaised: Color(0xFFFFFFFF),
    rail: Color(0xFFEDEBF3),
    sidebar: Color(0xFFEDEBF3),
    composer: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    border: Color(0x14000000),
    hairline: Color(0x12000000),
    composerBorder: Color(0x1A000000),
    accent: Color(0xFF16151C),
    accentOn: Color(0xFFF4F3F7),
    accentMuted: Color(0xFFE6E0F2),
    alert: Color(0xFFE0563C),
    success: Color(0xFF3E8F6B),
    text: Color(0xFF16151C),
    textSecondary: Color(0xFF3A3648),
    textIdle: Color(0xFF5A5568),
    textMuted: Color(0xFF6B6680),
    textFaint: Color(0xFF8A8498),
    highlight: Color(0xFFE6E0F2),
    input: Color(0xFFE6E0F2),
    rowActive: Color(0xFFFFFFFF),
    wash: Color(0x0A000000),
    washHover: Color(0x14000000),
    channelTab: Color(0xFFFFFFFF),
    sendHover: Color(0xFF2A2834),
    diffBg: Color(0xFFF4F3F7),
    diffDel: Color(0xFFE0563C),
    diffAdd: Color(0xFF3E8F6B),
    diffContext: Color(0xFF6B6680),
    presence: Color(0xFF3E8F6B),
    dnd: Color(0xFFE0563C),
    shadow: Color(0x14000000),
  );

  static const cobaltClean = ParleyColors(
    id: ParleyPaletteId.cobaltClean,
    typography: ParleyType.cobalt,
    bg: Color(0xFFFFFFFF),
    bgRaised: Color(0xFFF7F8FA),
    rail: Color(0xFFF7F8FA),
    sidebar: Color(0xFFF7F8FA),
    composer: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    border: Color(0xFFE4E7EC),
    hairline: Color(0xFFD0D5DD),
    composerBorder: Color(0xFFE4E7EC),
    accent: Color(0xFF1C4FD8),
    accentOn: Color(0xFFFFFFFF),
    accentMuted: Color(0x1F1C4FD8),
    alert: Color(0xFFC4320A),
    success: Color(0xFF079455),
    text: Color(0xFF101828),
    textSecondary: Color(0xFF344054),
    textIdle: Color(0xFF475467),
    textMuted: Color(0xFF667085),
    textFaint: Color(0xFF98A2B3),
    highlight: Color(0xFFE0E7FF),
    input: Color(0xFFF2F4F7),
    rowActive: Color(0xFFEFF4FF),
    wash: Color(0x0A101828),
    washHover: Color(0x14101828),
    channelTab: Color(0xFFF7F8FA),
    sendHover: Color(0xFF3366E8),
    diffBg: Color(0xFFF7F8FA),
    diffDel: Color(0xFFC4320A),
    diffAdd: Color(0xFF079455),
    diffContext: Color(0xFF667085),
    presence: Color(0xFF079455),
    dnd: Color(0xFFC4320A),
    shadow: Color(0x0F101828),
  );

  static ParleyColors of(ParleyPaletteId id) => switch (id) {
    ParleyPaletteId.graphiteWarm => graphiteWarm,
    ParleyPaletteId.quietPaper => quietPaper,
    ParleyPaletteId.midnightConsole => midnightConsole,
    ParleyPaletteId.editorialSoft => editorialSoft,
    ParleyPaletteId.cobaltClean => cobaltClean,
  };

  static ParleyColors from(BuildContext context) {
    return Theme.of(context).extension<ParleyColors>() ?? graphiteWarm;
  }

  @override
  ParleyColors copyWith({ParleyPaletteId? id}) => of(id ?? this.id);

  @override
  ParleyColors lerp(ThemeExtension<ParleyColors>? other, double t) {
    if (other is! ParleyColors) return this;
    return t < 0.5 ? this : other;
  }
}

class ParleySpacing {
  static const double titleBar = 42;

  /// Room for the macOS traffic lights drawn over the top-left corner.
  /// Windows and Linux keep a native title bar, so nothing to clear.
  static double get trafficLights => isMacDesktop ? 78 : 0;
  static const double sidebar = 256;
  static const double thread = 334;
  static const double threadsInbox = 400;
  static const double header = 56;
  static const double minWindowWidth = 1100;
  static const double minWindowHeight = 700;
  static const double popover = 268;
  static const double downloads = 322;
}

class ParleyMotion {
  static const Duration wash = Duration(milliseconds: 130);
  static const Duration pop = Duration(milliseconds: 150);
  static const Curve spreadCurve = Cubic(0.22, 1.7, 0.5, 1);
}

extension ParleyColorsX on BuildContext {
  ParleyColors get colors => ParleyColors.from(this);
}
