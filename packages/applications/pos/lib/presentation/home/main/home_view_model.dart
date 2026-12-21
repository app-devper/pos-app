// Flutter imports:
import 'package:flutter/foundation.dart';

// Package imports:
import 'package:common/core/state/one_shot.dart';
import 'package:common/core/state/view_state.dart';

// Package imports:
import 'package:um/domain/entities/auth/role.dart';
import 'package:um/domain/entities/user/user.dart';
import 'package:um/domain/usecase/auth_use_cases.dart';
import 'package:um/domain/usecase/user_use_cases.dart';

// Project imports:
import 'home_state.dart';

class HomeViewModel {
  final GetRoleUseCase getRoleUseCase;
  final LogoutUseCase logoutUseCase;

  /// Reads who is signed in, for the account menu. Without it the menu
  /// names no one.
  final GetUserInfoUseCase? getUserInfoUseCase;

  HomeViewModel({
    required this.getRoleUseCase,
    required this.logoutUseCase,
    this.getUserInfoUseCase,
    this.refreshCategories,
  });

  /// Reads the shop's categories from pos-api, so products are filed and
  /// sold under them. Without it the built-in ones stand.
  final Future<void> Function()? refreshCategories;

  final _state = ViewState<HomeState>(const HomeState());

  /// Signalled once, when the session ends and the screen should return to
  /// login. Nothing draws it.
  final _loggedOut = OneShot<void>();

  ValueListenable<HomeState> get state => _state;

  Stream<void> get loggedOut => _loggedOut.stream;

  /// The role only: AdminOnly gates on it and wants no other writes.
  Future<void> prepareData() async {
    await getRole();
  }

  /// Who is signed in, for the account menu. A profile that cannot be read
  /// leaves the menu naming no one; the shell still works.
  Future<void> loadAccountName() async {
    final useCase = getUserInfoUseCase;
    if (useCase == null) return;
    try {
      final name = _displayName(await useCase());
      _state.value = _state.value.copyWith(userName: name);
    } on Exception catch (_) {}
  }

  /// The shop's categories. Ones that cannot be read leave those already
  /// known in place; selling and the product forms still work.
  Future<void> loadCategories() async {
    final refresh = refreshCategories;
    if (refresh == null) return;
    try {
      await refresh();
    } on Exception catch (_) {}
  }

  static String _displayName(User user) {
    final full = [user.firstName, user.lastName]
        .map((part) => part?.trim() ?? '')
        .where((part) => part.isNotEmpty)
        .join(' ');
    return full.isEmpty ? user.username : full;
  }

  Future<void> getRole() async {
    _state.value = _state.value.copyWith(
        isAdmin: await getRoleUseCase.atLeast(Role.admin), roleKnown: true);
  }

  Future<void> logout() async {
    try {
      await logoutUseCase();
    } on Exception catch (_) {}
    _loggedOut.emit(null);
  }

  void dispose() {
    _state.dispose();
    _loggedOut.dispose();
  }
}
