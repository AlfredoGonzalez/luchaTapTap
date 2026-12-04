import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/palette.dart';
import '../services/game_controller.dart';
import '../services/tutorial_controller.dart';
import 'boss_intro.dart';
import 'dialogs.dart';
import 'fight_view.dart';
import 'goals_view.dart';
import 'kick_layer.dart';
import 'hud.dart';
import 'masks_view.dart';
import 'palette_color.dart';
import 'pixel_scale.dart';
import 'settings_view.dart';
import 'shop_view.dart';
import 'skills_view.dart';
import 'talents_view.dart';
import 'tutorial_overlay.dart';
import 'ui_state.dart';

/// The game: HUD on top, the current view in the middle and the navigation bar
/// below. Pop-ups and the boss intro sit on top of everything.
class GameScreen extends ConsumerWidget {
  const GameScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scale = PixelScale.of(context);
    final view = ref.watch(viewProvider);
    ref.listen(
      viewProvider,
      (_, next) => ref.read(tutorialProvider.notifier).viewOpened(next.name),
    );
    final dialog = ref.watch(dialogProvider);
    final state = ref.watch(gameControllerProvider);
    final engine = ref.read(gameControllerProvider.notifier).engine;
    final hasOffline = state.pendingOffline != null;
    final bossIntro = engine.awaitingBossStart && !hasOffline && dialog == null;
    // A tutorial step shows on its own screen, when nothing else is on top.
    final tutorialStep = ref.watch(tutorialProvider).step;
    final tutorial =
        tutorialStep != null &&
        tutorialStep.view == view.name &&
        !engine.isBossFight &&
        dialog == null &&
        !hasOffline &&
        !engine.awaitingBossStart &&
        !engine.awaitingBossLossAck &&
        engine.bossWinOpponent == null;
    // The daily reward pops up once the first minutes are over, when nothing
    // else is on screen; "Después" hides it until the next start.
    final controller = ref.read(gameControllerProvider.notifier);
    final popupAfter = ref
        .watch(contentProvider)
        .balance
        .ui
        .dailyPopupMinDefeats;
    final dailyPopup =
        popupAfter != null &&
        controller.loginReady &&
        !ref.watch(dailyPopupDismissedProvider) &&
        state.stat('defeats') >= popupAfter &&
        ref.watch(tutorialProvider).step == null &&
        view == GameView.fight &&
        dialog == null &&
        !hasOffline &&
        !engine.awaitingBossStart &&
        !engine.awaitingBossLossAck &&
        engine.bossWinOpponent == null;

    final contentHeight =
        scale.virtualHeight -
        (topSafeHeight + hudHeight + navHeight + bottomSafeHeight);

    return PopScope(
      // The Android back button closes pop-ups and returns from other views;
      // the offline pop-up collects the base amount (it never blocks the
      // reward) and the boss intro stays until "¡A PELEAR!". On the main fight
      // screen it asks before leaving the game.
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (hasOffline) {
          ref.read(gameControllerProvider.notifier).collectOffline();
        } else if (dialog != null) {
          ref.read(dialogProvider.notifier).close();
        } else if (!bossIntro) {
          if (view == GameView.fight) {
            ref.read(dialogProvider.notifier).open(GameDialog.exit);
          } else {
            ref.read(viewProvider.notifier).back();
          }
        }
      },
      child: Stack(
        children: [
          ColoredBox(
            color: Palette.ink.color,
            child: Column(
              children: [
                SizedBox(height: scale.px(topSafeHeight)),
                const HudBar(),
                SizedBox(
                  height: scale.px(contentHeight),
                  child: Stack(
                    children: [
                      // The fight stays mounted (but hidden) so the arena keeps
                      // running while another view is open.
                      Offstage(
                        offstage: view != GameView.fight,
                        child: FightView(height: contentHeight),
                      ),
                      if (view != GameView.fight)
                        TutorialTarget(
                          id: 'view:${view.name}',
                          child: _viewFor(view),
                        ),
                    ],
                  ),
                ),
                const NavBar(),
                SizedBox(height: scale.px(bottomSafeHeight)),
              ],
            ),
          ),
          // The kick takes the whole screen while the combo is full.
          if (view == GameView.fight && dialog == null && !hasOffline)
            const KickScreen(),
          if (dialog == GameDialog.prestige) const PrestigeDialog(),
          if (dialog == GameDialog.debug) const DebugDialog(),
          if (dialog == GameDialog.privacy) const PrivacyDialog(),
          if (dialog == GameDialog.info) const InfoDialog(),
          if (dialog == GameDialog.beltsInfo) const BeltsInfoDialog(),
          if (dialog == GameDialog.deleteData) const DeleteDataDialog(),
          if (dialog == GameDialog.exit) const ExitDialog(),
          if (hasOffline) const OfflineDialog(),
          if (bossIntro) const BossIntro(),
          if (dailyPopup) const DailyRewardDialog(),
          const LockedHintLayer(),
          if (tutorial) const TutorialOverlay(),
        ],
      ),
    );
  }

  Widget _viewFor(GameView view) => switch (view) {
    GameView.skills => const SkillsView(),
    GameView.masks => const MasksView(),
    GameView.talents => const TalentsView(),
    GameView.shop => const ShopView(),
    GameView.goals => const GoalsView(),
    GameView.settings => const SettingsView(),
    GameView.credits => const CreditsView(),
    GameView.fight => const SizedBox.shrink(),
  };
}
