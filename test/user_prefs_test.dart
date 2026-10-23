import 'package:flutter_test/flutter_test.dart';
import 'package:parley/models/models.dart';

void main() {
  Map<String, String> asValues(UserPrefs prefs) => {
    for (final (category, name, value) in prefs.toPreferences())
      '$category/$name': value,
  };

  test('defaults match Mattermost when nothing is stored', () {
    final prefs = UserPrefs.fromValues(const {}, nameFormat: 'username');
    expect(prefs.ctrlEnter, CtrlEnterMode.codeBlocks);
    expect(prefs.dmLimit, 40);
    expect(prefs.linkPreviews, isTrue);
    expect(prefs.joinLeave, isTrue);
    expect(prefs.centered, isFalse);
  });

  test('every preference survives a round trip', () {
    const changed = UserPrefs(
      clock24: true,
      nameFormat: 'full_name',
      compact: true,
      showAvailability: false,
      linkPreviews: false,
      collapsePreviews: true,
      clickToReply: false,
      centered: true,
      quickReactions: false,
      renderEmoticons: false,
      groupUnreads: true,
      dmLimit: 10,
      ctrlEnter: CtrlEnterMode.all,
      formatting: false,
      joinLeave: false,
      scrollToNewest: true,
      syncDrafts: false,
      emailInterval: 3600,
    );
    final back = UserPrefs.fromValues(
      asValues(changed),
      nameFormat: 'full_name',
    );
    expect(asValues(back), asValues(changed));
  });

  test('ctrl+enter off clears both Mattermost flags', () {
    final values = asValues(const UserPrefs(ctrlEnter: CtrlEnterMode.off));
    expect(values['advanced_settings/send_on_ctrl_enter'], 'false');
    expect(values['advanced_settings/code_block_ctrl_enter'], 'false');
    expect(
      UserPrefs.fromValues(values, nameFormat: 'username').ctrlEnter,
      CtrlEnterMode.off,
    );
  });
}
