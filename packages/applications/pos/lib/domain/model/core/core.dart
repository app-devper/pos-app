// Project imports:
import 'package:pos/domain/model/category/category_catalogue.dart';

const String productStatusActive = "Active";
const String productStatusInactive = "Inactive";

const String customerTypeGeneral = "General";
const String customerTypeWholesaler = "Wholesaler";
const String customerTypeRegular = "Regular";

const String priceTypeStock = "Stock";

const String stockAdjustmentReasonCount = "นับสต็อก";
const String stockAdjustmentReasonDamaged = "ยาเสียหาย";
const String stockAdjustmentReasonExpired = "ยาหมดอายุ";
const String stockAdjustmentReasonLost = "สูญหาย";
const String stockAdjustmentReasonOther = "อื่นๆ";

List<String> stockAdjustmentReasons = [
  stockAdjustmentReasonCount,
  stockAdjustmentReasonDamaged,
  stockAdjustmentReasonExpired,
  stockAdjustmentReasonLost,
  stockAdjustmentReasonOther,
];

class ItemType {
  final String name;
  final String type;
  final String? description;

  ItemType({
    required this.name,
    required this.type,
    this.description,
  });
}

List<ItemType> productStatus = [
  ItemType(name: "แสดงหน้าร้าน", type: productStatusActive),
  ItemType(name: "ไม่แสดงหน้าร้าน", type: productStatusInactive),
];

ItemType findProductStatus(String status) {
  return productStatus.firstWhere(
    (element) => element.type.toLowerCase() == status.toLowerCase(),
    orElse: () => categoryTypes.first,
  );
}

List<ItemType> customerTypes = [
  ItemType(name: "ลูกค้าทั่วไป", type: customerTypeGeneral),
  ItemType(name: "ลูกค้าขายส่ง", type: customerTypeWholesaler),
  ItemType(name: "ลูกค้าประจำ", type: customerTypeRegular),
];

ItemType findCustomerType(String type) {
  return customerTypes.firstWhere(
    (element) => element.type.toLowerCase() == type.toLowerCase(),
    orElse: () => customerTypes.first,
  );
}

List<ItemType> categoryTypes = [
  ItemType(name: "ไม่ระบุประเภท", type: "None"),
  ItemType(name: "ยารักษาโรค", type: "Medicine"),
  ItemType(name: "ผลิตภัณฑ์เสริมอาหาร", type: "DietarySupplement"),
  ItemType(name: "ผลิตภัณฑ์เสริมความงาม", type: "BeautyProducts"),
  ItemType(name: "อุปกรณ์ทางการแพทย์", type: "MedicalEquipment"),
  ItemType(name: "อุปกรณ์อื่นๆ", type: "OtherEquipment"),
  ItemType(name: "อาหาร/เครื่องดื่ม", type: "FoodDrink"),
  ItemType(name: "สินค้าต้นทุน/โฆษณา", type: "CostAdvertising"),
  ItemType(name: "สินค้าอื่นๆ", type: "General"),
];

List<ItemType> volumeUnits = [
  ItemType(name: "มิลลิลิตร (ml)", type: "ml"),
  ItemType(name: "ลิตร (l)", type: "l"),
  ItemType(name: "ซีซี (cc)", type: "cc"),
  ItemType(name: "มิลลิกรัม (mg)", type: "mg"),
  ItemType(name: "มิลกรัม (g)", type: "g"),
];

List<ItemType> reports = [
  ItemType(
      name: "รายงาน ข.ย.9",
      type: "report9",
      description: "รายงานการซื้อยาทุกประเภท"),
  ItemType(
      name: "รายงาน ข.ย.10",
      type: "report10",
      description: "รายงานการขายยาควบคุมพิเศษ"),
  ItemType(
      name: "รายงาน ข.ย.11",
      type: "report11",
      description: "รายงานการขายยาอันตราย"),
];

/// The category a product with [type] is in, from the shop's categories
/// (pos-api's, or the built-in [categoryTypes] until loaded); codes are
/// compared ignoring case, and an unknown one is the default category.
ItemType findCategoryType(String type) => categoryCatalogue.itemOf(type);

enum SortProduct {
  nameAsc,
  nameDesc,
  priceAsc,
  priceDesc,
  costPriceAsc,
  costPriceDesc,
  quantityAsc,
  quantityDesc,
  createdAsc,
  createdDesc,
  serialNoAsc,
  serialNoDesc,
}

class SortItem {
  SortProduct value;
  String name;

  SortItem(
    this.value,
    this.name,
  );
}

final dropdownItems = [
  SortItem(SortProduct.createdAsc, "Created: Old to New"),
  SortItem(SortProduct.createdDesc, "Created: New to Old"),
  SortItem(SortProduct.nameAsc, "Name: A-Z"),
  SortItem(SortProduct.nameDesc, "Name: Z-A"),
  SortItem(SortProduct.priceAsc, "Price: Low to High"),
  SortItem(SortProduct.priceDesc, "Price: High to Low"),
  SortItem(SortProduct.quantityAsc, "Quantity: Low to High"),
  SortItem(SortProduct.quantityDesc, "Quantity: High to Low"),
  SortItem(SortProduct.serialNoAsc, "Serial No.: Low to High"),
  SortItem(SortProduct.serialNoDesc, "Serial No.: High to Low"),
];
