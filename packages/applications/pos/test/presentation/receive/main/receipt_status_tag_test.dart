// A receipt on the list says whether it is still a draft or has been
// imported, with the redesign's tag.

import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/container.dart';
import 'package:pos/presentation/receive/main/receives_view_model.dart';

import '../../../support/app_fonts.dart';
import '../../../support/manage_screens.dart' show pushedOver;
import '../../../support/main_screens.dart';
import 'package:pos/presentation/receive/main/receive_page.dart';
import 'receives_view_model_test.dart' as receipts;

void main() {
  setUpAll(loadAppFonts);
  tearDown(() async => sl.reset());

  testWidgets('a draft and an imported receipt are tagged apart',
      (tester) async {
    useViewSize(tester, phoneSize);
    sl.registerFactory(() => ReceivesViewModel(
            receiveRepo: receipts.FakeReceiveRepository(receives: [
          receipts.buildReceive('1', 'RC-1'),
          receipts.buildReceive('2', 'RC-2', status: 'IMPORTED'),
        ])));
    await showScreen(tester, pushedOver(const ReceivePage()), isDialog: false);

    AppTag tagOf(String code) => tester.widget<AppTag>(find.descendant(
        of: find.ancestor(of: find.text(code), matching: find.byType(ListTile)),
        matching: find.byType(AppTag)));
    expect(tagOf('RC-1').tone, AppTagTone.neutral);
    expect(tagOf('RC-2').tone, AppTagTone.success);
    expect(tagOf('RC-1').label, isNot(tagOf('RC-2').label));
    expect(tester.takeException(), isNull);
  });
}
