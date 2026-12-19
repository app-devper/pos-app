// Dart imports:
import 'dart:convert';

// Flutter imports:
import 'package:flutter/foundation.dart';

// Package imports:
import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:universal_html/html.dart' as html;

// Project imports:
import 'package:pos/domain/model/order/order_item_detail.dart';
import 'package:pos/domain/model/product/product.dart';

class ExportCsv {
  /// The rows of a product's sales history export: a header, then one row
  /// per line that counts. A cancelled line was not paid for, so it is left
  /// out rather than exported as paid.
  static List<List<dynamic>> orderItemRows(List<OrderItemDetail> lines) {
    final data = lines.counted;
    final rows = <List<dynamic>>[
      ["No.", "Date", "Name", "Quantity", "Price", "Discount", "Paid"],
    ];
    for (int i = 0; i < data.length; i++) {
      final line = data[i];
      rows.add([
        i + 1,
        line.getCreatedDate(),
        line.order?.customerName ?? "",
        line.quantity,
        line.price,
        line.discount * line.quantity,
        line.paid(),
      ]);
    }
    return rows;
  }

  /// The file [csv] is saved as: UTF-8 behind a byte order mark, without
  /// which Excel shows Thai as garbage.
  static List<int> fileBytes(String csv) => [..._utf8Mark, ...utf8.encode(csv)];

  static const _utf8Mark = [0xEF, 0xBB, 0xBF];

  /// Saves [csv] from the browser as a file. It used to be the text of a
  /// `data:` address, which loses its line breaks and ends at the first `#`.
  static void _download(String filename, String csv) {
    if (!kIsWeb) {
      return;
    }
    final blob = html.Blob([Uint8List.fromList(fileBytes(csv))], 'text/csv');
    final url = html.Url.createObjectUrlFromBlob(blob);
    html.AnchorElement(href: url)
      ..setAttribute("download", filename)
      ..click();
  }

  static Future<void> downloadOrderItems(
      Product product, List<OrderItemDetail> data) async {
    final rows = orderItemRows(data);
    String csv = Csv().encode(rows);
    var format = DateFormat("yyyy-MM-dd");
    var date = format.format(DateTime.now().toLocal());
    String filename = "${product.name.trim()}-$date.csv";

    _download(filename, csv);
  }

  static Future<void> downloadProducts(List<Product> data) async {
    List<List<dynamic>> rows = <List<dynamic>>[];
    List<dynamic> row = [];
    row.add("No.");
    row.add("Id");
    row.add("ชื่อสินค้า");
    row.add("ราคาขาย");
    row.add("หน่วยนับ");
    row.add("ขนาดบรรจุ");
    row.add("ต้นทุน");
    row.add("บาร์โค้ด");
    row.add("คงเหลือ");
    row.add("ปริมาณ");
    row.add("หน่วยปริมาณ");
    rows.add(row);
    int index = 0;
    for (int i = 0; i < data.length; i++) {
      for (int j = 0; j < data[i].units.length; j++) {
        List<dynamic> row = [];
        row.add(index + 1);
        row.add(data[i].id);
        row.add(data[i].name);
        row.add(data[i].getDefaultPriceUnit(data[i].units[j].id).price);
        row.add(data[i].units[j].unit);
        row.add(data[i].units[j].size);
        row.add(data[i].units[j].costPrice);
        row.add(data[i].units[j].barcode);
        row.add(data[i].getQuantityByUnit(data[i].units[j].id));
        row.add(data[i].units[j].volume == 0 ? "" : data[i].units[j].volume);
        row.add(data[i].units[j].volumeUnit);
        rows.add(row);
        index++;
      }
    }

    String csv = Csv().encode(rows);
    var format = DateFormat("yyyy-MM-dd");
    var date = format.format(DateTime.now().toLocal());
    String filename = "products-$date.csv";

    _download(filename, csv);
  }
}
