import 'package:flutter/widgets.dart';

class OpenSearchIntent extends Intent {
  const OpenSearchIntent();
}

class OpenFindIntent extends Intent {
  const OpenFindIntent();
}

class MoveSidebarIntent extends Intent {
  const MoveSidebarIntent(this.delta);
  final int delta;
}

class JumpIndexIntent extends Intent {
  const JumpIndexIntent(this.index);
  final int index;
}
