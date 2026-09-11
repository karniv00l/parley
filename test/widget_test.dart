import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parley/core/theme/parley_palette.dart';
import 'package:parley/core/theme/parley_theme.dart';
import 'package:parley/features/shell/app_shell.dart';
import 'package:parley/fixtures/demo_workspace.dart';
import 'package:parley/models/models.dart';
import 'package:parley/state/auth_controller.dart';
import 'package:parley/state/providers.dart';
import 'package:parley/state/workspace_controller.dart';

void main() {
  testWidgets('shell renders sidebar, jump to, and composer', (tester) async {
    tester.view.physicalSize = const Size(2480, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(_Auth.new),
          workspaceControllerProvider.overrideWith(_Workspace.new),
        ],
        child: MaterialApp(
          theme: buildParleyTheme(ParleyPaletteId.graphiteWarm),
          home: const AppShell(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('eng-platform'), findsWidgets);
    expect(find.text('Jump to…'), findsOneWidget);
    expect(find.text('Threads'), findsOneWidget);
    expect(find.text('Drafts'), findsOneWidget);
    expect(find.textContaining('Message'), findsWidgets);
  });
}

class _Auth extends AuthController {
  @override
  AuthState build() {
    return AuthState(
      phase: AuthPhase.signedIn,
      session: ParleySession.demoSession(DemoWorkspace.me),
    );
  }
}

class _Workspace extends WorkspaceController {
  @override
  WorkspaceState build() {
    return WorkspaceState(
      teams: const [DemoWorkspace.team],
      team: DemoWorkspace.team,
      channels: DemoWorkspace.channels,
      selectedChannelId: DemoWorkspace.eng.id,
      posts: {
        for (final entry in DemoWorkspace.posts.entries)
          entry.key: List<MmPost>.from(entry.value),
      },
      users: {for (final user in DemoWorkspace.users) user.id: user},
    );
  }
}
