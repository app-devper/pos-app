// Flutter imports:
import 'package:flutter/material.dart';

abstract class Languages {
  static Languages of(BuildContext context) {
    return Localizations.of<Languages>(context, Languages)!;
  }

  String get appName;

  String get homeTitle;

  String get productsTitle;

  String get productAddTitle;

  String get productEditTitle;

  String get productFindTitle;

  String get changeLanguage;

  String get ordersTitle;

  /// A wide bills list's column headings.
  String get billColumnNumber;

  String get billColumnTime;

  String get billColumnCost;

  String get billColumnAmount;

  String get orderSelectStartDate;

  String get orderSelectEndDate;

  String get orderDetailTitle;

  String get orderHistoryTitle;

  String get categoryTitle;

  String get categoryAddTitle;

  String get categoryEditTitle;

  String get changePasswordTitle;

  String get userManageTitle;

  String get userInfoTitle;

  String get userAddTitle;

  String get userEditTitle;

  String get customerManageTitle;

  String get customerTitle;

  String get customerAddTitle;

  String get customerEditTitle;

  String get supplierInfoTitle;

  String get suppliersTitle;

  String get supplierAddTitle;

  String get supplierEditTitle;

  String get receiveManageTitle;

  String get receivesTitle;

  String get productsExpiredTitle;

  String get productLotEditTitle;

  String get stockCountsTitle;

  String get stockCountManageTitle;

  String get stockCountCreateTitle;

  // The names of icon-only controls: what a screen reader says, and the
  // tooltip on hover or long-press. A name that takes a product, lot or
  // customer names which row the control acts on.

  String get back;

  String get clearSearch;

  String get sortByBalance;

  String get sortByName;

  /// The sort button's face: the order the list shows now.
  String get sortedByNameShort;

  String get sortedByBalanceShort;

  String get addSupplier;

  String get chooseProduct;

  String removeCustomer(String name);

  String get moreCommands;

  String get deleteReceive;

  String deleteReceiveLine(String name);

  String importedReceiveLine(String name);

  String get billReceipt;

  String get billReload;

  String get billReturns;

  String get billDelete;

  /// The bill's menu of its less common commands.
  String get billCommands;

  String deleteBillLine(String name);

  String billLineHistory(String name);

  String returnBillLine(String name);

  /// A bill line's menu of its actions, named for the line [name].
  String billLineCommands(String name);

  /// The visible labels of a bill line's menu items; each item is named
  /// in full by [deleteBillLine], [billLineHistory] and [returnBillLine].
  String get billLineDelete;

  String get billLineSales;

  String get billLineReturn;

  String oneLess(String name);

  String oneMore(String name);

  String changeQuantity(String name);

  String allowOversell(String name);

  /// The oversell switch's own short, visible label.
  String get oversellShort;

  String oversellAllowed(String name);

  String editLot(String lot);

  String lotOnHand(String lot);

  String adjustLot(String lot);

  /// A lot with no lot number, by its row (and import date when known).
  String unnumberedLot(int row, {String importDate = ''});

  String get saveStockCount;

  String removeCountLine(String name);

  String get newStockCount;

  String get toggleFlash;

  String get switchCamera;

  String get addCategory;

  String get deleteCategory;

  String get deleteSupplier;

  String get downloadSalesCsv;

  String get pickImportDate;

  String get pickExpiryDate;

  String get scanBarcode;

  String get saveButton;

  String get addButton;

  String get requireCustomerOrder;

  /// A quick-cash chip's name: receive [amount] (already formatted, ฿100).
  String receiveCash(String amount);

  /// The payment's pay button when the amount due is paid exactly: its
  /// first line, its smaller second line, and its name in full.
  String get exactPayment;

  String get exactPaymentNoChange;

  String get exactPaymentName;

  /// The pay button while the amount received is short of the amount due.
  String get enterAmountReceived;

  /// The pay button with change to give: [amount] already formatted.
  String payWithChange(String amount);

  /// A product row's stock: [quantity] of [unit] on hand.
  String productOnHand(String quantity, String unit);

  /// Said beside a product's stock when none is left, so it is not told by
  /// colour alone.
  String get outOfStock;

  /// Said beside a product's stock when it is at or below its minimum.
  String get lowStock;

  /// The selling screen's category pill for every category.
  String get allCategories;

  /// The selling screen's figures: how many products, and their stock.
  String get catalogueProducts;

  String get catalogueTotalStock;

  /// A product card's cue: a tap adds it to the cart.
  String get addToCart;

  /// A product card's cue once the open cart holds [count] of it.
  String inCartCount(int count);

  /// The phone's cart bar: an empty cart, and how many lines a cart holds.
  String get cartEmpty;

  String cartLines(int count);

  /// The title of the phone's open cart.
  String get cartTitle;

  /// A wide list page's pane while nothing in the list is chosen.
  String get chooseProductHint;

  String get chooseCustomerHint;

  String get chooseReceiveHint;

  /// The receipts page's add: a new goods receipt.
  String get addReceive;

  /// An empty list: what it says, and its add of the first one (named apart
  /// from the page's own add, which may be on screen too).
  String get noProductsYet;

  String get addFirstProduct;

  String get noCustomersYet;

  String get addFirstCustomer;

  String get noReceivesYet;

  String get addFirstReceive;

  String get noStockCountsYet;

  String get addFirstStockCount;

  String get noCategoriesYet;

  String get addFirstCategory;

  String get noSuppliersYet;

  String get addFirstSupplier;

  /// A searched list that matched nothing.
  String get noSearchResults;

  /// The pay button while PromptPay is chosen: the total, [amount] already
  /// formatted.
  String payByPromptPay(String amount);

  /// The bills list's store filter chips.
  String get billFilterAll;

  String get billFilterStore;

  String get billFilterOnline;

  /// The bills list's date ranges.
  String get rangeToday;

  String get rangeYesterday;

  String get rangeDate;

  String get rangeDateRange;

  String get rangeCurrentMonth;

  String get rangeLastMonth;

  /// The expiry list's ranges: lots that expired in the last [days], that
  /// expire today, and that expire within the next [days].
  String expiredInLastDays(int days);

  String get expiresToday;

  String expiringWithinDays(int days);

  /// The date range picker's confirm.
  String get dateRangeDone;

  /// A day as the bills list shows it: `26 พ.ย.`, `Nov 26`.
  String shortDate(DateTime date);

  /// A month as the bills list shows it: `พ.ย.`, `Nov`.
  String shortMonth(DateTime date);

  /// Success bars: something was added, or saved, and named when it can be.
  String get added;

  String get saved;

  String addedNamed(String name);

  String savedNamed(String name);

  /// A receipt's stock went into the shop's stock.
  String get stockImported;

  /// The scanner was refused the camera.
  String get noCameraPermission;

  /// The payment dialog: its title, its boxes and its methods.
  String get paymentTitle;

  String get amountReceived;

  String get amountDue;

  String get change;

  String get cash;

  String get promptPay;

  /// A bill row's customer: `ลูกค้า: <name>`.
  String customerNamed(String name);

  /// What a receipt's or the expired stock's items cost in all.
  String get totalCost;

  /// The จัดการ menu's titles.
  String get manageStore;

  String get manageCustomers;

  String get manageUsers;

  String get manageReceipts;

  String get manageStockCounts;

  String get manageSuppliers;

  String get manageCategories;

  String get manageExpiring;

  /// The จัดการ cards' lines: what each one holds.
  String get manageStoreLine;

  String get manageCustomersLine;

  String get manageUsersLine;

  String get manageReceiptsLine;

  String get manageStockCountsLine;

  String get manageSuppliersLine;

  String get manageCategoriesLine;

  String get manageExpiringLine;

  /// A receipt's state on the receipts list.
  String get receiptDraft;

  String get receiptImported;
}
