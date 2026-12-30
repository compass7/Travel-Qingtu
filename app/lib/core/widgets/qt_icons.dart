import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Monoline SVG icon identifiers faithfully ported from prototype app.js ICONS.
enum QtIcon {
  birdSm,
  birdPlane,
  plus,
  back,
  arrowRight,
  pin,
  calendar,
  users,
  sparkle,
  note,
  clock,
  wallet,
  sliders,
  share,
  refresh,
  trash,
  check,
  close,
  walk,
  up,
  down,
  mic,
  keyboard,
  send,
  map,
  download,
  wechat,
  moments,
  poster,
  compass,
  user,
  chevronRight,
  apple,
  shield,
  edit,
  logout,
  play,
  info,
  bookmark,
}

/// Crisp monoline vector icon matching the QingTu visual prototype (zero external icon deps).
class QtSvgIcon extends StatelessWidget {
  const QtSvgIcon(
    this.icon, {
    super.key,
    this.size = 18,
    this.color,
  });

  final QtIcon icon;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final resolved = color ?? IconTheme.of(context).color ?? const Color(0xFF152C42);
    final hex = '#${resolved.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
    final svg = _buildSvg(icon, hex);
    return SvgPicture.string(
      svg,
      width: size,
      height: size,
    );
  }

  static String _buildSvg(QtIcon icon, String colorHex) {
    return switch (icon) {
      QtIcon.birdSm =>
        '<svg viewBox="0 0 120 120" fill="none" stroke="$colorHex" stroke-width="6.8" stroke-linecap="round" stroke-linejoin="round"> '
            '<path d="M 70 39 C 74 31, 84 30, 90 37 C 92 38.5, 94 39.5, 96 40 C 92 41, 88.5 43, 86.5 47 C 81.5 61, 72 74, 54 81 C 42 85, 32 85, 23 83"/> '
            '<path d="M 26 21 C 36 31, 52 35, 64 41 C 74 47, 74 60, 64 64 C 48 67, 31 51, 26 21 Z"/> '
            '<path d="M 62 50 C 57 61, 52 73, 46.5 82 C 43 88, 39 92, 35 95"/> '
            '</svg>',
      QtIcon.birdPlane =>
        '<svg viewBox="0 0 120 120" fill="none" stroke="$colorHex" stroke-width="4.4" stroke-linecap="round" stroke-linejoin="round"> '
            '<path d="M 70 39 C 74 31, 84 30, 90 37 C 92 38.5, 94 39.5, 96 40 C 92 41, 88.5 43, 86.5 47 C 81.5 61, 72 74, 54 81 C 42 85, 32 85, 23 83"/> '
            '<path d="M 26 21 C 36 31, 52 35, 64 41 C 74 47, 74 60, 64 64 C 48 67, 31 51, 26 21 Z"/> '
            '<path d="M 62 50 C 57 61, 52 73, 46.5 82 C 43 88, 39 92, 35 95"/> '
            '</svg>',
      QtIcon.plus =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2.4" stroke-linecap="round"><path d="M12 5v14M5 12h14"/></svg>',
      QtIcon.back =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="m15 18-6-6 6-6"/></svg>',
      QtIcon.arrowRight =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12h14M13 5l7 7-7 7"/></svg>',
      QtIcon.pin =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 10c0 6-8 12-8 12s-8-6-8-12a8 8 0 0 1 16 0Z"/><circle cx="12" cy="10" r="3"/></svg>',
      QtIcon.calendar =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="3"/><path d="M16 2v4M8 2v4M3 10h18"/></svg>',
      QtIcon.users =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M22 21v-2a4 4 0 0 0-3-3.87M16 3.13a4 4 0 0 1 0 7.75"/></svg>',
      QtIcon.sparkle =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3l1.9 5.8L20 11l-6.1 2.2L12 19l-1.9-5.8L4 11l6.1-2.2L12 3z"/></svg>',
      QtIcon.note =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><path d="M14 2v6h6M8 13h8M8 17h5"/></svg>',
      QtIcon.clock =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><path d="M12 6v6l4 2"/></svg>',
      QtIcon.wallet =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 7H4a2 2 0 0 0-2 2v9a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2V9a2 2 0 0 0-2-2Z"/><path d="M16 14h.01M6 7V5a2 2 0 0 1 2-2h9"/></svg>',
      QtIcon.sliders =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2.1" stroke-linecap="round"><path d="M4 21v-7M4 10V3M12 21v-9M12 8V3M20 21v-5M20 12V3M2 14h4M10 8h4M18 16h4"/></svg>',
      QtIcon.share =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 12v8a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-8"/><path d="m16 6-4-4-4 4M12 2v13"/></svg>',
      QtIcon.refresh =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12a9 9 0 0 0-9-9 9.75 9.75 0 0 0-6.74 2.74L3 8"/><path d="M3 3v5h5"/><path d="M3 12a9 9 0 0 0 9 9 9.75 9.75 0 0 0 6.74-2.74L21 16"/><path d="M16 16h5v5"/></svg>',
      QtIcon.trash =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 6h18M8 6V4h8v2M19 6l-1 14H6L5 6"/></svg>',
      QtIcon.check =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round"><path d="M20 6 9 17l-5-5"/></svg>',
      QtIcon.close =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2.2" stroke-linecap="round"><path d="M18 6 6 18M6 6l12 12"/></svg>',
      QtIcon.walk =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="13" cy="4" r="2"/><path d="m7 21 3-6 2 2v4M10 15l2-5 4 2 2 4"/></svg>',
      QtIcon.up =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="m18 15-6-6-6 6"/></svg>',
      QtIcon.down =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="m6 9 6 6 6-6"/></svg>',
      QtIcon.mic =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><rect x="9" y="2" width="6" height="12" rx="3"/><path d="M5 10a7 7 0 0 0 14 0M12 19v3"/></svg>',
      QtIcon.keyboard =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="5" width="20" height="14" rx="3"/><path d="M6 9h.01M10 9h.01M14 9h.01M18 9h.01M8 15h8"/></svg>',
      QtIcon.send =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="m22 2-7 20-4-9-9-4Z"/><path d="M22 2 11 13"/></svg>',
      QtIcon.map =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="3 6 9 3 15 6 21 3 21 18 15 21 9 18 3 21"/><line x1="9" y1="3" x2="9" y2="18"/><line x1="15" y1="6" x2="15" y2="21"/></svg>',
      QtIcon.download =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="7 10 12 15 17 10"/><line x1="12" y1="15" x2="12" y2="3"/></svg>',
      QtIcon.wechat =>
        '<svg viewBox="0 0 24 24" fill="$colorHex"><path d="M9.5 4C5.36 4 2 6.84 2 10.35c0 2.02 1.11 3.82 2.84 4.98l-.72 2.15 2.48-1.24c.91.29 1.88.46 2.9.46.32 0 .64-.02.95-.05a5.5 5.5 0 0 1-.25-1.65c0-3.22 3.04-5.83 6.8-5.83.27 0 .54.01.8.04C17.07 6.17 13.64 4 9.5 4zm-2.55 4.9a1.05 1.05 0 1 1 0-2.1 1.05 1.05 0 0 1 0 2.1zm5.1 0a1.05 1.05 0 1 1 0-2.1 1.05 1.05 0 0 1 0 2.1z"/><path d="M22 15c0-2.82-2.78-5.1-6.2-5.1S9.6 12.18 9.6 15s2.78 5.1 6.2 5.1c.8 0 1.56-.13 2.26-.36l1.97.99-.56-1.72C21.03 18.08 22 16.64 22 15zm-8.2-.75a.88.88 0 1 1 0-1.76.88.88 0 0 1 0 1.76zm4 0a.88.88 0 1 1 0-1.76.88.88 0 0 1 0 1.76z"/></svg>',
      QtIcon.moments =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9.5"/><path d="M12 2.5 14.8 9.2M20.2 7.2 14.5 11.4M20.2 16.8 13.2 14.4M12 21.5 9.2 14.8M3.8 16.8 9.5 12.6M3.8 7.2 10.8 9.6"/></svg>',
      QtIcon.poster =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="4"/><circle cx="8.5" cy="8.5" r="1.5"/><path d="m21 15-4.5-4.5a1.5 1.5 0 0 0-2.1 0L6 19"/></svg>',
      QtIcon.compass =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9.5"/><polygon points="15.8 8.2 13.7 13.7 8.2 15.8 10.3 10.3 15.8 8.2"/></svg>',
      QtIcon.user =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="8" r="4"/><path d="M5 20a7 7 0 0 1 14 0"/></svg>',
      QtIcon.chevronRight =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="m9 18 6-6-6-6"/></svg>',
      QtIcon.apple =>
        '<svg viewBox="0 0 24 24" fill="$colorHex"><path d="M16.37 12.48c-.02-2.06 1.68-3.05 1.76-3.1-.96-1.4-2.45-1.59-2.98-1.61-1.27-.13-2.48.75-3.12.75-.65 0-1.64-.73-2.7-.71-1.39.02-2.67.81-3.39 2.06-1.45 2.51-.37 6.22 1.04 8.26.69 1 1.51 2.12 2.59 2.08 1.04-.04 1.43-.67 2.69-.67 1.25 0 1.61.67 2.71.65 1.12-.02 1.83-1.02 2.51-2.02.79-1.16 1.12-2.29 1.14-2.35-.03-.01-2.23-.86-2.25-3.34zM14.3 6.38c.57-.7.96-1.66.85-2.63-.82.03-1.82.55-2.41 1.24-.53.61-.99 1.6-.87 2.54.92.07 1.86-.46 2.43-1.15z"/></svg>',
      QtIcon.shield =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"/></svg>',
      QtIcon.edit =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 20h9"/><path d="M16.5 3.5a2.12 2.12 0 1 1 3 3L7 19l-4 1 1-4Z"/></svg>',
      QtIcon.logout =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><polyline points="16 17 21 12 16 7"/><line x1="21" y1="12" x2="9" y2="12"/></svg>',
      QtIcon.play =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="6 3 20 12 6 21 6 3"/></svg>',
      QtIcon.info =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="16" x2="12" y2="12"/><line x1="12" y1="8" x2="12.01" y2="8"/></svg>',
      QtIcon.bookmark =>
        '<svg viewBox="0 0 24 24" fill="none" stroke="$colorHex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="m19 21-7-4-7 4V5a2 2 0 0 1 2-2h10a2 2 0 0 1 2 2z"/></svg>',
    };
  }
}
