import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

enum ParleyIconName {
  search,
  threads,
  drafts,
  lock,
  mute,
  star,
  starFilled,
  pin,
  file,
  members,
  plus,
  chevronDown,
  send,
  close,
  copy,
  reply,
  react,
  more,
  bookmark,
  bookmarkFilled,
  workspace,
}

class ParleyIcon extends StatelessWidget {
  const ParleyIcon(
    this.name, {
    super.key,
    this.size = 16,
    this.color,
    this.strokeWidth,
  });

  final ParleyIconName name;
  final double size;
  final Color? color;
  final double? strokeWidth;

  @override
  Widget build(BuildContext context) {
    final stroke = strokeWidth ?? _strokeFor(name);
    final svg =
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
        'stroke="currentColor" stroke-width="$stroke" stroke-linecap="round" '
        'stroke-linejoin="round">${_paths[name]}</svg>';
    return SvgPicture.string(
      svg,
      width: size,
      height: size,
      colorFilter: color == null
          ? null
          : ColorFilter.mode(color!, BlendMode.srcIn),
    );
  }

  static double _strokeFor(ParleyIconName name) {
    return switch (name) {
      ParleyIconName.send => 2.2,
      ParleyIconName.plus || ParleyIconName.close => 1.9,
      ParleyIconName.starFilled || ParleyIconName.bookmarkFilled => 1.6,
      _ => 1.75,
    };
  }
}

const _paths = <ParleyIconName, String>{
  ParleyIconName.search:
      '<circle cx="11" cy="11" r="7"/><path d="M20 20l-4.5-4.5"/>',
  ParleyIconName.threads: '<rect x="3" y="4" width="18" height="14" rx="2"/><path d="M8 10h8M8 14h5M8 18v3l4-3"/>',
  ParleyIconName.drafts: '<path d="M4 20h4l11-11-4-4L4 16z"/>',
  ParleyIconName.lock: '<rect x="4" y="11" width="16" height="10" rx="2"/><path d="M8 11V7.5a4 4 0 0 1 8 0V11"/>',
  ParleyIconName.mute: '<path d="M13.73 21a2 2 0 0 1-3.46 0"/><path d="M18.63 13A17.9 17.9 0 0 1 18 8"/><path d="M6.26 6.26A5.86 5.86 0 0 0 6 8c0 7-3 9-3 9h14"/><path d="M18 8a6 6 0 0 0-9.33-5"/><path d="M2 2l20 20"/>',
  ParleyIconName.star: '<path d="M12 3.2l2.4 4.86 5.36.78-3.88 3.78.92 5.34L12 15.44 7.2 17.96l.92-5.34L4.24 8.84l5.36-.78z"/>',
  ParleyIconName.starFilled: '<path d="M12 3.2l2.4 4.86 5.36.78-3.88 3.78.92 5.34L12 15.44 7.2 17.96l.92-5.34L4.24 8.84l5.36-.78z" fill="currentColor"/>',
  ParleyIconName.pin: '<path d="M12 17v4"/><path d="M9 3h6l1 7a4 4 0 0 1-2 3.5V15H10v-1.5A4 4 0 0 1 8 10z"/>',
  ParleyIconName.file: '<path d="M14 3v5h5"/><path d="M19 8v11a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h7z"/>',
  ParleyIconName.members: '<path d="M16 21v-2a4 4 0 0 0-4-4H7a4 4 0 0 0-4 4v2"/><circle cx="9.5" cy="7" r="3.2"/><path d="M20 21v-2a3.6 3.6 0 0 0-3-3.5"/><path d="M16 4.2a3.2 3.2 0 0 1 0 5.6"/>',
  ParleyIconName.plus: '<path d="M12 5v14M5 12h14"/>',
  ParleyIconName.chevronDown: '<path d="M7 10l5 5 5-5"/>',
  ParleyIconName.send: '<path d="M5 12h13M12 5l7 7-7 7"/>',
  ParleyIconName.close: '<path d="M6 6l12 12M18 6L6 18"/>',
  ParleyIconName.copy: '<rect x="9" y="9" width="11" height="11" rx="2"/><path d="M15 5H6a2 2 0 0 0-2 2v9"/>',
  ParleyIconName.reply:
      '<path d="M9 17l-5-5 5-5"/><path d="M4 12h10a6 6 0 0 1 6 6v1"/>',
  ParleyIconName.react: '<circle cx="12" cy="12" r="9"/><path d="M8 14s1.5 2 4 2 4-2 4-2"/><path d="M9 9h.01M15 9h.01"/>',
  ParleyIconName.more: '<circle cx="6" cy="12" r="1.2"/><circle cx="12" cy="12" r="1.2"/><circle cx="18" cy="12" r="1.2"/>',
  ParleyIconName.bookmark:
      '<path d="M7 4h10a1 1 0 0 1 1 1v16l-6-3.4L6 21V5a1 1 0 0 1 1-1z"/>',
  ParleyIconName.bookmarkFilled: '<path d="M7 4h10a1 1 0 0 1 1 1v16l-6-3.4L6 21V5a1 1 0 0 1 1-1z" fill="currentColor"/>',
  ParleyIconName.workspace: '<rect x="4" y="4" width="16" height="7" rx="2"/><rect x="4" y="14" width="16" height="6" rx="2"/>',
};
