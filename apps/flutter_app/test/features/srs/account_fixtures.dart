import 'dart:async';
import 'package:nihongo_daily/features/auth/application/account_controller.dart';
import 'package:nihongo_daily/features/auth/application/account_startup_controller.dart';
import 'package:nihongo_daily/features/auth/data/own_profile_repository.dart';
import 'package:nihongo_daily/features/srs/data/review_repository.dart';
import 'own_profile_fixtures.dart' as profile;

const owner = profile.owner;
const other = profile.other;
void check(bool value, String message) {
  if (!value) throw StateError(message);
}

final class FakeAccountAccess implements AccountAccess {
  @override
  ReviewSession? currentSession;
  final events = StreamController<void>.broadcast(sync: true);
  @override
  Stream<void> get sessionChanges => events.stream;
  int signInCalls = 0;
  int signOutCalls = 0;
  Completer<void>? signInWait;
  bool failSignIn = false;
  bool failSignOut = false;
  Completer<void>? signOutWait;
  @override
  Future<void> signIn(String email, String password) async {
    signInCalls++;
    await signInWait?.future;
    if (failSignIn) throw StateError('PRIVATE TOKEN / PASSWORD');
    change(owner);
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    await signOutWait?.future;
    if (failSignOut) throw StateError('PRIVATE TOKEN');
    change(null);
  }

  void change(String? user) {
    currentSession = user == null ? null : ReviewSession(userId: user);
    events.add(null);
  }
}

final class StudyHandle {
  StudyHandle(this.auth, this.changes);
  final ReviewAuth auth;
  final Stream<void> changes;
}

final class _ProfileBarrierStartupOwner
    implements AccountStartupRuntime<AccountController<StudyHandle>> {
  _ProfileBarrierStartupOwner(this.account);
  @override
  final AccountController<StudyHandle> account;
  @override
  bool get canOfferLogin => false;
  @override
  Future<void> start() => account.waitForCurrentProfile();
  @override
  Future<void> close() async => account.dispose();
}

OwnProfile ownProfile([String id = owner]) =>
    decodeOwnProfile(profile.profile(id), id);
Future<void> flush() async {
  for (var i = 0; i < 6; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

Future<void> verifyAccount(String scenario) async {
  final access = FakeAccountAccess();
  var profileCalls = 0;
  Completer<OwnProfile>? delayed;
  var failProfile = false;
  final controller = AccountController<StudyHandle>(
    access: access,
    ensureProfile: () {
      profileCalls++;
      if (failProfile) return Future.error(StateError('PRIVATE SQL TOKEN'));
      return delayed?.future ??
          Future.value(ownProfile(access.currentSession!.userId));
    },
    buildStudyRuntime: (auth, changes) => StudyHandle(auth, changes),
    profileBarrierTimeout: scenario == 'startup-profile-timeout-retry'
        ? const Duration(milliseconds: 25)
        : const Duration(seconds: 20),
  );
  try {
    if (scenario == 'profile-barrier') {
      delayed = Completer();
      access.change(owner);
      check(
        controller.state.phase == AccountPhase.loadingProfile &&
            controller.readyRuntime == null,
        'study activated before profile',
      );
      delayed.complete(ownProfile());
      await flush();
      check(
        controller.state.phase == AccountPhase.ready &&
            identical(
              controller.readyRuntime!.auth.currentSession,
              access.currentSession,
            ),
        'profile did not gate authenticated runtime',
      );
    } else if (scenario == 'wait-current-profile') {
      delayed = Completer();
      access.change(owner);
      final waiting = controller.waitForCurrentProfile();
      check(
        controller.state.phase == AccountPhase.loadingProfile &&
            controller.readyRuntime == null,
        'startup profile barrier returned before the profile response',
      );
      await flush();
      check(profileCalls == 1, 'startup did not request the own profile');
      delayed.complete(ownProfile());
      await waiting;
      check(
        controller.state.phase == AccountPhase.ready &&
            controller.readyRuntime != null,
        'startup profile barrier did not release after the matching profile',
      );
    } else if (scenario == 'wait-current-profile-switch') {
      final firstProfile = Completer<OwnProfile>();
      delayed = firstProfile;
      access.change(owner);
      var barrierCompleted = false;
      final waiting = controller.waitForCurrentProfile().then((_) {
        barrierCompleted = true;
      });
      await flush();
      final secondProfile = Completer<OwnProfile>();
      delayed = secondProfile;
      access.change(other);
      await flush();
      check(
        profileCalls == 2 &&
            controller.readyRuntime == null &&
            !barrierCompleted,
        'startup barrier did not follow the replacement account '
        '(calls=$profileCalls, phase=${controller.state.phase.name}, '
        'barrierCompleted=$barrierCompleted)',
      );
      firstProfile.complete(ownProfile(owner));
      await flush();
      check(
        controller.state.phase == AccountPhase.loadingProfile &&
            controller.readyRuntime == null &&
            !barrierCompleted,
        'late previous-account profile escaped the captured-session guard',
      );
      secondProfile.complete(ownProfile(other));
      await waiting;
      check(
        barrierCompleted,
        'matching replacement profile did not settle startup',
      );
      check(
        controller.state.phase == AccountPhase.ready &&
            controller.state.profile?.id == other &&
            controller.readyRuntime != null,
        'startup barrier did not settle on the replacement account',
      );
    } else if (scenario == 'wait-profile-error') {
      failProfile = true;
      access.change(owner);
      await controller.waitForCurrentProfile();
      check(
        profileCalls == 1 &&
            controller.state.phase == AccountPhase.profileError &&
            controller.readyRuntime == null,
        'profile failure did not release the startup barrier safely '
        '(calls=$profileCalls)',
      );
    } else if (scenario == 'startup-profile-timeout-retry') {
      delayed = Completer();
      access.change(owner);
      await flush();
      final lateProfile = delayed!;
      final startup =
          AccountStartupController<AccountController<StudyHandle>>(
            () async => _ProfileBarrierStartupOwner(controller),
          );
      try {
        await startup.start();
        check(
          startup.phase == AccountStartupPhase.active &&
              identical(startup.account, controller),
          'profile timeout hid the account behind restore failure',
        );
        check(
          controller.state.phase == AccountPhase.profileError &&
              controller.readyRuntime == null,
          'profile timeout did not expose retryable profile error',
        );
        delayed = null;
        await controller.retryProfile();
        check(
          controller.state.phase == AccountPhase.ready &&
              controller.readyRuntime != null,
          'explicit profile retry did not recover after startup timeout',
        );
        lateProfile.complete(ownProfile(other));
        await flush();
        check(
          controller.state.phase == AccountPhase.ready &&
              controller.state.profile?.id == owner,
          'late timed-out profile replaced the explicit retry result',
        );
      } finally {
        await startup.close();
      }
    } else if (scenario == 'credentials-duplicate') {
      await controller.signIn('bad', 'SECRET');
      check(access.signInCalls == 0, 'invalid credentials dispatched');
      access.signInWait = Completer();
      final first = controller.signIn(
        'fixture@example.invalid',
        'TEST_ONLY_PASSWORD',
      );
      await controller.signIn('fixture@example.invalid', 'TEST_ONLY_PASSWORD');
      check(access.signInCalls == 1, 'duplicate sign-in dispatched');
      check(
        controller.state.profile == null && controller.state.messageVi == null,
        'credential state leaked data',
      );
      access.signInWait!.complete();
      await first;
      await flush();
      check(
        controller.state.phase == AccountPhase.ready && profileCalls == 1,
        'valid sign-in/profile failed',
      );
    } else if (scenario == 'sign-in-error-preserved') {
      access.failSignIn = true;
      await controller.signIn('fixture@example.invalid', 'TEST_ONLY_PASSWORD');
      check(
        controller.state.phase == AccountPhase.signInError &&
            controller.readyRuntime == null,
        'failed sign-in did not publish a fenced error',
      );
      access.events.add(null);
      await flush();
      check(
        controller.state.phase == AccountPhase.signInError &&
            controller.state.messageVi != null &&
            controller.readyRuntime == null,
        'queued no-session event erased the sign-in error',
      );
      access.failSignIn = false;
      await controller.signIn('fixture@example.invalid', 'TEST_ONLY_PASSWORD');
      await flush();
      check(
        controller.state.phase == AccountPhase.ready &&
            controller.readyRuntime != null,
        'explicit retry did not recover after sign-in error',
      );
    } else if (scenario == 'profile-retry') {
      failProfile = true;
      access.change(owner);
      await flush();
      check(
        controller.state.phase == AccountPhase.profileError &&
            controller.readyRuntime == null,
        'profile error activated study',
      );
      failProfile = false;
      await controller.retryProfile();
      check(
        controller.state.phase == AccountPhase.ready,
        'profile retry failed',
      );
    } else if (scenario == 'late-profile') {
      delayed = Completer();
      access.change(owner);
      final original = delayed;
      delayed = Completer();
      access.change(other);
      final next = delayed;
      original.complete(ownProfile());
      await flush();
      check(
        controller.state.profile == null && controller.readyRuntime == null,
        'old account profile appeared',
      );
      next.complete(ownProfile(other));
      await flush();
      check(
        controller.state.profile!.id == other,
        'new account profile missing',
      );
    } else if (scenario == 'logout-failure') {
      access.change(owner);
      await flush();
      final old = controller.readyRuntime!;
      access.failSignOut = true;
      final logout = controller.signOut();
      check(
        old.auth.currentSession == null && controller.state.profile == null,
        'logout did not synchronously clear study/profile',
      );
      await logout;
      check(
        controller.state.phase == AccountPhase.signOutError &&
            controller.readyRuntime == null,
        'failed logout restored old data',
      );
      access.change(owner);
      await flush();
      check(
        controller.readyRuntime == null,
        'auth event bypassed failed logout fence',
      );
      access.failSignOut = false;
      await controller.signOut();
      check(
        controller.state.phase == AccountPhase.signedOut,
        'logout retry failed',
      );
    } else if (scenario == 'sign-out-waits-for-access-drain') {
      access.change(owner);
      await flush();
      check(
        controller.state.phase == AccountPhase.ready &&
            controller.readyRuntime != null,
        'account was not ready before explicit logout',
      );
      access.signOutWait = Completer<void>();
      var logoutSettled = false;
      final logout = controller.signOut().then((_) => logoutSettled = true);
      await flush();
      check(
        !logoutSettled &&
            controller.state.phase == AccountPhase.signingOut &&
            controller.readyRuntime == null,
        'account UI reported logout before its access owner drained',
      );
      await controller.signIn('fixture@example.invalid', 'TEST_ONLY_PASSWORD');
      check(
        access.signInCalls == 0,
        'replacement login bypassed the logout fence',
      );
      access.signOutWait!.complete();
      await logout;
      check(
        logoutSettled &&
            controller.state.phase == AccountPhase.signedOut &&
            controller.readyRuntime == null,
        'account UI did not settle signed out after the access drain',
      );
    } else if (scenario == 'late-signin-after-logout') {
      access.signInWait = Completer();
      final login = controller.signIn(
        'fixture@example.invalid',
        'TEST_ONLY_PASSWORD',
      );
      await controller.signOut();
      check(controller.readyRuntime == null, 'logout fence absent');
      access.signInWait!.complete();
      await login;
      await flush();
      check(
        controller.state.phase == AccountPhase.signedOut &&
            controller.readyRuntime == null &&
            access.currentSession == null &&
            profileCalls == 0,
        'late SDK sign-in resurrected a logged-out account',
      );
    } else if (scenario == 'closed-lifecycle') {
      access.change(owner);
      await flush();
      await access.events.close();
      check(
        controller.state.phase == AccountPhase.unavailable &&
            controller.readyRuntime == null,
        'closed lifecycle kept study enabled',
      );
    } else if (scenario == 'reentrant-revoke') {
      final sub = controller.changes.listen((state) {
        if (state.phase == AccountPhase.loadingProfile) {
          unawaited(controller.signOut());
        }
      });
      access.change(owner);
      await flush();
      check(
        profileCalls == 0 && controller.state.phase == AccountPhase.signedOut,
        'reentrant revocation dispatched profile or leaked nested event',
      );
      await sub.cancel();
    } else if (scenario == 'dispose-pending') {
      delayed = Completer();
      access.change(owner);
      controller.dispose();
      delayed.complete(ownProfile());
      await flush();
      check(
        controller.readyRuntime == null,
        'disposed controller exposed late profile',
      );
    } else if (scenario == 'reentrant-dispose') {
      final sub = controller.changes.listen((state) {
        if (state.phase == AccountPhase.ready) controller.dispose();
      });
      access.change(owner);
      await flush();
      check(
        controller.readyRuntime == null,
        'dispose during event left runtime enabled',
      );
      await sub.cancel();
    } else {
      throw StateError('unknown account scenario');
    }
  } finally {
    controller.dispose();
    if (!access.events.isClosed) await access.events.close();
  }
}

const scenarios = [
  'profile-barrier',
  'wait-current-profile',
  'wait-current-profile-switch',
  'wait-profile-error',
  'startup-profile-timeout-retry',
  'credentials-duplicate',
  'sign-in-error-preserved',
  'profile-retry',
  'late-profile',
  'logout-failure',
  'sign-out-waits-for-access-drain',
  'late-signin-after-logout',
  'closed-lifecycle',
  'reentrant-revoke',
  'dispose-pending',
  'reentrant-dispose',
];
