import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

enum ParleyIconName {
  search,
  threads,
  drafts,
  globe,
  lock,
  mute,
  star,
  starFilled,
  pin,
  file,
  members,
  plus,
  chevronDown,
  chevronLeft,
  chevronRight,
  send,
  close,
  copy,
  reply,
  react,
  smile,
  more,
  bookmark,
  bookmarkFilled,
  workspace,
  attach,
  quote,
  list,
  info,
  expand,
  download,
  clock,
  invite,
  settings,
  leave,
  folder,
  image,
  check,
  edit,
  mail,
  heading,
  link,
  numbered,
  trash,
  bell,
  video,
  hash,
  at,
  keyboard,
  slash,
  filter,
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
    final filled =
        name == ParleyIconName.starFilled ||
        name == ParleyIconName.bookmarkFilled;
    final svg =
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" '
        'fill="${filled ? 'currentColor' : 'none'}" '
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
      ParleyIconName.plus ||
      ParleyIconName.close ||
      ParleyIconName.chevronDown ||
      ParleyIconName.chevronLeft ||
      ParleyIconName.chevronRight ||
      ParleyIconName.more => 2,
      ParleyIconName.search => 2,
      ParleyIconName.globe || ParleyIconName.lock || ParleyIconName.mute => 1.8,
      ParleyIconName.starFilled || ParleyIconName.bookmarkFilled => 1.4,
      _ => 1.7,
    };
  }
}

const _paths = <ParleyIconName, String>{
  ParleyIconName.search:
      '<circle cx="11" cy="11" r="7"/><path d="M20 20l-4.5-4.5"/>',
  ParleyIconName.threads: '<path d="M21 15a2 2 0 0 1-2 2H8l-5 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/>',
  ParleyIconName.drafts: '<path d="M4 20h4l11-11-4-4L4 16z"/>',
  ParleyIconName.globe: '<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3c2.5 2.6 2.5 15.4 0 18M12 3c-2.5 2.6-2.5 15.4 0 18"/>',
  ParleyIconName.lock: '<rect x="4" y="11" width="16" height="10" rx="2"/><path d="M8 11V7.5a4 4 0 0 1 8 0V11"/>',
  ParleyIconName.mute: '<path d="M4 5l16 14M17.5 17.5A7 7 0 0 1 5 13V9a7 7 0 0 1 12-5"/><path d="M9 19a3 3 0 0 0 6 0"/>',
  ParleyIconName.star: '<path d="M12 4l2.4 5.3 5.6.6-4.2 3.9 1.2 5.7L12 16.6 6.9 19.5l1.2-5.7L4 9.9l5.6-.6z"/>',
  ParleyIconName.starFilled: '<path d="M12 4l2.4 5.3 5.6.6-4.2 3.9 1.2 5.7L12 16.6 6.9 19.5l1.2-5.7L4 9.9l5.6-.6z"/>',
  ParleyIconName.pin: '<path d="M9 4h12l-2 7 3 3-7 2-4 6-1-8-4-3z"/>',
  ParleyIconName.file: '<path d="M14 3v5h5"/><path d="M19 8v11a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h7z"/>',
  ParleyIconName.members: '<circle cx="9" cy="8" r="3.2"/><path d="M3 19c0-3.3 2.7-5 6-5s6 1.7 6 5"/><path d="M16 5.5a3 3 0 0 1 0 5.4M17.5 14c2.2.5 3.5 2.1 3.5 5"/>',
  ParleyIconName.plus: '<path d="M12 5v14M5 12h14"/>',
  ParleyIconName.chevronDown: '<path d="M7 10l5 5 5-5"/>',
  ParleyIconName.chevronLeft: '<path d="M15 6l-6 6 6 6"/>',
  ParleyIconName.chevronRight: '<path d="M9 6l6 6-6 6"/>',
  ParleyIconName.send: '<path d="M5 12h13M12 5l7 7-7 7"/>',
  ParleyIconName.close: '<path d="M6 6l12 12M18 6L6 18"/>',
  ParleyIconName.copy: '<rect x="9" y="9" width="11" height="11" rx="2"/><path d="M15 5H6a2 2 0 0 0-2 2v9"/>',
  ParleyIconName.reply: '<path d="M21 15a2 2 0 0 1-2 2H8l-5 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/>',
  ParleyIconName.react: '<circle cx="12" cy="12" r="8.5"/><path d="M9 14.5a4 4 0 0 0 6 0M9.3 9.5v.4M14.7 9.5v.4"/><path d="M18 4.5h4M20 2.5v4"/>',
  ParleyIconName.smile: '<circle cx="12" cy="12" r="8.5"/><path d="M9 14.5a4 4 0 0 0 6 0M9.3 9.5v.4M14.7 9.5v.4"/>',
  ParleyIconName.more: '<circle cx="5" cy="12" r="1.3"/><circle cx="12" cy="12" r="1.3"/><circle cx="19" cy="12" r="1.3"/>',
  ParleyIconName.bookmark: '<path d="M6 4h12v17l-6-4.5L6 21z"/>',
  ParleyIconName.bookmarkFilled: '<path d="M6 4h12v17l-6-4.5L6 21z"/>',
  ParleyIconName.workspace: '<rect x="4" y="4" width="16" height="7" rx="2"/><rect x="4" y="14" width="16" height="6" rx="2"/>',
  ParleyIconName.attach: '<path d="M21.5 11.5l-8.7 8.7a5 5 0 0 1-7-7l8-8a3.3 3.3 0 0 1 4.7 4.7l-8 8a1.6 1.6 0 0 1-2.3-2.3l7.3-7.3"/>',
  ParleyIconName.quote:
      '<path d="M5 5v14"/><path d="M10 8h9M10 12h9M10 16h5"/>',
  ParleyIconName.list: '<path d="M9 6h11M9 12h11M9 18h11"/><circle cx="4.5" cy="6" r="1.2"/><circle cx="4.5" cy="12" r="1.2"/><circle cx="4.5" cy="18" r="1.2"/>',
  ParleyIconName.info:
      '<circle cx="12" cy="12" r="9"/><path d="M12 11v6M12 7.8v.4"/>',
  ParleyIconName.expand: '<path d="M4 10V4h6M20 14v6h-6M4 4l6 6M20 20l-6-6"/>',
  ParleyIconName.download: '<circle cx="12" cy="12" r="9"/><path d="M12 7.5v7M8.8 11.3L12 14.5l3.2-3.2"/>',
  ParleyIconName.clock:
      '<path d="M12 8v4l3 2"/><circle cx="12" cy="12" r="8.5"/>',
  ParleyIconName.invite: '<circle cx="9" cy="8" r="3.2"/><path d="M3 19c0-3.3 2.7-5 6-5s6 1.7 6 5"/><path d="M17 9h4M19 7v4"/>',
  ParleyIconName.settings: '<circle cx="12" cy="12" r="3"/><path d="M12 3v2.5M12 18.5V21M4.2 7.5l2.2 1.3M17.6 15.2l2.2 1.3M19.8 7.5l-2.2 1.3M6.4 15.2l-2.2 1.3"/>',
  ParleyIconName.leave:
      '<path d="M14 5H6v14h8"/><path d="M13 12h8M18 9l3 3-3 3"/>',
  ParleyIconName.folder: '<path d="M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/>',
  ParleyIconName.image: '<rect x="3" y="5" width="18" height="14" rx="2"/><circle cx="9" cy="11" r="1.8"/><path d="M4 18l5-4 4 3 3-2 4 3"/>',
  ParleyIconName.check: '<path d="M5 13l4 4 10-10"/>',
  ParleyIconName.edit: '<path d="M12 20h9"/><path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4 12.5-12.5z"/>',
  ParleyIconName.mail: '<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M4 7l8 6 8-6"/>',
  ParleyIconName.heading: '<path d="M6 5v14M18 5v14M6 12h12"/>',
  ParleyIconName.link: '<path d="M10 13a5 5 0 0 0 7.5.5l2-2a5 5 0 0 0-7-7l-1.2 1.2"/><path d="M14 11a5 5 0 0 0-7.5-.5l-2 2a5 5 0 0 0 7 7l1.2-1.2"/>',
  ParleyIconName.numbered: '<path d="M10 6h11M10 12h11M10 18h11"/><path d="M4 5.5h1.6V10M4 10h3M4 14h3l-3 4h3"/>',
  ParleyIconName.trash: '<path d="M4 7h16M9 7V5h6v2M7 7l1 13h8l1-13"/>',
  ParleyIconName.bell: '<path d="M6 9a6 6 0 1 1 12 0c0 7 2 8 2 8H4s2-1 2-8"/><path d="M10 19a2 2 0 0 0 4 0"/>',
  ParleyIconName.video: '<rect x="3" y="6" width="13" height="12" rx="2"/><path d="M16 10l5-3v10l-5-3z"/>',
  ParleyIconName.hash: '<path d="M5 9h14M5 15h14M10 4L8 20M16 4l-2 16"/>',
  ParleyIconName.at: '<circle cx="12" cy="12" r="4"/><path d="M16 12v1.4A2.2 2.2 0 0 0 18.4 16 4.2 4.2 0 1 1 12 8"/>',
  ParleyIconName.keyboard: '<rect x="3" y="6" width="18" height="12" rx="2"/><path d="M7 10h.01M11 10h.01M15 10h.01M7 14h10"/>',
  ParleyIconName.slash:
      '<circle cx="12" cy="12" r="8.5"/><path d="M8 16l8-8"/>',
  ParleyIconName.filter: '<path d="M4 6h16l-6 8v5l-4-2v-3z"/>',
};
