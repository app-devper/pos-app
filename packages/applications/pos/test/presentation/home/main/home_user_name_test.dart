import 'package:flutter_test/flutter_test.dart';
import 'package:pos/presentation/home/main/home_view_model.dart';
import 'package:um/domain/entities/user/user.dart';
import 'package:um/domain/repositories/user_repository.dart';
import 'package:um/domain/usecase/auth_use_cases.dart';
import 'package:um/domain/usecase/user_use_cases.dart';

import 'home_view_model_test.dart' show FakeLoginRepository;

class _FakeUserRepository implements UserRepository {
  final User? user;
  var reads = 0;
  _FakeUserRepository(this.user);

  @override
  Future<User> getUserInfo() async {
    reads = reads + 1;
    final found = user;
    if (found == null) throw Exception('offline');
    return found;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

User _user({String? firstName, String? lastName}) => User(
      id: 'U1',
      firstName: firstName,
      lastName: lastName,
      username: 'cashier1',
      role: 'USER',
      status: 'ACTIVE',
      createdBy: '',
      createdDate: '',
      updatedBy: '',
      updatedDate: '',
    );

HomeViewModel _viewModel(User? user, {_FakeUserRepository? profile}) {
  final login = FakeLoginRepository();
  return HomeViewModel(
    getRoleUseCase: GetRoleUseCase(login),
    logoutUseCase: LogoutUseCase(login),
    getUserInfoUseCase:
        GetUserInfoUseCase(profile ?? _FakeUserRepository(user)),
  );
}

void main() {
  test('names the signed-in user by first and last name', () async {
    // Arrange
    final vm = _viewModel(_user(firstName: 'สมชาย', lastName: 'ใจดี'));

    // Act
    await vm.loadAccountName();

    // Assert
    expect(vm.state.value.userName, 'สมชาย ใจดี');
    vm.dispose();
  });

  test('falls back to the username when no name is on file', () async {
    // Arrange
    final vm = _viewModel(_user(firstName: ' ', lastName: null));

    // Act
    await vm.loadAccountName();

    // Assert
    expect(vm.state.value.userName, 'cashier1');
    vm.dispose();
  });

  test('names no one when the profile cannot be read', () async {
    // Arrange
    final vm = _viewModel(null);

    // Act
    await vm.loadAccountName();

    // Assert
    expect(vm.state.value.userName, isNull);
    vm.dispose();
  });

  test('prepareData reads the role only, never the profile', () async {
    // Arrange
    final profile = _FakeUserRepository(_user(firstName: 'สมชาย'));
    final vm = _viewModel(null, profile: profile);

    // Act
    await vm.prepareData();

    // Assert
    expect(vm.state.value.roleKnown, isTrue);
    expect(vm.state.value.userName, isNull);
    expect(profile.reads, 0);
    vm.dispose();
  });
}
