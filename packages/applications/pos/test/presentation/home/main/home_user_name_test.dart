import 'package:flutter_test/flutter_test.dart';
import 'package:pos/presentation/home/main/home_view_model.dart';
import 'package:um/domain/entities/user/user.dart';
import 'package:um/domain/repositories/user_repository.dart';
import 'package:um/domain/usecase/auth_use_cases.dart';
import 'package:um/domain/usecase/user_use_cases.dart';

import 'home_view_model_test.dart' show FakeLoginRepository;

class _FakeUserRepository implements UserRepository {
  final User? user;
  _FakeUserRepository(this.user);

  @override
  Future<User> getUserInfo() async {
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

HomeViewModel _viewModel(User? user) {
  final login = FakeLoginRepository();
  return HomeViewModel(
    getRoleUseCase: GetRoleUseCase(login),
    logoutUseCase: LogoutUseCase(login),
    getUserInfoUseCase: GetUserInfoUseCase(_FakeUserRepository(user)),
  );
}

void main() {
  test('names the signed-in user by first and last name', () async {
    // Arrange
    final vm = _viewModel(_user(firstName: 'สมชาย', lastName: 'ใจดี'));

    // Act
    await vm.prepareData();

    // Assert
    expect(vm.state.value.userName, 'สมชาย ใจดี');
    vm.dispose();
  });

  test('falls back to the username when no name is on file', () async {
    // Arrange
    final vm = _viewModel(_user(firstName: ' ', lastName: null));

    // Act
    await vm.prepareData();

    // Assert
    expect(vm.state.value.userName, 'cashier1');
    vm.dispose();
  });

  test('names no one when the profile cannot be read, and still reads the '
      'role', () async {
    // Arrange
    final vm = _viewModel(null);

    // Act
    await vm.prepareData();

    // Assert
    expect(vm.state.value.userName, isNull);
    expect(vm.state.value.roleKnown, isTrue);
    vm.dispose();
  });
}
