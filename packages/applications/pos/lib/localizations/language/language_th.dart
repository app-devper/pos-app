// Package imports:
import 'package:common/config/app_config.dart';

// Project imports:
import 'languages.dart';

class LanguageTh extends Languages {
  final AppConfig config;

  LanguageTh({required this.config});

  @override
  String get appName => "Devper POS";

  @override
  String get homeTitle => config.name;

  @override
  String get productsTitle => "รายการสินค้า";

  @override
  String get productAddTitle => "เพิ่มสินค้า";

  @override
  String get productEditTitle => "แก้ไขสินค้า";

  @override
  String get productFindTitle => "ค้นหาสินค้า";

  @override
  String get changeLanguage => "เปลี่ยนภาษา";

  @override
  String get ordersTitle => "รายการขาย";

  @override
  String get billColumnNumber => "เลขที่บิล";

  @override
  String get billColumnTime => "เวลา · ลูกค้า";

  @override
  String get billColumnCost => "ต้นทุน · กำไร";

  @override
  String get billColumnAmount => "ยอดเงิน";

  @override
  String get orderSelectEndDate => "เลือกวันที่สิ้นสุด";

  @override
  String get orderSelectStartDate => "เลือกวันที่เริ่มต้น";

  @override
  String get orderDetailTitle => "รายละเอียดบิล";

  @override
  String get orderHistoryTitle => "ประวัติรายการ";

  @override
  String get categoryTitle => "ประเภทสินค้า";

  @override
  String get categoryAddTitle => "เพิ่มประเภทสินค้า";

  @override
  String get categoryEditTitle => "แก้ไขประเภทสินค้า";

  @override
  String get changePasswordTitle => "เปลี่ยนรหัสผ่าน";

  @override
  String get userManageTitle => "จัดการผู้ใช้งาน";

  @override
  String get userAddTitle => "เพิ่มผู้ใช้งาน";

  @override
  String get userEditTitle => "แก้ไขผู้ใช้งาน";

  @override
  String get userInfoTitle => "ข้อมูลผู้ใช้งาน";

  @override
  String get customerAddTitle => "เพิ่มลูกค้า";

  @override
  String get customerEditTitle => "แก้ไขลูกค้า";

  @override
  String get customerTitle => "ข้อมูลลูกค้า";

  @override
  String get customerManageTitle => "จัดการลูกค้า";

  @override
  String get supplierInfoTitle => "ร้านของฉัน";

  @override
  String get receiveManageTitle => "รับสินค้า";

  @override
  String get receivesTitle => "รายการรับสินค้า";

  @override
  String get productsExpiredTitle => "สินค้าหมดอายุ";

  @override
  String get productLotEditTitle => "แก้ไขล็อตสินค้า";

  @override
  String get stockCountsTitle => "นับสต็อก";

  @override
  String get stockCountManageTitle => "รายละเอียดการนับสต็อก";

  @override
  String get stockCountCreateTitle => "นับสต็อกใหม่";

  @override
  String get supplierAddTitle => "เพิ่มร้านค้า";

  @override
  String get supplierEditTitle => "แก้ไขร้านค้า";

  @override
  String get suppliersTitle => "ร้านขายสินค้า";

  @override
  String get back => "ย้อนกลับ";

  @override
  String get clearSearch => "ล้างคำค้น";

  @override
  String get sortByBalance => "เรียงตามคงเหลือ";

  @override
  String get sortByName => "เรียงตามชื่อ";

  @override
  String get sortedByNameShort => "ชื่อ";

  @override
  String get sortedByBalanceShort => "คงเหลือ";

  @override
  String get addSupplier => "เพิ่มร้านขายสินค้า";

  @override
  String get chooseProduct => "เลือกสินค้า";

  @override
  String removeCustomer(String name) => "นำลูกค้า $name ออก";

  @override
  String get moreCommands => "คำสั่งเพิ่มเติม";

  @override
  String get deleteReceive => "ลบใบรับสินค้า";

  @override
  String deleteReceiveLine(String name) => "ลบรายการ $name";

  @override
  String importedReceiveLine(String name) => "รายการ $name นำเข้าแล้ว";

  @override
  String get billReceipt => "ใบเสร็จ PDF";

  @override
  String get billReload => "โหลดบิลใหม่";

  @override
  String get billReturns => "ประวัติการคืนสินค้า";

  @override
  String get billDelete => "ลบบิล";

  @override
  String get billCommands => "คำสั่งเพิ่มเติมของบิล";

  @override
  String deleteBillLine(String name) => "ลบรายการ $name";

  @override
  String billLineHistory(String name) => "ประวัติการขาย $name";

  @override
  String returnBillLine(String name) => "คืนสินค้า $name";

  @override
  String billLineCommands(String name) => "คำสั่งเพิ่มเติมของ $name";

  @override
  String get billLineDelete => "ลบรายการ";

  @override
  String get billLineSales => "ประวัติการขาย";

  @override
  String get billLineReturn => "คืนสินค้า";

  @override
  String oneLess(String name) => "ลดจำนวน $name";

  @override
  String oneMore(String name) => "เพิ่มจำนวน $name";

  @override
  String changeQuantity(String name) => "แก้ไขจำนวน $name";

  @override
  String allowOversell(String name) => "อนุญาตขายเกินสต็อก $name";

  @override
  String get oversellShort => "ขายเกินสต็อก";

  @override
  String oversellAllowed(String name) => "อนุญาตขายเกินสต็อกแล้ว $name";

  @override
  String editLot(String lot) => "แก้ไขล็อต $lot";

  @override
  String lotOnHand(String lot) => "ปรับจำนวนคงเหลือ ล็อต $lot";

  @override
  String adjustLot(String lot) => "ปรับสต็อก ล็อต $lot";

  @override
  String unnumberedLot(int row, {String importDate = ''}) => importDate.isEmpty
      ? "ไม่มีเลข แถวที่ $row"
      : "ไม่มีเลข แถวที่ $row นำเข้า $importDate";

  @override
  String get saveStockCount => "บันทึกการนับสต็อก";

  @override
  String removeCountLine(String name) => "ลบรายการนับ $name";

  @override
  String get newStockCount => "เพิ่มการนับสต็อก";

  @override
  String get toggleFlash => "เปิดหรือปิดไฟแฟลช";

  @override
  String get switchCamera => "สลับกล้อง";

  @override
  String get addCategory => "เพิ่มหมวดหมู่";

  @override
  String get deleteCategory => "ลบหมวดหมู่";

  @override
  String get deleteSupplier => "ลบร้านขายสินค้า";

  @override
  String get downloadSalesCsv => "ดาวน์โหลดประวัติการขาย CSV";

  @override
  String get pickImportDate => "เลือกวันที่นำเข้า";

  @override
  String get pickExpiryDate => "เลือกวันหมดอายุ";

  @override
  String get scanBarcode => "สแกนบาร์โค้ด";

  @override
  String get saveButton => "บันทึก";

  @override
  String get addButton => "เพิ่ม";

  @override
  String get requireCustomerOrder => "ต้องระบุลูกค้าเมื่อขาย";

  @override
  String receiveCash(String amount) => "รับเงิน $amount";

  @override
  String get exactPayment => "รับชำระพอดี";

  @override
  String get exactPaymentNoChange => "ไม่มีเงินทอน";

  @override
  String get exactPaymentName => "รับชำระพอดี ไม่มีเงินทอน";

  @override
  String get enterAmountReceived => "โปรดระบุยอดที่ต้องชำระ";

  @override
  String payWithChange(String amount) => "เงินทอน $amount";

  @override
  String productOnHand(String quantity, String unit) =>
      "คงเหลือ $quantity $unit";

  @override
  String get outOfStock => "หมด";

  @override
  String get lowStock => "ใกล้หมด";

  @override
  String get allCategories => "ทั้งหมด";

  @override
  String get catalogueProducts => "สินค้า";

  @override
  String get catalogueTotalStock => "สต็อกรวม";

  @override
  String get addToCart => "เพิ่มลงตะกร้า";

  @override
  String inCartCount(int count) => "ในตะกร้า $count";

  @override
  String get cartEmpty => "ว่าง";

  @override
  String cartLines(int count) => "$count รายการ";

  @override
  String get cartTitle => "ตะกร้าสินค้า";

  @override
  String get chooseProductHint => "เลือกสินค้าเพื่อดูรายละเอียด";

  @override
  String get chooseCustomerHint => "เลือกลูกค้าเพื่อดูรายละเอียด";

  @override
  String get chooseReceiveHint => "เลือกใบรับสินค้าเพื่อดูรายละเอียด";

  @override
  String get addReceive => "เพิ่มใบรับสินค้า";

  @override
  String get noProductsYet => "ยังไม่มีสินค้า";

  @override
  String get addFirstProduct => "เพิ่มสินค้ารายการแรก";

  @override
  String get noCustomersYet => "ยังไม่มีลูกค้า";

  @override
  String get addFirstCustomer => "เพิ่มลูกค้าคนแรก";

  @override
  String get noReceivesYet => "ยังไม่มีใบรับสินค้า";

  @override
  String get addFirstReceive => "เพิ่มใบรับสินค้าใบแรก";

  @override
  String get noStockCountsYet => "ยังไม่มีการนับสต็อก";

  @override
  String get addFirstStockCount => "เริ่มนับสต็อกครั้งแรก";

  @override
  String get noCategoriesYet => "ยังไม่มีหมวดหมู่";

  @override
  String get addFirstCategory => "เพิ่มหมวดหมู่แรก";

  @override
  String get noSuppliersYet => "ยังไม่มีร้านขายสินค้า";

  @override
  String get addFirstSupplier => "เพิ่มร้านขายสินค้าร้านแรก";

  @override
  String get noSearchResults => "ไม่พบรายการที่ค้นหา";

  @override
  String payByPromptPay(String amount) => "ชำระด้วยพร้อมเพย์ $amount";

  @override
  String get billFilterAll => "ทั้งหมด";

  @override
  String get billFilterStore => "หน้าร้าน";

  @override
  String get billFilterOnline => "ออนไลน์";

  @override
  String get rangeToday => "วันนี้";

  @override
  String get rangeYesterday => "เมื่อวาน";

  @override
  String get rangeDate => "เลือกวัน";

  @override
  String get rangeDateRange => "ช่วงวันที่";

  @override
  String get rangeCurrentMonth => "เดือนนี้";

  @override
  String get rangeLastMonth => "เดือนที่แล้ว";

  @override
  String expiredInLastDays(int days) => "หมดอายุแล้ว$daysวัน";

  @override
  String get expiresToday => "หมดอายุวันนี้";

  @override
  String expiringWithinDays(int days) => "ใกล้หมดอายุ$daysวัน";

  @override
  String get dateRangeDone => "ตกลง";

  static const _shortMonths = [
    "ม.ค.",
    "ก.พ.",
    "มี.ค.",
    "เม.ย.",
    "พ.ค.",
    "มิ.ย.",
    "ก.ค.",
    "ส.ค.",
    "ก.ย.",
    "ต.ค.",
    "พ.ย.",
    "ธ.ค.",
  ];

  @override
  String shortDate(DateTime date) => "${date.day} ${shortMonth(date)}";

  @override
  String shortMonth(DateTime date) => _shortMonths[date.month - 1];

  @override
  String get added => "เพิ่มสำเร็จ";

  @override
  String get saved => "บันทึกสำเร็จ";

  @override
  String addedNamed(String name) => "เพิ่ม $name สำเร็จ";

  @override
  String savedNamed(String name) => "บันทึก $name สำเร็จ";

  @override
  String get stockImported => "นำเข้าสต็อกสำเร็จ";

  @override
  String get noCameraPermission => "ไม่ได้รับอนุญาตให้ใช้กล้อง";

  @override
  String get paymentTitle => "ชำระเงิน";

  @override
  String get amountReceived => "ยอดรับเงินรวม";

  @override
  String get amountDue => "ยอดที่ต้องชำระ";

  @override
  String get change => "เงินทอน";

  @override
  String get cash => "เงินสด";

  @override
  String get promptPay => "พร้อมเพย์";

  @override
  String customerNamed(String name) => "ลูกค้า: $name";

  @override
  String get totalCost => "ต้นทุนรวม";

  @override
  String get manageStore => "ร้านค้าของฉัน";

  @override
  String get manageCustomers => "จัดการลูกค้า";

  @override
  String get manageUsers => "จัดการผู้ใช้งาน";

  @override
  String get manageReceipts => "ใบรับสินค้า";

  @override
  String get manageStockCounts => "นับสต็อก";

  @override
  String get manageSuppliers => "ร้านขายสินค้า";

  @override
  String get manageCategories => "ประเภทสินค้า";

  @override
  String get manageExpiring => "สินค้าหมดอายุ";

  @override
  String get manageStoreLine => "ชื่อ ที่อยู่ และเลขภาษีบนใบเสร็จ";

  @override
  String get manageCustomersLine => "รายชื่อและข้อมูลลูกค้า";

  @override
  String get manageUsersLine => "บัญชีพนักงานและสิทธิ์";

  @override
  String get manageReceiptsLine => "รับสินค้าเข้าสต็อก";

  @override
  String get manageStockCountsLine => "ตรวจนับสต็อกจริง";

  @override
  String get manageSuppliersLine => "ร้านที่สั่งซื้อสินค้าเข้า";

  @override
  String get manageCategoriesLine => "จัดกลุ่มสินค้า";

  @override
  String get manageExpiringLine => "ล็อตที่หมดอายุหรือใกล้หมด";

  @override
  String get receiptDraft => "ร่าง";

  @override
  String get receiptImported => "นำเข้าแล้ว";
}
